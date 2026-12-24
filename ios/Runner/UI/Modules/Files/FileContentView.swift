import AppleSharedUI
import SwiftUI

/// 文件内容页：委托共享 `AppleSharedUI.NativeFileMediaPreviewView` 展示多格式文件预览与文本编辑。
struct FileContentView: View {
    @EnvironmentObject var translations: TranslationsManager
    let path: String

    private var fileName: String {
        (path as NSString).lastPathComponent
    }

    var body: some View {
        AppleSharedUI.NativeFileMediaPreviewView(
            channel: IOSDataChannel(channelManager: .shared),
            filePath: path,
            fileName: fileName
        )
        .environment(\.translationsProvider, translations)
    }
}
