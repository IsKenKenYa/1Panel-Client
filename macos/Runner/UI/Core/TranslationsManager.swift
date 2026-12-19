import AppleSharedUI
import Foundation
import FlutterMacOS

class TranslationsManager: ObservableObject {
    static let shared = TranslationsManager()
    @Published private var translations: [String: String] = [:]
    
    private init() {}

    var isChinese: Bool {
        if let settings = translations["navSettings"] {
            return settings.unicodeScalars.contains { $0.value >= 0x4E00 && $0.value <= 0x9FFF }
        }
        let stored = UserDefaults.standard.string(forKey: "flutter.app_locale") ?? "system"
        if stored == "zh" { return true }
        if stored == "en" { return false }
        return Locale.preferredLanguages.first?.hasPrefix("zh") == true
    }
    
    func load(completion: @escaping @MainActor () -> Void) {
        Task { @MainActor [weak self] in
            defer { completion() }
            guard let self,
                  let result = try? await ChannelManager.shared.invokeDataMethodAsync("getTranslations") else {
                return
            }
            if let dict = result as? [String: String] {
                self.translations = dict
            } else if let dict = result as? [String: Any] {
                var newDict: [String: String] = [:]
                for (key, value) in dict {
                    if let strValue = value as? String {
                        newDict[key] = strValue
                    }
                }
                self.translations = newDict
            }
        }
    }
    
    func get(_ key: String, fallback: String? = nil) -> String {
        if let value = translations[key] { return value }
        if let localized = AppleBilingualStrings.value(for: key, isChinese: isChinese) {
            return localized
        }
        return fallback ?? key
    }
}
