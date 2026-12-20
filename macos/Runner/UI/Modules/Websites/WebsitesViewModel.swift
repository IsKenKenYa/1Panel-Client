import Foundation

struct WebsiteModel: Identifiable {
    let originalId: String
    let primaryDomain: String
    let status: String
    let remark: String
    var favorite: Bool = false

    var id: String { originalId }
}

@MainActor
final class WebsitesViewModel: ObservableObject {
    @Published var websites: [WebsiteModel] = []
    @Published var runtimes: [(id: Int, name: String)] = []
    @Published var isLoading = false
    @Published var isProcessing = false
    @Published var errorMessage: String?

    func fetchWebsites() {
        Task { [weak self] in
            guard let self else { return }
            self.isLoading = true
            self.errorMessage = nil
            defer { self.isLoading = false }
            do {
                let result = try await ChannelManager.shared.invokeDataMethodAsync("getWebsites")
                guard let dictArray = result as? [[String: Any]] else { return }
                self.websites = dictArray.compactMap { dict in
                    guard let primaryDomain = dict["primaryDomain"] as? String,
                          let status = dict["status"] as? String,
                          let remark = dict["remark"] as? String else { return nil }
                    let rawId = dict["id"]
                    let idStr: String
                    if let intId = rawId as? Int { idStr = String(intId) }
                    else { idStr = rawId as? String ?? "" }
                    return WebsiteModel(
                        originalId: idStr,
                        primaryDomain: primaryDomain,
                        status: status,
                        remark: remark,
                        favorite: dict["favorite"] as? Bool ?? false
                    )
                }
            } catch {
                self.errorMessage = error.localizedDescription
            }
        }
    }

    func fetchRuntimes() async {
        do {
            let raw = try await ChannelManager.shared.invokeDataMethodAsync("getWebsiteCreateOptions")
            if let dict = raw as? [String: Any],
               let items = dict["runtimes"] as? [[String: Any]] {
                runtimes = items.compactMap { item in
                    guard let id = item["id"] as? Int else { return nil }
                    return (id: id, name: item["name"] as? String ?? "#\(id)")
                }
            }
        } catch {
            // 仅在切换 PHP 表单中使用
        }
    }

    func toggleWebsiteStatus(id: String, currentStatus: String) async {
        isProcessing = true
        errorMessage = nil
        defer { isProcessing = false }
        let outcome = await ChannelManager.shared.invokeMutation(
            "toggleWebsiteStatus",
            arguments: ["id": id, "currentStatus": currentStatus]
        )
        switch outcome {
        case .succeeded:
            fetchWebsites()
        case .failed(let message):
            errorMessage = message ?? "Toggle failed"
        }
    }

    func deleteWebsite(id: String) async {
        isProcessing = true
        errorMessage = nil
        defer { isProcessing = false }
        let outcome = await ChannelManager.shared.invokeMutation(
            "deleteWebsite",
            arguments: ["id": id]
        )
        switch outcome {
        case .succeeded:
            fetchWebsites()
        case .failed(let message):
            errorMessage = message ?? "Delete failed"
        }
    }
}
