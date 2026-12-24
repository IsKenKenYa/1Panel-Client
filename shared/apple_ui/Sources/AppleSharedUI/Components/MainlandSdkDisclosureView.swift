import Combine
import Foundation
import SwiftUI

/// 中国大陆第三方 SDK 披露状态管理，负责读取并排序自动扫描的开源依赖清单。
@MainActor
public final class MainlandSdkDisclosureStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var packages: [String] = []
    @Published public private(set) var isLoading: Bool = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load(refresh: Bool = false) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke(
                "getHarmonyLicensePackages",
                arguments: ["refresh": refresh]
            )
            packages = Self.parsePackages(raw)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private static func parsePackages(_ raw: Any?) -> [String] {
        let rawList: [String]
        if let strings = raw as? [String] {
            rawList = strings
        } else if let anyList = raw as? [Any] {
            rawList = anyList.compactMap { $0 as? String }
        } else {
            rawList = []
        }

        var unique: [String] = []
        var seen = Set<String>()
        for entry in rawList {
            let trimmed = entry.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, seen.insert(trimmed).inserted else { continue }
            unique.append(trimmed)
        }
        return unique.sorted { lhs, rhs in
            let order = lhs.localizedCaseInsensitiveCompare(rhs)
            if order == .orderedSame {
                return lhs < rhs
            }
            return order == .orderedAscending
        }
    }
}

/// 中国大陆第三方 SDK 披露页面（iOS / macOS 共用）。
public struct MainlandSdkDisclosureView: View {
    @Environment(\.translationsProvider) private var translations
    @StateObject private var store: MainlandSdkDisclosureStore
    @State private var searchText = ""

    public init(channel: any DataChannel) {
        _store = StateObject(wrappedValue: MainlandSdkDisclosureStore(channel: channel))
    }

    private func t(_ key: String, zh: String, en: String) -> String {
        let fallback = AppleBilingualStrings.isChinese(using: translations) ? zh : en
        return AppleBilingualStrings.resolve(key, fallback: fallback, using: translations)
    }

    private var filteredPackages: [String] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return store.packages }
        return store.packages.filter { $0.localizedCaseInsensitiveContains(query) }
    }

    private var packageCountText: String {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if query.isEmpty {
            return "\(store.packages.count)"
        }
        return "\(filteredPackages.count) / \(store.packages.count)"
    }

    public var body: some View {
        Form {
            declarationSection
            if let errorMessage = store.errorMessage {
                errorSection(message: errorMessage)
            }
            filterSection
            packagesSection
        }
        #if os(macOS)
        .formStyle(.grouped)
        #endif
        .navigationTitle(
            t(
                "settingsMainlandSdkDisclosureTitle",
                zh: "中国大陆第三方 SDK 披露",
                en: "Mainland China SDK Disclosure"
            )
        )
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            await store.load(refresh: true)
        }
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    Task { await store.load(refresh: true) }
                } label: {
                    Label(
                        t("commonRefresh", zh: "刷新", en: "Refresh"),
                        systemImage: "arrow.clockwise"
                    )
                }
                .disabled(store.isLoading)
            }
        }
        #endif
        .task {
            await store.load()
        }
    }

    private var declarationSection: some View {
        Section(
            t(
                "settingsMainlandSdkDisclosureTitle",
                zh: "中国大陆第三方 SDK 披露",
                en: "Mainland China SDK Disclosure"
            )
        ) {
            HStack(alignment: .top, spacing: SemanticColors.spacingSm) {
                Image(systemName: "checkmark.shield")
                    .foregroundStyle(SemanticColors.success)
                    .accessibilityHidden(true)
                Text(
                    t(
                        "settingsMainlandSdkNone",
                        zh: "当前未单独接入仅面向中国大陆的专有 SDK；如后续接入会在此更新。",
                        en: "No proprietary SDK dedicated to Mainland China is currently integrated. If introduced, it will be disclosed here."
                    )
                )
                .font(.body)
                .textSelection(.enabled)
            }
            .padding(.vertical, SemanticColors.spacingXs / 2)
        }
    }

    private func errorSection(message: String) -> some View {
        Section {
            VStack(alignment: .leading, spacing: SemanticColors.spacingSm) {
                HStack(alignment: .top, spacing: SemanticColors.spacingSm) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(SemanticColors.danger)
                        .accessibilityHidden(true)
                    Text(AppleBilingualStrings.localizeError(message, using: translations))
                        .font(.callout)
                        .foregroundStyle(SemanticColors.danger)
                        .textSelection(.enabled)
                }
                Button {
                    Task { await store.load(refresh: true) }
                } label: {
                    Label(
                        t("commonRetry", zh: "重试", en: "Retry"),
                        systemImage: "arrow.clockwise"
                    )
                }
                .disabled(store.isLoading)
            }
            .padding(.vertical, SemanticColors.spacingXs / 2)
        }
    }

    private var filterSection: some View {
        Section {
            HStack(spacing: SemanticColors.spacingSm) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                TextField(
                    t("commonSearch", zh: "搜索", en: "Search"),
                    text: $searchText,
                    prompt: Text(t("commonSearch", zh: "搜索", en: "Search"))
                )
                .labelsHidden()
                .frame(maxWidth: .infinity)
                #if os(iOS)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                #elseif os(macOS)
                .textFieldStyle(.plain)
                #endif

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Label(
                            t("commonClear", zh: "清空", en: "Clear"),
                            systemImage: "xmark.circle.fill"
                        )
                        .labelStyle(.iconOnly)
                        .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.borderless)
                }

                Button {
                    Task { await store.load(refresh: true) }
                } label: {
                    if store.isLoading {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        #if os(iOS)
                        Label(
                            t("commonRefresh", zh: "刷新", en: "Refresh"),
                            systemImage: "arrow.clockwise"
                        )
                        .labelStyle(.iconOnly)
                        #else
                        Label(
                            t("commonRefresh", zh: "刷新", en: "Refresh"),
                            systemImage: "arrow.clockwise"
                        )
                        #endif
                    }
                }
                .buttonStyle(.borderless)
                .disabled(store.isLoading)
                .accessibilityLabel(t("commonRefresh", zh: "刷新", en: "Refresh"))
                #if os(macOS)
                .help(t("commonRefresh", zh: "刷新", en: "Refresh"))
                #endif
            }
        }
    }

    private var packagesSection: some View {
        let items = filteredPackages
        return Section {
            if store.isLoading && store.packages.isEmpty {
                HStack(spacing: SemanticColors.spacingSm) {
                    ProgressView()
                        .controlSize(.small)
                    Text(t("commonLoading", zh: "加载中...", en: "Loading..."))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            } else if store.packages.isEmpty {
                Text(
                    t(
                        "settingsMainlandSdkAutoScanEmpty",
                        zh: "未读取到依赖信息，请点击右上角刷新重试。",
                        en: "No dependency data found. Tap refresh and try again."
                    )
                )
                .font(.callout)
                .foregroundStyle(.secondary)
            } else if items.isEmpty {
                Text(t("commonEmpty", zh: "暂无数据", en: "No data"))
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(items, id: \.self) { packageName in
                    HStack(spacing: SemanticColors.spacingSm) {
                        Image(systemName: "puzzlepiece.extension")
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                        Text(packageName)
                            .font(.body)
                            .textSelection(.enabled)
                    }
                }
            }
        } header: {
            HStack {
                Text(
                    t(
                        "settingsMainlandSdkAutoScanTitle",
                        zh: "自动扫描依赖清单",
                        en: "Auto-scanned Dependency List"
                    )
                )
                Spacer()
                Text(packageCountText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
    }
}
