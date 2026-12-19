import Foundation

struct AIModel: Identifiable {
    let originalId: String
    let name: String
    let size: String
    let modified: String

    var id: String { originalId }
}

@MainActor
final class AIViewModel: ObservableObject {
    @Published var models: [AIModel] = []
    @Published var isLoading = false
    @Published var isProcessing = false
    @Published var errorMessage: String?

    func fetchModels() {
        isLoading = true
        errorMessage = nil
        Task { [weak self] in
            guard let self else { return }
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
                        modified: dict["modified"] as? String ?? ""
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
