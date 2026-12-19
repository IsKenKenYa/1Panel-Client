import AppleSharedUI
import SwiftUI

/// macOS 网站列表：列表行承载域名、备注与状态，行内直接暴露详情、启停与删除。
struct WebsitesView: View {
    @StateObject private var viewModel = WebsitesViewModel()
    @StateObject private var dnsStore = WebsiteDnsStore(channel: MacOSDataChannel(channelManager: .shared))
    @EnvironmentObject var theme: ThemeManager
    @EnvironmentObject var translations: TranslationsManager

    @State private var websiteToDelete: WebsiteModel?
    @State private var showDeleteConfirm = false
    @State private var detailWebsite: WebsiteModel?
    @State private var showDnsSheet = false
    @State private var favoritesOnly = false
    @State private var selectedIds: Set<Int> = []
    @State private var showBatchPhpSheet = false
    @State private var batchRuntimeId = 0
    @State private var batchCreateIndex = false
    @State private var batchPhpResults: [WebsitePhpBatchItemResult] = []
    @State private var notice: String?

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
                    message: translations.get("websitesListEmptyTitle", fallback: "No websites found")
                )
            } else {
                List {
                    ForEach(displayedWebsites) { website in
                        HStack(spacing: DesignTokens.spacingSm) {
                            if let siteId = Int(website.originalId) {
                                Button {
                                    if selectedIds.contains(siteId) { selectedIds.remove(siteId) }
                                    else { selectedIds.insert(siteId) }
                                } label: {
                                    Image(systemName: selectedIds.contains(siteId) ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(selectedIds.contains(siteId) ? DesignTokens.moduleWebsites : .secondary)
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel("Select \(website.primaryDomain)")
                            }
                            Button {
                                toggleFavorite(website)
                            } label: {
                                Image(systemName: website.favorite ? "star.fill" : "star")
                                    .foregroundStyle(website.favorite ? DesignTokens.semanticWarning : .secondary)
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel(website.favorite ? "Unfavorite \(website.primaryDomain)" : "Favorite \(website.primaryDomain)")
                            row(website)
                        }
                    }
                    .onMove { from, to in
                        guard !favoritesOnly else { return }
                        viewModel.websites.move(fromOffsets: from, toOffset: to)
                    }
                }
                .listStyle(.inset)
            }
        }
        .navigationTitle(translations.get("serverModuleWebsites", fallback: "Websites"))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    favoritesOnly.toggle()
                } label: {
                    Label("Favorites", systemImage: favoritesOnly ? "star.fill" : "star")
                }
                .help("Filter favorite websites")
            }
            ToolbarItem(placement: .automatic) {
                Button {
                    showDnsSheet = true
                } label: {
                    Label("DNS Records", systemImage: "network")
                }
                .help("Manage DNS records")
            }
            ToolbarItem(placement: .automatic) {
                Menu {
                    Button {
                        saveSortOrder()
                    } label: {
                        Label("Save Sort Order", systemImage: "arrow.up.arrow.down")
                    }
                    Button {
                        batchPhpResults = []
                        Task { await viewModel.fetchRuntimes() }
                        showBatchPhpSheet = true
                    } label: {
                        Label("Batch Switch PHP", systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                    .disabled(selectedIds.isEmpty)
                } label: {
                    Label("More", systemImage: "ellipsis.circle")
                }
            }
            ToolbarItem(placement: .automatic) {
                if viewModel.isProcessing {
                    ProgressView().controlSize(.small)
                } else {
                    Button {
                        viewModel.fetchWebsites()
                    } label: {
                        Label(translations.get("commonRefresh", fallback: "Refresh"),
                              systemImage: "arrow.clockwise")
                    }
                    .help(translations.get("commonRefresh", fallback: "Refresh"))
                }
            }
        }
        .confirmationDialog(
            translations.get("deleteConfirmTitle", fallback: "Confirm Deletion"),
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button(translations.get("commonDelete", fallback: "Delete"), role: .destructive) {
                guard let website = websiteToDelete else { return }
                websiteToDelete = nil
                Task { await viewModel.deleteWebsite(id: website.originalId) }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) {
                websiteToDelete = nil
            }
        } message: {
            Text(websiteToDelete.map { "\($0.primaryDomain)\n" } ?? ""
                 + translations.get("deleteCannotUndoMessage",
                                    fallback: "This action cannot be undone."))
        }
        .alert(
            translations.get("commonError", fallback: "Error"),
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )
        ) {
            Button(translations.get("commonOk", fallback: "OK"), role: .cancel) {
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .operationNotice(notice)
        .onAppear { viewModel.fetchWebsites() }
        .sheet(isPresented: $showDnsSheet) {
            WebsiteDnsRecordsView()
                .frame(minWidth: 780, minHeight: 520)
        }
        .sheet(isPresented: $showBatchPhpSheet) {
            batchPhpSheet
        }
        .sheet(item: $detailWebsite) { website in
            WebsiteDetailView(website: website)
                .frame(minWidth: 880, minHeight: 640)
                .id(website.id)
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
            } else {
                viewModel.errorMessage = dnsStore.errorMessage
            }
        }
    }

    private func saveSortOrder() {
        let ids = viewModel.websites.compactMap { Int($0.originalId) }
        Task {
            let ok = await dnsStore.updateWebsiteSort(ids: ids, failureFallback: "Save failed")
            if ok { $notice.showOperationNotice("Sort order saved") }
            else { viewModel.errorMessage = dnsStore.errorMessage }
        }
    }

    private var batchPhpSheet: some View {
        VStack(alignment: .leading, spacing: DesignTokens.spacingMd) {
            Text("Batch Switch PHP (\(selectedIds.count))").font(.headline)
            Form {
                Picker("PHP Runtime", selection: $batchRuntimeId) {
                    Text("Static / None").tag(0)
                    ForEach(viewModel.runtimes, id: \.id) { runtime in
                        Text(runtime.name).tag(runtime.id)
                    }
                }
                Toggle("Create index file", isOn: $batchCreateIndex)
            }
            .formStyle(.grouped)
            if !batchPhpResults.isEmpty {
                List(batchPhpResults) { item in
                    HStack {
                        Text(item.domain.isEmpty ? "#\(item.id)" : item.domain)
                        Spacer()
                        StatusBadge(
                            text: item.status,
                            color: item.isSuccess ? DesignTokens.semanticSuccess : DesignTokens.semanticDanger
                        )
                    }
                }
                .frame(maxHeight: 160)
            }
            HStack {
                Spacer()
                Button(translations.get("commonClose", fallback: "Close")) { showBatchPhpSheet = false }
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
                        } else {
                            viewModel.errorMessage = dnsStore.errorMessage
                        }
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(selectedIds.isEmpty)
            }
        }
        .padding(DesignTokens.spacingLg)
        .frame(width: 460)
    }

    private func row(_ website: WebsiteModel) -> some View {
        let isRunning = website.status.lowercased() == "running"
        return ModuleRow(
            icon: "globe",
            iconColor: DesignTokens.moduleWebsites,
            title: website.primaryDomain,
            subtitle: website.remark,
            badge: (website.status.isEmpty ? "--" : website.status,
                    isRunning ? DesignTokens.semanticSuccess : DesignTokens.semanticDanger),
            onOpen: { detailWebsite = website }
        ) {
            RowActionsMenu {
                Button {
                    detailWebsite = website
                } label: {
                    Label(translations.get("websitesDetailTitle", fallback: "Site details"),
                          systemImage: "info.circle")
                }
                Button {
                    Task {
                        await viewModel.toggleWebsiteStatus(
                            id: website.originalId,
                            currentStatus: website.status
                        )
                    }
                } label: {
                    Label(isRunning
                          ? translations.get("commonStop", fallback: "Stop")
                          : translations.get("commonStart", fallback: "Start"),
                          systemImage: isRunning ? "stop.fill" : "play.fill")
                }
                Divider()
                Button(role: .destructive) {
                    websiteToDelete = website
                    showDeleteConfirm = true
                } label: {
                    Label(translations.get("commonDelete", fallback: "Delete"),
                          systemImage: "trash")
                }
            }
            .disabled(viewModel.isProcessing)
        }
        .contextMenu {
            Button {
                detailWebsite = website
            } label: {
                Label(translations.get("websitesDetailTitle", fallback: "Site details"),
                      systemImage: "info.circle")
            }
            Button {
                Task {
                    await viewModel.toggleWebsiteStatus(
                        id: website.originalId,
                        currentStatus: website.status
                    )
                }
            } label: {
                Label(
                    isRunning
                        ? translations.get("commonStop", fallback: "Stop")
                        : translations.get("commonStart", fallback: "Start"),
                    systemImage: isRunning ? "stop.fill" : "play.fill"
                )
            }
            Divider()
            Button(role: .destructive) {
                websiteToDelete = website
                showDeleteConfirm = true
            } label: {
                Label(translations.get("commonDelete", fallback: "Delete"),
                      systemImage: "trash")
            }
        }
    }
}