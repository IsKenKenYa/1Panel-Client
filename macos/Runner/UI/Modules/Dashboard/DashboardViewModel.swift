import Foundation

struct DashboardMetrics {
    var osInfo: String = ""
    var uptime: String = ""
    var cpuUsage: Double = 0
    var cpuUsageText: String = "--"
    var memoryUsage: Double = 0
    var diskUsage: Double = 0
    var memoryUsageText: String = "--"
    var diskUsageText: String = "--"
    var hostname: String = ""
    var kernelVersion: String = ""
    var cpuCores: Int = 0
    var panelVersion: String = ""
}

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published var metrics = DashboardMetrics()
    @Published var isLoading = false
    @Published var errorMessage: String?

    func fetchDashboardData() {
        Task { [weak self] in
            guard let self else { return }
            self.isLoading = true
            self.errorMessage = nil
            defer { self.isLoading = false }
            do {
                let result = try await ChannelManager.shared.invokeDataMethodAsync("getDashboard")
                guard let dict = result as? [String: Any] else {
                    self.errorMessage = "Failed to parse dashboard data"
                    return
                }
                if let cpu = dict["cpu"] as? Double {
                    self.metrics.cpuUsage = cpu
                    self.metrics.cpuUsageText = String(format: "%.1f%%", cpu)
                } else {
                    self.metrics.cpuUsage = 0
                    self.metrics.cpuUsageText = "--"
                }
                self.metrics.memoryUsage = dict["memory"] as? Double ?? 0
                self.metrics.diskUsage   = dict["disk"] as? Double ?? 0
                self.metrics.memoryUsageText = dict["memoryUsage"] as? String ?? "--"
                self.metrics.diskUsageText   = dict["diskUsage"] as? String ?? "--"
                self.metrics.uptime          = dict["uptime"] as? String ?? "--"
                self.metrics.osInfo          = dict["os"] as? String ?? ""
                self.metrics.hostname        = dict["hostname"] as? String ?? ""
                self.metrics.kernelVersion   = dict["kernelVersion"] as? String ?? ""
                self.metrics.cpuCores        = dict["cpuCores"] as? Int ?? 0
                self.metrics.panelVersion    = dict["panelVersion"] as? String ?? ""
            } catch {
                self.errorMessage = error.localizedDescription
            }
        }
    }
}
