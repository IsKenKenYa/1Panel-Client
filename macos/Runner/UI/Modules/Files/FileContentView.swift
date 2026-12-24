import AppleSharedUI
import SwiftUI

/// 文件内容页：委托共享 `AppleSharedUI.NativeFileMediaPreviewView` 提供多格式媒体预览与文本编辑。
struct FileContentView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @Environment(\.dismiss) private var dismiss
    let path: String

    private var fileName: String {
        (path as NSString).lastPathComponent
    }

    var body: some View {
        AppleSharedUI.NativeFileMediaPreviewView(
            channel: MacOSDataChannel(channelManager: .shared),
            filePath: path,
            fileName: fileName
        )
        .environment(\.translationsProvider, translations)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(translations.get("commonClose", fallback: "Close")) {
                    dismiss()
                }
            }
        }
    }
}
