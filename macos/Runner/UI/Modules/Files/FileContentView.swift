import AppleSharedUI
import SwiftUI

/// 文件内容页：文本预览、编辑与保存。二进制文件只读展示并提示不支持编辑。
struct FileContentView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @Environment(\.dismiss) private var dismiss
    let path: String

    @State private var content = ""
    @State private var originalContent = ""
    @State private var isLoading = false
    @State private var isSaving = false
    @State private var loadFailed = false
    @State private var isBinary = false
    @State private var statusText: String?

    private var fileName: String {
        (path as NSString).lastPathComponent
    }

    private var isDirty: Bool {
        content != originalContent
    }

    var body: some View {
        Group {
            if isLoading && content.isEmpty && !isBinary {
                LoadingView()
            } else if loadFailed {
                ErrorView(message: translations.get("filePreviewLoadFailed", fallback: "Failed to load file")) {
                    load()
                }
            } else if isBinary {
                EmptyStateView(
                    icon: "doc",
                    message: translations.get("filePreviewUnsupported",
                                             fallback: "This file type cannot be previewed")
                )
            } else {
                editor
            }
        }
        .navigationTitle(fileName)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(translations.get("commonClose", fallback: "Close")) {
                    dismiss()
                }
            }
            ToolbarItem(placement: .automatic) {
                Button {
                    save()
                } label: {
                    if isSaving {
                        ProgressView().controlSize(.small)
                    } else {
                        Text(translations.get("commonSave", fallback: "Save"))
                    }
                }
                .disabled(isBinary || !isDirty || isSaving)
                .help(translations.get("commonSave", fallback: "Save"))
            }
        }
        .operationNotice(statusText)
        .onAppear {
            if originalContent.isEmpty && content.isEmpty {
                load()
            }
        }
    }

    private var editor: some View {
        TextEditor(text: $content)
            .font(.system(.caption, design: .monospaced))
            .autocorrectionDisabled()
            .scrollContentBackground(.visible)
    }

    private func load() {
        isLoading = true
        loadFailed = false
        Task { @MainActor in
            defer { isLoading = false }
            do {
                let result = try await ChannelManager.shared.invokeDataMethodAsync(
                    "getFileContentHandler",
                    arguments: ["path": path]
                )
                guard let dict = result as? [String: Any],
                      let text = dict["content"] as? String else {
                    loadFailed = true
                    return
                }
                if text.contains("\u{0}") {
                    isBinary = true
                    return
                }
                content = text
                originalContent = text
            } catch {
                loadFailed = true
            }
        }
    }

    private func save() {
        isSaving = true
        let nextContent = content
        Task { @MainActor in
            defer { isSaving = false }
            let outcome = await ChannelManager.shared.invokeMutation(
                "saveFileContentHandler",
                arguments: ["path": path, "content": nextContent]
            )
            if outcome == .succeeded {
                originalContent = nextContent
                showStatus(translations.get("fileSaveSuccess", fallback: "File saved"))
            } else {
                showStatus(translations.get("fileSaveFailed", fallback: "Failed to save file"))
            }
        }
    }

    private func showStatus(_ text: String) {
        statusText = text
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(2500))
            if statusText == text {
                statusText = nil
            }
        }
    }
}