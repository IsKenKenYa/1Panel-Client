import AVFoundation
import AVKit
import Combine
import Foundation
import PDFKit
import SwiftUI

#if canImport(UIKit)
import UIKit
private typealias NativePreviewPlatformImage = UIImage
#elseif canImport(AppKit)
import AppKit
private typealias NativePreviewPlatformImage = NSImage
#endif

// MARK: - 预览载荷与状态

/// 原生文件媒体预览载荷，由 Dart 侧 `getNativeFilePreview` 返回并解析。
public struct NativeFileMediaPreviewPayload: Equatable, Sendable {
    public let kind: String
    public let localPath: String?
    public let fileName: String
    public let size: Int
    public let content: String

    public init(
        kind: String,
        localPath: String? = nil,
        fileName: String,
        size: Int = 0,
        content: String = ""
    ) {
        self.kind = kind
        self.localPath = localPath
        self.fileName = fileName
        self.size = size
        self.content = content
    }
}

/// 原生文件媒体预览状态管理：负责会话加载、文本保存与退出释放。
@MainActor
public final class NativeFileMediaPreviewStore: ObservableObject {
    private let channel: any DataChannel
    private let filePath: String
    private let fileName: String
    private let sessionId: String

    @Published public private(set) var payload: NativeFileMediaPreviewPayload?
    @Published public var editableText: String = ""
    @Published public private(set) var isLoading: Bool = false
    @Published public private(set) var isSaving: Bool = false
    @Published public var errorMessage: String?

    /// 每次成功加载后递增，让媒体视图在同路径刷新时重新读取磁盘文件。
    @Published private(set) var loadRevision: Int = 0

    private var loadGeneration: Int = 0

    public var hasUnsavedTextChanges: Bool {
        guard let payload, payload.kind == "text" || payload.kind == "markdown" else {
            return false
        }
        return editableText != payload.content
    }

    public init(channel: any DataChannel, filePath: String, fileName: String) {
        self.channel = channel
        self.filePath = filePath
        self.fileName = fileName
        self.sessionId = UUID().uuidString
    }

    public func load() async {
        guard !isLoading && !isSaving else { return }
        loadGeneration += 1
        let generation = loadGeneration
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke(
                "getNativeFilePreview",
                arguments: [
                    "path": filePath,
                    "name": fileName,
                    "session": sessionId,
                ]
            )
            guard generation == loadGeneration else { return }
            guard let dict = raw as? [String: Any] else {
                errorMessage = "Invalid preview response"
                return
            }
            if dict["success"] != nil && !dpBool(dict["success"]) {
                let message = dpString(dict["error"])
                errorMessage = message.isEmpty ? "Failed to load file" : message
                return
            }
            let kind = dpString(dict["kind"])
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
            guard !kind.isEmpty else {
                let message = dpString(dict["error"])
                errorMessage = message.isEmpty ? "Failed to load file" : message
                return
            }
            let rawPath = dpString(dict["localPath"]).trimmingCharacters(in: .whitespacesAndNewlines)
            let localPath: String? = rawPath.isEmpty ? nil : rawPath
            let resolvedName: String = {
                let candidate = dpString(dict["fileName"])
                if !candidate.isEmpty { return candidate }
                let fallback = dpString(dict["name"])
                return fallback.isEmpty ? fileName : fallback
            }()
            let size = parsePayloadInt(dict["size"])
            let content = dict["content"] as? String ?? ""
            let parsed = NativeFileMediaPreviewPayload(
                kind: kind,
                localPath: localPath,
                fileName: resolvedName,
                size: size,
                content: content
            )
            payload = parsed
            if kind == "text" || kind == "markdown" {
                editableText = content
            } else {
                editableText = ""
            }
            errorMessage = nil
            loadRevision += 1
        } catch is CancellationError {
            return
        } catch {
            guard generation == loadGeneration else { return }
            errorMessage = error.localizedDescription
        }
    }

    public func saveText() async -> Bool {
        guard !isLoading && !isSaving else { return false }
        let textToSave = editableText
        isSaving = true
        defer { isSaving = false }
        do {
            let raw = try await channel.invoke(
                "saveFileContentHandler",
                arguments: [
                    "path": filePath,
                    "content": textToSave,
                ]
            )
            let succeeded: Bool
            var failureReason = ""
            if let dict = raw as? [String: Any] {
                succeeded = dpBool(dict["success"])
                failureReason = dpString(dict["error"])
            } else if let flag = raw as? Bool {
                succeeded = flag
            } else {
                succeeded = false
            }
            guard succeeded else {
                errorMessage = failureReason.isEmpty ? "Failed to save file" : failureReason
                return false
            }
            if let current = payload {
                payload = NativeFileMediaPreviewPayload(
                    kind: current.kind,
                    localPath: current.localPath,
                    fileName: current.fileName,
                    size: textToSave.utf8.count,
                    content: textToSave
                )
            }
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    public func releaseSession() async {
        _ = try? await channel.invoke(
            "releaseNativeFilePreview",
            arguments: ["session": sessionId]
        )
    }

    private func parsePayloadInt(_ raw: Any?) -> Int {
        if let value = raw as? Int64 { return Int(clamping: value) }
        return dpInt(raw)
    }
}

// MARK: - 共享媒体预览入口视图

/// 原生文件多格式预览视图：按载荷类型分发至图片、PDF、音频、视频、文本、Markdown 或二进制占位界面。
public struct NativeFileMediaPreviewView: View {
    @Environment(\.translationsProvider) private var translations
    @StateObject private var store: NativeFileMediaPreviewStore
    @State private var showMarkdownPreview = false
    @State private var notice: String?
    @State private var showDiscardReloadConfirm = false

    private let initialFileName: String

    public init(channel: any DataChannel, filePath: String, fileName: String) {
        self.initialFileName = fileName
        _store = StateObject(
            wrappedValue: NativeFileMediaPreviewStore(
                channel: channel,
                filePath: filePath,
                fileName: fileName
            )
        )
    }

    private func t(_ key: String, en: String, zh: String) -> String {
        let fallback = AppleBilingualStrings.isChinese(using: translations) ? zh : en
        return translations?.get(key, fallback: fallback) ?? fallback
    }

    private var resolvedTitle: String {
        let name = store.payload?.fileName ?? initialFileName
        return name.isEmpty ? initialFileName : name
    }

    public var body: some View {
        Group {
            if store.isLoading && store.payload == nil {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.payload == nil {
                ErrorView(
                    message: AppleBilingualStrings.localizeError(errorMessage, using: translations)
                ) {
                    Task { await reload() }
                }
            } else if let payload = store.payload {
                previewContent(for: payload)
            } else {
                LoadingView()
            }
        }
        .navigationTitle(resolvedTitle)
        #if canImport(UIKit)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    if store.hasUnsavedTextChanges {
                        showDiscardReloadConfirm = true
                    } else {
                        Task { await reload() }
                    }
                } label: {
                    Label(
                        t("commonReload", en: "Reload", zh: "重新加载"),
                        systemImage: "arrow.clockwise"
                    )
                }
                .disabled(store.isLoading || store.isSaving)
                .accessibilityLabel(t("commonReload", en: "Reload", zh: "重新加载"))
            }
            if store.hasUnsavedTextChanges || store.isSaving {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Task { await save() }
                    } label: {
                        if store.isSaving {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Text(t("commonSave", en: "Save", zh: "保存"))
                        }
                    }
                    .prominentActionButton()
                    .disabled(store.isLoading || store.isSaving || !store.hasUnsavedTextChanges)
                    .accessibilityLabel(t("commonSave", en: "Save", zh: "保存"))
                }
            }
        }
        .confirmationDialog(
            t("filesEditorUnsaved", en: "Unsaved changes", zh: "有未保存更改"),
            isPresented: $showDiscardReloadConfirm,
            titleVisibility: .visible
        ) {
            Button(
                t("filesEditorDiscardChanges", en: "Discard Changes", zh: "放弃更改"),
                role: .destructive
            ) {
                Task { await reload() }
            }
            Button(t("commonCancel", en: "Cancel", zh: "取消"), role: .cancel) {}
        } message: {
            Text(
                t(
                    "filesEditorReloadDiscardMessage",
                    en: "Reloading from the server will discard your unsaved edits.",
                    zh: "重新加载服务器内容将丢弃当前未保存的修改。"
                )
            )
        }
        .operationNotice(notice)
        .task {
            await store.load()
        }
        .onDisappear {
            Task { await store.releaseSession() }
        }
    }

    @ViewBuilder
    private func previewContent(for payload: NativeFileMediaPreviewPayload) -> some View {
        switch payload.kind {
        case "image":
            NativeImagePreviewPane(
                localPath: payload.localPath,
                revision: store.loadRevision,
                t: t
            )
        case "pdf":
            NativePDFPreviewPane(
                localPath: payload.localPath,
                fileName: payload.fileName,
                size: payload.size,
                revision: store.loadRevision,
                t: t
            )
        case "audio":
            NativeAudioPreviewPane(
                localPath: payload.localPath,
                fileName: payload.fileName,
                size: payload.size,
                revision: store.loadRevision,
                t: t
            )
        case "video":
            NativeVideoPreviewPane(
                localPath: payload.localPath,
                revision: store.loadRevision,
                t: t
            )
        case "text", "markdown":
            textAndMarkdownPane(for: payload)
        default:
            binaryEmptyState(for: payload)
        }
    }

    @ViewBuilder
    private func textAndMarkdownPane(for payload: NativeFileMediaPreviewPayload) -> some View {
        VStack(spacing: 0) {
            if payload.kind == "markdown" {
                HStack(spacing: SemanticColors.spacingMd) {
                    Picker(
                        t("filePreviewMode", en: "Mode", zh: "模式"),
                        selection: $showMarkdownPreview
                    ) {
                        Text(t("filePreviewEditMode", en: "Edit", zh: "编辑"))
                            .tag(false)
                        Text(t("filePreviewRenderMode", en: "Preview", zh: "预览"))
                            .tag(true)
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 220)

                    Spacer()

                    if payload.size > 0 {
                        Text(dpFormatBytes(Int64(payload.size)))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
                .padding(.horizontal, SemanticColors.spacingLg)
                .padding(.vertical, SemanticColors.spacingSm)

                Divider()
            }

            if store.isLoading {
                ProgressView()
                    .progressViewStyle(.linear)
                    .frame(maxWidth: .infinity)
            }

            if payload.kind == "markdown" && showMarkdownPreview {
                ScrollView {
                    NativeMarkdownDocumentView(markdown: store.editableText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(SemanticColors.spacingLg)
                }
            } else {
                TextEditor(text: $store.editableText)
                    .font(.system(.callout, design: .monospaced))
                    .autocorrectionDisabled()
                    #if canImport(UIKit)
                    .textInputAutocapitalization(.never)
                    #endif
                    .scrollContentBackground(.visible)
                    .disabled(store.isLoading)
            }
        }
    }

    private func binaryEmptyState(for payload: NativeFileMediaPreviewPayload) -> some View {
        let formattedSize = dpFormatBytes(Int64(payload.size))
        let description = payload.fileName.isEmpty
            ? formattedSize
            : "\(payload.fileName) · \(formattedSize)"
        return EmptyStateView(
            icon: "doc.fill",
            message: t(
                "filePreviewUnsupported",
                en: "This file type cannot be previewed",
                zh: "当前文件类型不支持预览"
            ),
            description: description
        )
    }

    private func reload() async {
        await store.load()
        if let errorMessage = store.errorMessage, store.payload != nil {
            $notice.showOperationNotice(
                AppleBilingualStrings.localizeError(errorMessage, using: translations)
            )
        }
    }

    private func save() async {
        let saved = await store.saveText()
        if saved {
            $notice.showOperationNotice(
                t("fileSaveSuccess", en: "File saved", zh: "文件已保存")
            )
        } else {
            let fallback = t("fileSaveFailed", en: "Failed to save file", zh: "保存文件失败")
            let raw = store.errorMessage ?? fallback
            $notice.showOperationNotice(
                AppleBilingualStrings.localizeError(raw, using: translations)
            )
        }
    }
}

// MARK: - 块级 Markdown 渲染（基于 Foundation PresentationIntent）

private struct NativeMarkdownTableRow: Identifiable {
    let id: Int
    let isHeader: Bool
    let cells: [AttributedString]
}

private struct NativeMarkdownBlock: Identifiable {
    enum Kind {
        case heading(Int)
        case codeBlock(String?)
        case listItem(ordered: Bool, ordinal: Int, depth: Int)
        case table([NativeMarkdownTableRow])
        case thematicBreak
        case paragraph
    }

    let id: Int
    let kind: Kind
    let isBlockQuote: Bool
    let content: AttributedString
}

private struct NativeMarkdownDocumentView: View {
    let markdown: String

    private var blocks: [NativeMarkdownBlock] {
        guard let parsed = try? AttributedString(
            markdown: markdown,
            options: AttributedString.MarkdownParsingOptions(
                allowsExtendedAttributes: true,
                interpretedSyntax: .full,
                failurePolicy: .returnPartiallyParsedIfPossible
            )
        ) else {
            return [
                NativeMarkdownBlock(
                    id: 0,
                    kind: .paragraph,
                    isBlockQuote: false,
                    content: AttributedString(markdown)
                ),
            ]
        }

        enum PendingBlock {
            case standard(identity: Int, intent: PresentationIntent?, content: AttributedString)
            case table(identity: Int, isBlockQuote: Bool, runs: [(PresentationIntent, AttributedString)])
        }

        var grouped: [PendingBlock] = []
        for run in parsed.runs {
            let intent = run.presentationIntent
            let slice = AttributedString(parsed[run.range])

            if let intent, let tableId = Self.tableIdentity(for: intent) {
                let isQuote = Self.containsBlockQuote(intent.components)
                if case .table(let lastId, let lastQuote, var runs) = grouped.last, lastId == tableId {
                    runs.append((intent, slice))
                    grouped[grouped.count - 1] = .table(
                        identity: lastId,
                        isBlockQuote: lastQuote || isQuote,
                        runs: runs
                    )
                } else {
                    grouped.append(.table(identity: tableId, isBlockQuote: isQuote, runs: [(intent, slice)]))
                }
                continue
            }

            let blockIdentity = Self.primaryBlockIdentity(for: intent)
            if case .standard(let lastId, let lastIntent, var content) = grouped.last,
               lastId == blockIdentity {
                content.append(slice)
                grouped[grouped.count - 1] = .standard(
                    identity: lastId,
                    intent: lastIntent,
                    content: content
                )
            } else {
                grouped.append(.standard(identity: blockIdentity, intent: intent, content: slice))
            }
        }

        return grouped.enumerated().map { index, item in
            switch item {
            case .table(_, let isQuote, let runs):
                return NativeMarkdownBlock(
                    id: index,
                    kind: .table(Self.buildTableRows(from: runs)),
                    isBlockQuote: isQuote,
                    content: AttributedString()
                )
            case .standard(_, let intent, let content):
                let components = intent?.components ?? []
                let isQuote = Self.containsBlockQuote(components)
                let kind = Self.resolveBlockKind(from: components)
                return NativeMarkdownBlock(
                    id: index,
                    kind: kind,
                    isBlockQuote: isQuote,
                    content: content
                )
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: SemanticColors.spacingMd) {
            ForEach(blocks) { block in
                blockView(block)
            }
        }
        .textSelection(.enabled)
    }

    @ViewBuilder
    private func blockView(_ block: NativeMarkdownBlock) -> some View {
        let baseView = innerBlockView(block)
        if block.isBlockQuote {
            HStack(alignment: .top, spacing: SemanticColors.spacingSm) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(SemanticColors.info)
                    .frame(width: 3)
                baseView
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, SemanticColors.spacingXs / 2)
        } else {
            baseView
        }
    }

    @ViewBuilder
    private func innerBlockView(_ block: NativeMarkdownBlock) -> some View {
        switch block.kind {
        case .heading(let level):
            Text(block.content)
                .font(headingFont(for: level))
                .fontWeight(.semibold)
                .padding(.top, level <= 2 ? SemanticColors.spacingXs : 0)
        case .codeBlock(let languageHint):
            VStack(alignment: .leading, spacing: SemanticColors.spacingXs) {
                if let languageHint, !languageHint.isEmpty {
                    Text(languageHint)
                        .font(.caption2.monospaced())
                        .foregroundStyle(.secondary)
                }
                ScrollView(.horizontal) {
                    Text(block.content)
                        .font(.system(.callout, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(SemanticColors.spacingMd)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                SemanticColors.surface,
                in: RoundedRectangle(cornerRadius: SemanticColors.radiusSm, style: .continuous)
            )
        case .listItem(let ordered, let ordinal, let depth):
            HStack(alignment: .firstTextBaseline, spacing: SemanticColors.spacingSm) {
                Text(ordered ? "\(ordinal)." : "•")
                    .font(.body.monospacedDigit())
                    .foregroundStyle(.secondary)
                Text(block.content)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.leading, CGFloat(depth + 1) * SemanticColors.spacingMd)
        case .table(let rows):
            ScrollView(.horizontal) {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(rows) { row in
                        HStack(alignment: .top, spacing: SemanticColors.spacingMd) {
                            ForEach(Array(row.cells.enumerated()), id: \.offset) { _, cell in
                                Text(cell)
                                    .font(row.isHeader ? .subheadline.weight(.semibold) : .subheadline)
                                    .frame(minWidth: 96, alignment: .leading)
                            }
                        }
                        .padding(.horizontal, SemanticColors.spacingSm)
                        .padding(.vertical, SemanticColors.spacingXs)
                        .background(row.isHeader ? SemanticColors.surface : Color.clear)
                        Divider()
                    }
                }
                .overlay(
                    RoundedRectangle(cornerRadius: SemanticColors.radiusSm, style: .continuous)
                        .stroke(SemanticColors.surface, lineWidth: 1)
                )
            }
        case .thematicBreak:
            Divider()
                .padding(.vertical, SemanticColors.spacingXs)
        case .paragraph:
            Text(block.content)
                .font(.body)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func headingFont(for level: Int) -> Font {
        switch level {
        case 1: return .title
        case 2: return .title2
        case 3: return .title3
        default: return .headline
        }
    }

    private static func containsBlockQuote(_ components: [PresentationIntent.IntentType]) -> Bool {
        components.contains { component in
            if case .blockQuote = component.kind { return true }
            return false
        }
    }

    private static func tableIdentity(for intent: PresentationIntent) -> Int? {
        for component in intent.components {
            if case .table = component.kind {
                return component.identity
            }
        }
        return nil
    }

    private static func buildTableRows(
        from runs: [(PresentationIntent, AttributedString)]
    ) -> [NativeMarkdownTableRow] {
        var rows: [(rowId: Int, isHeader: Bool, cells: [(col: Int, content: AttributedString)])] = []
        for (intent, slice) in runs {
            var rowId = -1
            var isHeader = false
            var colIndex = 0
            for component in intent.components {
                switch component.kind {
                case .tableHeaderRow:
                    rowId = component.identity
                    isHeader = true
                case .tableRow:
                    rowId = component.identity
                case .tableCell(let columnIndex):
                    colIndex = columnIndex
                default:
                    break
                }
            }
            if let existingRowIdx = rows.firstIndex(where: { $0.rowId == rowId }) {
                if let cellIdx = rows[existingRowIdx].cells.firstIndex(where: { $0.col == colIndex }) {
                    rows[existingRowIdx].cells[cellIdx].content.append(slice)
                } else {
                    rows[existingRowIdx].cells.append((col: colIndex, content: slice))
                }
            } else {
                rows.append((rowId: rowId, isHeader: isHeader, cells: [(col: colIndex, content: slice)]))
            }
        }
        return rows.enumerated().map { idx, row in
            let maxCol = row.cells.map(\.col).max() ?? -1
            var orderedCells = Array(repeating: AttributedString(), count: max(0, maxCol + 1))
            for cell in row.cells where cell.col >= 0 && cell.col < orderedCells.count {
                orderedCells[cell.col] = cell.content
            }
            return NativeMarkdownTableRow(id: idx, isHeader: row.isHeader, cells: orderedCells)
        }
    }

    private static func primaryBlockIdentity(for intent: PresentationIntent?) -> Int {
        guard let components = intent?.components else { return -1 }
        for component in components {
            switch component.kind {
            case .header, .codeBlock, .listItem, .thematicBreak, .paragraph:
                return component.identity
            default:
                continue
            }
        }
        return components.first?.identity ?? -1
    }

    private static func resolveBlockKind(
        from components: [PresentationIntent.IntentType]
    ) -> NativeMarkdownBlock.Kind {
        // components 按从内到外排列：取最近一层列表容器决定有序/无序标记，并统计嵌套深度。
        var nearestOrdered: Bool?
        var listDepth = 0
        for component in components {
            switch component.kind {
            case .orderedList:
                if nearestOrdered == nil { nearestOrdered = true }
                listDepth += 1
            case .unorderedList:
                if nearestOrdered == nil { nearestOrdered = false }
                listDepth += 1
            default:
                break
            }
        }
        for component in components {
            switch component.kind {
            case .header(let level):
                return .heading(level)
            case .codeBlock(let languageHint):
                return .codeBlock(languageHint)
            case .listItem(let ordinal):
                return .listItem(
                    ordered: nearestOrdered ?? false,
                    ordinal: ordinal,
                    depth: max(0, listDepth - 1)
                )
            case .thematicBreak:
                return .thematicBreak
            default:
                continue
            }
        }
        return .paragraph
    }
}

// MARK: - 图片预览

private struct NativeImagePreviewPane: View {
    private static let minZoom: CGFloat = 0.25
    private static let maxZoom: CGFloat = 4.0
    private static let zoomStep: CGFloat = 0.25

    let localPath: String?
    let revision: Int
    let t: (String, String, String) -> String

    @State private var image: NativePreviewPlatformImage?
    @State private var loadFailed = false
    @State private var zoomScale: CGFloat = 1.0

    private var taskKey: String {
        "\(localPath ?? "")#\(revision)"
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            if let image {
                GeometryReader { geometry in
                    let baseSize = fittedImageSize(for: image, in: geometry.size)
                    let displayWidth = max(baseSize.width * zoomScale, 1)
                    let displayHeight = max(baseSize.height * zoomScale, 1)

                    ScrollView([.horizontal, .vertical]) {
                        platformSwiftUIImage(image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: displayWidth, height: displayHeight)
                            .frame(
                                minWidth: geometry.size.width,
                                minHeight: geometry.size.height,
                                alignment: .center
                            )
                    }
                }
                .background(SemanticColors.background)

                zoomControls
                    .padding(.bottom, SemanticColors.spacingLg)
            } else if loadFailed {
                EmptyStateView(
                    icon: "photo.badge.exclamationmark",
                    message: t(
                        "filePreviewImageLoadFailed",
                        "Unable to load image preview",
                        "无法加载图片预览"
                    )
                )
            } else {
                LoadingView()
            }
        }
        .task(id: taskKey) {
            zoomScale = 1.0
            loadFailed = false
            image = nil
            guard let localPath, !localPath.isEmpty,
                  let loaded = loadPlatformImage(contentsOfFile: localPath) else {
                loadFailed = true
                return
            }
            image = loaded
        }
    }

    private var zoomControls: some View {
        let percentage = Int((zoomScale * 100).rounded())
        #if canImport(UIKit)
        let controlMinHeight: CGFloat = 44
        let stepMinWidth: CGFloat = 44
        #else
        let controlMinHeight: CGFloat = 32
        let stepMinWidth: CGFloat = 36
        #endif
        return ChromeGlassGroup {
            HStack(spacing: SemanticColors.spacingSm) {
                Button {
                    zoomScale = max(Self.minZoom, zoomScale - Self.zoomStep)
                } label: {
                    Text("-")
                        .font(.headline.monospaced())
                        .frame(minWidth: stepMinWidth, minHeight: controlMinHeight)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(zoomScale <= Self.minZoom)
                .accessibilityLabel(t("filePreviewZoomOut", "Zoom Out", "缩小"))

                Divider()
                    .frame(height: 18)

                Button {
                    zoomScale = 1.0
                } label: {
                    Text("\(percentage)%")
                        .font(.subheadline.monospacedDigit())
                        .frame(minWidth: 52, minHeight: controlMinHeight)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t("filePreviewZoomReset", "Reset Zoom to 100%", "重置为 100%"))

                Divider()
                    .frame(height: 18)

                Button {
                    zoomScale = min(Self.maxZoom, zoomScale + Self.zoomStep)
                } label: {
                    Text("+")
                        .font(.headline.monospaced())
                        .frame(minWidth: stepMinWidth, minHeight: controlMinHeight)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(zoomScale >= Self.maxZoom)
                .accessibilityLabel(t("filePreviewZoomIn", "Zoom In", "放大"))
            }
            .padding(.horizontal, SemanticColors.spacingMd)
            .padding(.vertical, SemanticColors.spacingXs)
            .chromeGlass(in: Capsule())
        }
    }

    private func fittedImageSize(
        for image: NativePreviewPlatformImage,
        in containerSize: CGSize
    ) -> CGSize {
        let natural = image.size
        let width = max(natural.width, 1)
        let height = max(natural.height, 1)
        let availableWidth = max(containerSize.width - SemanticColors.spacing2xl, 1)
        let availableHeight = max(containerSize.height - SemanticColors.spacing2xl, 1)
        let ratio = min(availableWidth / width, availableHeight / height, 1.0)
        return CGSize(width: width * ratio, height: height * ratio)
    }

    private func loadPlatformImage(contentsOfFile path: String) -> NativePreviewPlatformImage? {
        #if canImport(UIKit)
        UIImage(contentsOfFile: path)
        #elseif canImport(AppKit)
        NSImage(contentsOfFile: path)
        #else
        nil
        #endif
    }

    private func platformSwiftUIImage(_ image: NativePreviewPlatformImage) -> Image {
        #if canImport(UIKit)
        Image(uiImage: image)
        #elseif canImport(AppKit)
        Image(nsImage: image)
        #endif
    }
}

// MARK: - PDF 预览

private struct NativePDFPreviewPane: View {
    let localPath: String?
    let fileName: String
    let size: Int
    let revision: Int
    let t: (String, String, String) -> String

    @State private var document: PDFDocument?
    @State private var loadFailed = false

    private var taskKey: String {
        "\(localPath ?? "")#\(revision)"
    }

    var body: some View {
        Group {
            if let document {
                VStack(spacing: 0) {
                    HStack(spacing: SemanticColors.spacingSm) {
                        Image(systemName: "doc.richtext")
                            .foregroundStyle(.secondary)
                        Text(pageCountLabel(document.pageCount))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                        Spacer()
                        if size > 0 {
                            Text(dpFormatBytes(Int64(size)))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }
                    .padding(.horizontal, SemanticColors.spacingLg)
                    .padding(.vertical, SemanticColors.spacingSm)
                    .background(SemanticColors.surface)

                    Divider()

                    NativePDFCanvasRepresentable(document: document)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else if loadFailed {
                EmptyStateView(
                    icon: "doc.richtext",
                    message: t(
                        "filePreviewPdfLoadFailed",
                        "Unable to open PDF document",
                        "无法打开 PDF 文档"
                    ),
                    description: fileName.isEmpty ? nil : fileName
                )
            } else {
                LoadingView()
            }
        }
        .task(id: taskKey) {
            loadFailed = false
            document = nil
            guard let localPath, !localPath.isEmpty,
                  let loaded = PDFDocument(url: URL(fileURLWithPath: localPath)) else {
                loadFailed = true
                return
            }
            document = loaded
        }
    }

    private func pageCountLabel(_ count: Int) -> String {
        let unit = t("filePreviewPdfPagesUnit", "pages", "页")
        return "\(count) \(unit)"
    }
}

#if canImport(UIKit)
private struct NativePDFCanvasRepresentable: UIViewRepresentable {
    let document: PDFDocument

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.document = document
        return view
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        if uiView.document !== document {
            uiView.document = document
        }
        if !uiView.autoScales {
            uiView.autoScales = true
        }
    }
}
#elseif canImport(AppKit)
private struct NativePDFCanvasRepresentable: NSViewRepresentable {
    let document: PDFDocument

    func makeNSView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.document = document
        return view
    }

    func updateNSView(_ nsView: PDFView, context: Context) {
        if nsView.document !== document {
            nsView.document = document
        }
        if !nsView.autoScales {
            nsView.autoScales = true
        }
    }
}
#endif

// MARK: - 音频预览

@MainActor
private final class NativeAudioPlayerController: ObservableObject {
    @Published var isPlaying = false
    @Published var currentTime: Double = 0
    @Published var duration: Double = 0
    @Published var isScrubbing = false
    @Published var loadFailed = false

    private var player: AVPlayer?
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var durationTask: Task<Void, Never>?

    func load(localPath: String?) {
        stopAndCleanup()
        loadFailed = false
        currentTime = 0
        duration = 0

        guard let localPath,
              !localPath.isEmpty,
              FileManager.default.fileExists(atPath: localPath) else {
            loadFailed = true
            return
        }

        let url = URL(fileURLWithPath: localPath)
        let asset = AVURLAsset(url: url)
        let item = AVPlayerItem(asset: asset)
        let newPlayer = AVPlayer(playerItem: item)
        player = newPlayer

        durationTask = Task { [weak self] in
            if let cmDuration = try? await asset.load(.duration) {
                let seconds = CMTimeGetSeconds(cmDuration)
                if seconds.isFinite, seconds > 0 {
                    self?.duration = seconds
                }
            }
        }

        let interval = CMTime(seconds: 0.25, preferredTimescale: 600)
        timeObserver = newPlayer.addPeriodicTimeObserver(
            forInterval: interval,
            queue: .main
        ) { [weak self] time in
            let seconds = CMTimeGetSeconds(time)
            Task { @MainActor [weak self] in
                guard let self, !self.isScrubbing else { return }
                if seconds.isFinite, seconds >= 0 {
                    self.currentTime = seconds
                }
                if self.duration <= 0,
                   let itemDuration = self.player?.currentItem?.duration {
                    let total = CMTimeGetSeconds(itemDuration)
                    if total.isFinite, total > 0 {
                        self.duration = total
                    }
                }
            }
        }

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isPlaying = false
                self.currentTime = self.duration
                self.player?.seek(to: .zero)
            }
        }
    }

    func togglePlayback() {
        guard let player else { return }
        if isPlaying {
            player.pause()
            isPlaying = false
        } else {
            if duration > 0, currentTime >= duration - 0.1 {
                currentTime = 0
                player.seek(to: .zero)
            }
            player.play()
            isPlaying = true
        }
    }

    func seek(to seconds: Double) {
        let upper = max(duration, 0)
        let clamped = min(max(seconds, 0), upper)
        currentTime = clamped
        let target = CMTime(seconds: clamped, preferredTimescale: 600)
        player?.seek(to: target, toleranceBefore: .zero, toleranceAfter: .zero)
    }

    /// 退出页面或切换资源时停止播放并移除定时与播完监听，防止播放器常驻泄漏。
    func stopAndCleanup() {
        durationTask?.cancel()
        durationTask = nil
        if let observer = timeObserver {
            player?.removeTimeObserver(observer)
            timeObserver = nil
        }
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }
        player?.pause()
        player?.replaceCurrentItem(with: nil)
        player = nil
        isPlaying = false
    }
}

private struct NativeAudioPreviewPane: View {
    let localPath: String?
    let fileName: String
    let size: Int
    let revision: Int
    let t: (String, String, String) -> String

    @StateObject private var controller = NativeAudioPlayerController()

    private var taskKey: String {
        "\(localPath ?? "")#\(revision)"
    }

    var body: some View {
        Group {
            if controller.loadFailed {
                EmptyStateView(
                    icon: "waveform.badge.exclamationmark",
                    message: t(
                        "filePreviewAudioLoadFailed",
                        "Unable to load audio file",
                        "无法加载音频文件"
                    ),
                    description: fileName.isEmpty ? nil : fileName
                )
            } else {
                VStack {
                    Spacer()
                    VStack(spacing: SemanticColors.spacingLg) {
                        Image(systemName: "waveform")
                            .font(.system(size: 40))
                            .foregroundStyle(Color.accentColor)
                            .symbolRenderingMode(.hierarchical)

                        VStack(spacing: SemanticColors.spacingXs) {
                            Text(fileName)
                                .font(.headline)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)

                            if size > 0 {
                                Text(dpFormatBytes(Int64(size)))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                            }
                        }

                        VStack(spacing: SemanticColors.spacingXs) {
                            Slider(
                                value: $controller.currentTime,
                                in: 0...max(controller.duration, 1),
                                onEditingChanged: { editing in
                                    controller.isScrubbing = editing
                                    if !editing {
                                        controller.seek(to: controller.currentTime)
                                    }
                                }
                            )
                            .disabled(controller.duration <= 0)
                            .accessibilityLabel(t("filePreviewAudioProgress", "Playback Position", "播放进度"))

                            HStack {
                                Text(formatMediaTimestamp(controller.currentTime))
                                Spacer()
                                Text(formatMediaTimestamp(controller.duration))
                            }
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                        }

                        Button {
                            controller.togglePlayback()
                        } label: {
                            Label(
                                controller.isPlaying
                                    ? t("filePreviewAudioPause", "Pause", "暂停")
                                    : t("filePreviewAudioPlay", "Play", "播放"),
                                systemImage: controller.isPlaying ? "pause.fill" : "play.fill"
                            )
                            .frame(minWidth: 120)
                        }
                        .prominentActionButton()
                        .accessibilityLabel(
                            controller.isPlaying
                                ? t("filePreviewAudioPause", "Pause", "暂停")
                                : t("filePreviewAudioPlay", "Play", "播放")
                        )
                    }
                    .padding(SemanticColors.spacingXl)
                    .frame(maxWidth: 460)
                    .background(
                        SemanticColors.surface,
                        in: RoundedRectangle(
                            cornerRadius: SemanticColors.radiusLg,
                            style: .continuous
                        )
                    )
                    .overlay(
                        RoundedRectangle(
                            cornerRadius: SemanticColors.radiusLg,
                            style: .continuous
                        )
                        .stroke(SemanticColors.border, lineWidth: 1)
                    )
                    .padding(SemanticColors.spacingLg)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(SemanticColors.background)
            }
        }
        .task(id: taskKey) {
            controller.load(localPath: localPath)
        }
        .onDisappear {
            controller.stopAndCleanup()
        }
    }

    private func formatMediaTimestamp(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "00:00" }
        let totalSeconds = Int(seconds.rounded(.down))
        let minutes = totalSeconds / 60
        let remainingSeconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, remainingSeconds)
    }
}

// MARK: - 视频预览

private struct NativeVideoPreviewPane: View {
    let localPath: String?
    let revision: Int
    let t: (String, String, String) -> String

    @State private var player: AVPlayer?
    @State private var loadFailed = false

    private var taskKey: String {
        "\(localPath ?? "")#\(revision)"
    }

    var body: some View {
        Group {
            if let player {
                VideoPlayer(player: player)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if loadFailed {
                EmptyStateView(
                    icon: "film",
                    message: t(
                        "filePreviewVideoLoadFailed",
                        "Unable to load video file",
                        "无法加载视频文件"
                    )
                )
            } else {
                LoadingView()
            }
        }
        .task(id: taskKey) {
            releasePlayer()
            loadFailed = false
            guard let localPath,
                  !localPath.isEmpty,
                  FileManager.default.fileExists(atPath: localPath) else {
                loadFailed = true
                return
            }
            player = AVPlayer(url: URL(fileURLWithPath: localPath))
        }
        .onDisappear {
            releasePlayer()
        }
    }

    private func releasePlayer() {
        player?.pause()
        player?.replaceCurrentItem(with: nil)
        player = nil
    }
}
