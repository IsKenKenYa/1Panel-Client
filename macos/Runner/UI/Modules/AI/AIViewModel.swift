import Foundation

struct AIModel: Identifiable {
    let originalId: String
    let name: String
    let size: String
    let modified: String
    let description: String

    var id: String { originalId }
}

struct MacAIAccountRow: Identifiable {
    let id: Int
    let name: String
    let providerName: String
    let apiType: String
    let baseUrl: String
    let verified: Bool
}

@MainActor
final class AIViewModel: ObservableObject {
    @Published var models: [AIModel] = []
    @Published var accounts: [MacAIAccountRow] = []
    @Published var isLoading = false
    @Published var isProcessing = false
    @Published var errorMessage: String?

    func fetchModels() {
        Task { [weak self] in
            guard let self else { return }
            self.isLoading = true
            self.errorMessage = nil
            defer { self.isLoading = false }
            do {
                let result = try await ChannelManager.shared.invokeDataMethodAsync("getAIModels")
                guard let dictArray = result as? [[String: Any]] else {
                    self.errorMessage = "Failed to parse AI models"
                    return
                }
                self.models = dictArray.compactMap { dict in
                    let rawId = dict["id"]
                    let idStr: String
                    if let intId = rawId as? Int { idStr = String(intId) }
                    else { idStr = rawId as? String ?? "" }
                    return AIModel(
                        originalId: idStr,
                        name: dict["name"] as? String ?? "",
                        size: dict["size"] as? String ?? "",
                        modified: dict["modified"] as? String ?? "",
                        description: dict["description"] as? String ?? ""
                    )
                }
            } catch {
                self.errorMessage = error.localizedDescription
            }
        }
    }

    func fetchAccounts() {
        Task { [weak self] in
            guard let self else { return }
            self.isLoading = true
            self.errorMessage = nil
            defer { self.isLoading = false }
            do {
                let raw = try await ChannelManager.shared.invokeDataMethodAsync(
                    "getAgentAccounts",
                    arguments: ["page": 1, "pageSize": 50]
                )
                guard let dict = raw as? [String: Any],
                      let items = dict["items"] as? [[String: Any]] else { return }
                self.accounts = items.compactMap { item in
                    guard let id = item["id"] as? Int else { return nil }
                    return MacAIAccountRow(
                        id: id,
                        name: item["name"] as? String ?? "",
                        providerName: item["providerName"] as? String ?? "",
                        apiType: item["apiType"] as? String ?? "",
                        baseUrl: item["baseUrl"] as? String ?? "",
                        verified: item["verified"] as? Bool ?? false
                    )
                }
            } catch {
                self.errorMessage = error.localizedDescription
            }
        }
    }

    func deleteModel(id: String) async {
        isProcessing = true
        errorMessage = nil
        defer { isProcessing = false }
        let outcome = await ChannelManager.shared.invokeMutation("deleteAIModel", arguments: ["id": id])
        switch outcome {
        case .succeeded:
            fetchModels()
        case .failed(let message):
            errorMessage = message ?? "Delete failed"
        }
    }
}
