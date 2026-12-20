import Foundation

struct CronJobModel: Identifiable {
    let originalId: String
    let name: String
    let schedule: String
    let status: String
    let type: String
    let lastRecordStatus: String
    let nextHandle: String

    var id: String { originalId }
}

@MainActor
final class CronJobsViewModel: ObservableObject {
    @Published var cronJobs: [CronJobModel] = []
    @Published var isLoading = false
    @Published var isProcessing = false
    @Published var errorMessage: String?

    func fetchCronJobs() {
        Task { [weak self] in
            guard let self else { return }
            self.isLoading = true
            self.errorMessage = nil
            defer { self.isLoading = false }
            do {
                let result = try await ChannelManager.shared.invokeDataMethodAsync("getCronJobs")
                guard let dictArray = result as? [[String: Any]] else {
                    self.errorMessage = "Failed to parse cron jobs"
                    return
                }
                self.cronJobs = dictArray.compactMap { dict in
                    let rawId = dict["id"]
                    let idStr: String
                    if let intId = rawId as? Int { idStr = String(intId) }
                    else { idStr = rawId as? String ?? "" }
                    return CronJobModel(
                        originalId: idStr,
                        name: dict["name"] as? String ?? "",
                        schedule: dict["spec"] as? String ?? "",
                        status: dict["status"] as? String ?? "",
                        type: dict["type"] as? String ?? "",
                        lastRecordStatus: dict["lastRecordStatus"] as? String ?? "",
                        nextHandle: dict["nextHandle"] as? String ?? ""
                    )
                }
            } catch {
                self.errorMessage = error.localizedDescription
            }
        }
    }

    func toggleCronJobStatus(id: String, currentStatus: String) async {
        isProcessing = true
        errorMessage = nil
        defer { isProcessing = false }
        let outcome = await ChannelManager.shared.invokeMutation(
            "toggleCronJobStatus",
            arguments: ["id": id, "currentStatus": currentStatus]
        )
        switch outcome {
        case .succeeded:
            fetchCronJobs()
        case .failed(let message):
            errorMessage = message ?? "Toggle failed"
        }
    }

    func deleteCronJob(id: String) async {
        isProcessing = true
        errorMessage = nil
        defer { isProcessing = false }
        let outcome = await ChannelManager.shared.invokeMutation(
            "deleteCronJob",
            arguments: ["id": id]
        )
        switch outcome {
        case .succeeded:
            fetchCronJobs()
        case .failed(let message):
            errorMessage = message ?? "Delete failed"
        }
    }
}
