import Foundation
import FlutterMacOS

class TranslationsManager: ObservableObject {
    static let shared = TranslationsManager()
    @Published private var translations: [String: String] = [:]
    
    private init() {}
    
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
        return translations[key] ?? fallback ?? key
    }
}
