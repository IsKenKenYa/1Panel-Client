import SwiftUI
import AppleSharedUI

/// 网站列表：行级操作——启动/停止、删除（二次确认）。
struct WebsitesView: View {
    @StateObject private var viewModel = WebsitesViewModel()
    @StateObject private var dnsStore = WebsiteDnsStore(channel: IOSDataChannel(channelManager: .shared))
    @EnvironmentObject var theme: ThemeManager
    @EnvironmentObject var translations: TranslationsManager
    @EnvironmentObject private var navigation: ServerNavigation

    @State private var websiteToDelete: WebsiteModel?
    @State private var showDeleteConfirm = false
    @State private var toastText: String?
    @State private var showCreateSheet = false
    @State private var favoritesOnly = false
    @State private var isSorting = false
    @State private var selectedIds: Set<Int> = []
    @State private var showBatchPhpSheet = false
    @State private var batchRuntimeId = 0
    @State private var batchCreateIndex = false
    @State private var batchPhpResults: [WebsitePhpBatchItemResult] = []
    @State private var launchDetailHookApplied = false

    private var displayedWebsites: [WebsiteModel] {
        favoritesOnly ? viewModel.websites.filter(\.favorite) : viewModel.websites
    }

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.websites.isEmpty {
                LoadingView()
            } else if viewModel.websites.isEmpty {
                EmptyStateView(
                    icon: "globe",
                    message: translations.get("websitesListEmptyTitle", fallback: "No websites found"),
                    description: translations.get("websitesEmptyHint",
                                                  fallback: "Tap Add in the top toolbar to create your first website.")
                )
            } else {
                List {
                    ForEach(displayedWebsites) { website in
                        HStack(spacing: DesignTokens.spacingSm) {
                            if isSorting, let siteId = Int(website.originalId) {
                                Button {
                                    if selectedIds.contains(siteId) {
                                        selectedIds.remove(siteId)
                                    } else {
                                        selectedIds.insert(siteId)
                                    }
                                } label: {
                                    Image(systemName: selectedIds.contains(siteId) ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(selectedIds.contains(siteId) ? DesignTokens.moduleWebsites : .secondary)
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel("Select \(website.primaryDomain)")
                            }
                            WebsiteListRow(
                                website: website,
                                onDelete: {
                                    websiteToDelete = website
                                    showDeleteConfirm = true
                                },
                                onToggle: { id, isRunning in
                                    toggle(website, id: id, running: isRunning)
                                },
                                onFavorite: {
                                    toggleFavorite(website)
                                }
                            )
                        }
                    }
                    .onMove { from, to in
                        guard !favoritesOnly else { return }
                        viewModel.websites.move(fromOffsets: from, toOffset: to)
                    }
                }
                .environment(\.editMode, .constant(isSorting ? .active : .inactive))
                .listStyle(.insetGrouped)
                .refreshable {
                    viewModel.fetchWebsites()
                }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button {
                    favoritesOnly.toggle()
                } label: {
                    Label(
                        translations.get("websitesFavoritesOnly", fallback: "Favorites"),
                        systemImage: favoritesOnly ? "star.fill" : "star"
                    )
                }
                .accessibilityLabel("Filter favorite websites")
                Menu {
                    Button {
                        if isSorting {
                            saveSortOrder()
                        } else {
                            isSorting = true
                        }
                    } label: {
                        Label(isSorting ? "Save Order" : "Sort & Select", systemImage: isSorting ? "checkmark" : "arrow.up.arrow.down")
                    }
                    Button {
                        viewModel.fetchCreateOptions()
                        batchPhpResults = []
                        showBatchPhpSheet = true
                    } label: {
                        Label("Batch PHP Version", systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                    .disabled(selectedIds.isEmpty)
                    if isSorting {
                        Button("Done") {
                            isSorting = false
                            selectedIds.removeAll()
                        }
                    }
                } label: {
                    Label(translations.get("commonMore", fallback: "More"), systemImage: "ellipsis.circle")
                }
                Button {
                    showCreateSheet = true
                } label: {
                    Label(translations.get("websitesLifecycleCreateTitle", fallback: "Create Website"), systemImage: "plus")
                }
                Button {
                    viewModel.fetchWebsites()
                } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(viewModel.isLoading)
            }
        }
        .sheet(isPresented: $showCreateSheet) {
            CreateWebsiteSheet(viewModel: viewModel)
                .environmentObject(translations)
        }
        .sheet(isPresented: $showBatchPhpSheet) {
            batchPhpSheet
        }
        .confirmationDialog(
            translations.get("deleteConfirmTitle", fallback: "Confirm Deletion"),
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button(translations.get("commonDelete", fallback: "Delete"), role: .destructive) {
                guard let website = websiteToDelete, let id = Int(website.originalId) else { return }
                websiteToDelete = nil
                viewModel.deleteWebsite(id: id) { success in
                    showToast(success
                        ? translations.get("commonDeleted", fallback: "Deleted")
                        : translations.get("commonDeleteFailed", fallback: "Delete failed"))
                    viewModel.fetchWebsites()
                }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) {
                websiteToDelete = nil
            }
        } message: {
            Text(translations.get("deleteCannotUndoMessage", fallback: "This action cannot be undone."))
        }
        .operationNotice(toastText)
        .onAppear {
            viewModel.fetchWebsites()
            if ProcessInfo.processInfo.environment["ONEPANEL_OPEN_ADD_WEBSITE"] == "1" {
                showCreateSheet = true
            }
            applyDetailHook()
        }
    }

    /// 走查钩子：`ONEPANEL_OPEN_WEBSITE_DETAIL=<网站 id>` 进列表后打开详情页。
    private func applyDetailHook() {
        guard !launchDetailHookApplied,
              let raw = ProcessInfo.processInfo.environment["ONEPANEL_OPEN_WEBSITE_DETAIL"],
              let id = Int(raw) else { return }
        launchDetailHookApplied = true
        navigation.path.append(ServerRoute.website(id: id))
    }

    private func toggle(_ website: WebsiteModel, id: Int, running: Bool) {
        viewModel.toggleStatus(id: id, currentStatus: website.status) { success in
            showToast(success
                ? translations.get("commonSaveSuccess", fallback: "Saved")
                : translations.get("commonSaveFailed", fallback: "Save failed"))
            viewModel.fetchWebsites()
        }
    }

    private func toggleFavorite(_ website: WebsiteModel) {
        guard let id = Int(website.originalId) else { return }
        let target = !website.favorite
        Task {
            let ok = await dnsStore.toggleWebsiteFavorite(
                id: id,
                favorite: target,
                failureFallback: translations.get("commonSaveFailed", fallback: "Save failed")
            )
            if ok {
                if let index = viewModel.websites.firstIndex(where: { $0.originalId == website.originalId }) {
                    viewModel.websites[index].favorite = target
                }
            } else if let err = dnsStore.errorMessage {
                showToast(err)
            }
        }
    }

    private func saveSortOrder() {
        let ids = viewModel.websites.compactMap { Int($0.originalId) }
        Task {
            let ok = await dnsStore.updateWebsiteSort(
                ids: ids,
                failureFallback: translations.get("commonSaveFailed", fallback: "Save failed")
            )
            isSorting = false
            showToast(ok
                ? translations.get("commonSaveSuccess", fallback: "Saved")
                : (dnsStore.errorMessage ?? translations.get("commonSaveFailed", fallback: "Save failed")))
        }
    }

    private var batchPhpSheet: some View {
        NavigationStack {
            Form {
                Section("Selected Websites (\(selectedIds.count))") {
                    Picker("PHP Runtime", selection: $batchRuntimeId) {
                        Text("Static / None").tag(0)
                        ForEach(viewModel.createRuntimes) { runtime in
                            Text(runtime.name).tag(runtime.id)
                        }
                    }
                    Toggle("Create index file", isOn: $batchCreateIndex)
                }
                if !batchPhpResults.isEmpty {
                    Section("Results") {
                        ForEach(batchPhpResults) { item in
                            HStack {
                                Text(item.domain.isEmpty ? "#\(item.id)" : item.domain)
                                    .font(.caption.weight(.medium))
                                Spacer()
                                StatusBadge(
                                    text: item.status,
                                    color: item.isSuccess ? DesignTokens.semanticSuccess : DesignTokens.semanticDanger
                                )
                            }
                            if !item.message.isEmpty {
                                Text(item.message).font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Batch Switch PHP")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(translations.get("commonClose", fallback: "Close")) { showBatchPhpSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        let ids = Array(selectedIds)
                        Task {
                            if let results = await dnsStore.batchUpdatePhpVersion(
                                ids: ids,
                                runtimeId: batchRuntimeId,
                                createIndexFile: batchCreateIndex,
                                failureFallback: "Batch update failed"
                            ) {
                                batchPhpResults = results
                                viewModel.fetchWebsites()
                            } else if let err = dnsStore.errorMessage {
                                showToast(err)
                            }
                        }
                    }
                    .disabled(selectedIds.isEmpty)
                }
            }
        }
    }

    private func showToast(_ text: String) {
        toastText = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            if toastText == text {
                toastText = nil
            }
        }
    }
}

/// 网站行内容：主域名、状态徽标与备注。
private struct WebsiteRow: View {
    let website: WebsiteModel
    let onFavorite: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button(action: onFavorite) {
                    Image(systemName: website.favorite ? "star.fill" : "star")
                        .foregroundStyle(website.favorite ? DesignTokens.semanticWarning : .secondary)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(website.favorite ? "Unfavorite \(website.primaryDomain)" : "Favorite \(website.primaryDomain)")
                Text(website.primaryDomain)
                    .font(.headline)
                Spacer()
                StatusBadge(
                    text: website.status,
                    color: StatusPalette.websiteStatus(website.status)
                )
            }
            if !website.remark.isEmpty {
                Text(website.remark)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

/// 列表行：进入详情 + 滑动删除 + 滑动启停。
private struct WebsiteListRow: View {
    let website: WebsiteModel
    let onDelete: () -> Void
    let onToggle: (Int, Bool) -> Void
    let onFavorite: () -> Void
    @EnvironmentObject var translations: TranslationsManager

    var body: some View {
        Group {
            if let id = Int(website.originalId) {
                NavigationLink(value: ServerRoute.website(id: id)) {
                    WebsiteRow(website: website, onFavorite: onFavorite)
                }
            } else {
                WebsiteRow(website: website, onFavorite: onFavorite)
            }
        }
        .tint(.primary)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive, action: onDelete) {
                Label(translations.get("commonDelete", fallback: "Delete"), systemImage: "trash")
            }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: false) {
            leadingActions
        }
    }

    @ViewBuilder
    private var leadingActions: some View {
        let isRunning = website.status.lowercased() == "running"
        if let id = Int(website.originalId) {
            Button {
                onToggle(id, isRunning)
            } label: {
                Label(
                    translations.get(isRunning ? "commonStop" : "commonStart",
                                     fallback: isRunning ? "Stop" : "Start"),
                    systemImage: isRunning ? "stop.fill" : "play.fill"
                )
            }
            .tint(isRunning ? .orange : .green)
        }
    }
}
