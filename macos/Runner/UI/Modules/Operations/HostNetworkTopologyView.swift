import AppleSharedUI
import SwiftUI

/// macOS 主机网络拓扑页面：可视化 Canvas 连线、网卡地址增删、路由增删、可达性检测与主机用户清单。
struct HostNetworkTopologyView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = HostNetworkStore(channel: MacOSDataChannel(channelManager: .shared))
    @StateObject private var capabilities = V261CapabilitiesStore(channel: MacOSDataChannel(channelManager: .shared))

    @State private var selectedInterfaceName: String?
    @State private var activeSheet: HostNetworkSheet?

    @State private var targetInterfaceName = ""
    @State private var newAddress = ""
    @State private var addressConfirmation = ""

    @State private var routeDestination = ""
    @State private var routeGateway = ""
    @State private var routeInterface = ""
    @State private var routeFamily = "inet"
    @State private var routeMetric = "0"
    @State private var routeConfirmation = ""

    @State private var pendingDeleteAddress: (iface: String, address: HostNetworkAddress)?
    @State private var deleteAddressConfirmText = ""
    @State private var pendingDeleteRoute: HostNetworkRoute?
    @State private var deleteRouteConfirmText = ""
    @State private var notice: String?

    var body: some View {
        Group {
            if store.isLoading && store.overview.interfaces.isEmpty && store.overview.routes.isEmpty {
                LoadingView()
            } else if let error = store.errorMessage, store.overview.interfaces.isEmpty {
                ErrorView(message: error) { Task { await reload() } }
            } else {
                List {
                    persistenceSection
                    Section(translations.get("hostNetworkTopologySection", fallback: "Topology")) {
                        HostNetworkTopologyCanvas(
                            overview: store.overview,
                            routeCheckResults: store.routeCheckResults,
                            selectedInterfaceName: selectedInterfaceName,
                            onSelectInterface: { name in
                                selectedInterfaceName = selectedInterfaceName == name ? nil : name
                            }
                        )
                    }
                    interfacesSection
                    routesSection
                    hostUsersSection
                }
                .listStyle(.inset)
            }
        }
        .navigationTitle(translations.get("hostNetworkTitle", fallback: "Network Topology"))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    Task { await batchCheckRoutes() }
                } label: {
                    if store.isChecking {
                        ProgressView().controlSize(.small)
                    } else {
                        Label(translations.get("hostNetworkBatchCheck", fallback: "Check Routes"), systemImage: "waveform.path.ecg")
                    }
                }
                .disabled(store.isChecking || store.overview.routes.isEmpty)
            }
            ToolbarItem(placement: .automatic) {
                Button {
                    Task { await reload() }
                } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .addAddress:
                addAddressSheet
            case .addRoute:
                addRouteSheet
            }
        }
        .alert(
            translations.get("hostNetworkDeleteAddressTitle", fallback: "Delete IP Address"),
            isPresented: Binding(get: { pendingDeleteAddress != nil }, set: { if !$0 { pendingDeleteAddress = nil } })
        ) {
            TextField(pendingDeleteAddress?.iface ?? "", text: $deleteAddressConfirmText)
            Button(translations.get("commonDelete", fallback: "Delete"), role: .destructive) {
                Task { await confirmDeleteAddress() }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { pendingDeleteAddress = nil }
        } message: {
            if let item = pendingDeleteAddress {
                Text("Type \"\(item.iface)\" to remove \(item.address.address).")
            }
        }
        .alert(
            translations.get("hostNetworkDeleteRouteTitle", fallback: "Delete Route"),
            isPresented: Binding(get: { pendingDeleteRoute != nil }, set: { if !$0 { pendingDeleteRoute = nil } })
        ) {
            TextField(pendingDeleteRoute?.interface ?? pendingDeleteRoute?.destination ?? "", text: $deleteRouteConfirmText)
            Button(translations.get("commonDelete", fallback: "Delete"), role: .destructive) {
                Task { await confirmDeleteRoute() }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { pendingDeleteRoute = nil }
        } message: {
            if let route = pendingDeleteRoute {
                let expected = route.interface ?? route.destination
                Text("Type \"\(expected)\" to remove route \(route.destination).")
            }
        }
        .alert(
            translations.get("commonError", fallback: "Error"),
            isPresented: Binding(
                get: { store.errorMessage != nil && !store.overview.interfaces.isEmpty },
                set: { if !$0 { store.errorMessage = nil } }
            )
        ) {
            Button(translations.get("commonOk", fallback: "OK"), role: .cancel) { store.errorMessage = nil }
        } message: {
            Text(store.errorMessage ?? "")
        }
        .operationNotice(notice)
        .task { await reload() }
    }

    private var persistenceSection: some View {
        Section {
            HStack(spacing: DesignTokens.spacingSm) {
                Image(systemName: store.overview.persistence.supported ? "checkmark.shield" : "exclamationmark.triangle")
                    .foregroundStyle(store.overview.persistence.supported ? DesignTokens.semanticSuccess : DesignTokens.semanticWarning)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.overview.persistence.supported ? "Persistence Supported" : "Runtime Only")
                        .font(.subheadline.weight(.medium))
                    if !store.overview.persistence.reason.isEmpty {
                        Text(store.overview.persistence.reason).font(.caption).foregroundStyle(.secondary)
                    } else if !store.overview.persistence.os.isEmpty {
                        Text(store.overview.persistence.os).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var interfacesSection: some View {
        let filtered = store.overview.interfaces.filter {
            selectedInterfaceName == nil || $0.name == selectedInterfaceName
        }
        return Section {
            ForEach(filtered) { iface in
                VStack(alignment: .leading, spacing: DesignTokens.spacingSm) {
                    HStack {
                        Text(iface.name).font(.subheadline.weight(.semibold))
                        StatusBadge(
                            text: iface.state.isEmpty ? iface.linkState : iface.state,
                            color: iface.isUp ? DesignTokens.semanticSuccess : SemanticColors.neutral
                        )
                        if !iface.mac.isEmpty {
                            Text(iface.mac).font(.system(size: DesignTokens.fontCaption, design: .monospaced)).foregroundStyle(.secondary)
                        }
                        if iface.mtu > 0 {
                            Text("MTU \(iface.mtu)").font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            targetInterfaceName = iface.name
                            newAddress = ""
                            addressConfirmation = ""
                            activeSheet = .addAddress
                        } label: {
                            Label(translations.get("hostNetworkAddAddress", fallback: "Add IP"), systemImage: "plus.circle")
                        }
                        .buttonStyle(.borderless)
                        .disabled(!store.overview.persistence.supported && iface.addresses.allSatisfy { !$0.editable })
                    }
                    ForEach(iface.addresses) { addr in
                        HStack {
                            Text(addr.address).font(.system(size: DesignTokens.fontMono, design: .monospaced))
                            Text([addr.family, addr.scope, addr.managed ? "managed" : ""].filter { !$0.isEmpty }.joined(separator: " · "))
                                .font(.caption2).foregroundStyle(.secondary)
                            Spacer()
                            if addr.editable {
                                Button(role: .destructive) {
                                    deleteAddressConfirmText = ""
                                    pendingDeleteAddress = (iface: iface.name, address: addr)
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                    }
                }
                .padding(.vertical, DesignTokens.spacingXs)
            }
        } header: {
            HStack {
                Text(translations.get("hostNetworkInterfacesSection", fallback: "Interfaces"))
                if selectedInterfaceName != nil {
                    Spacer()
                    Button(translations.get("commonShowAll", fallback: "Show All")) {
                        selectedInterfaceName = nil
                    }
                    .buttonStyle(.link)
                }
            }
        }
    }

    private var routesSection: some View {
        let filtered = store.overview.routes.filter {
            selectedInterfaceName == nil || $0.interface == selectedInterfaceName
        }
        return Section(translations.get("hostNetworkRoutesSection", fallback: "Routes")) {
            ForEach(filtered) { route in
                let check = store.routeCheckResults[route.id]
                HStack(spacing: DesignTokens.spacingMd) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: DesignTokens.spacingSm) {
                            Text(route.destination).font(.system(size: DesignTokens.fontMono, design: .monospaced)).fontWeight(.medium)
                            if let check {
                                StatusBadge(
                                    text: check.skipped ? "Skipped" : (check.reachable ? "Reachable" : "Failed"),
                                    color: check.skipped ? SemanticColors.neutral : (check.reachable ? DesignTokens.semanticSuccess : DesignTokens.semanticDanger)
                                )
                            } else if route.readOnly {
                                StatusBadge(text: "RO", color: SemanticColors.neutral)
                            }
                        }
                        Text([
                            route.gateway.map { "via \($0)" },
                            route.interface.map { "dev \($0)" },
                            "metric \(route.metric)",
                            route.table.isEmpty ? nil : "table \(route.table)",
                        ].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption).foregroundStyle(.secondary)
                        if let check, !check.message.isEmpty {
                            Text(check.message).font(.caption2)
                                .foregroundStyle(check.reachable ? DesignTokens.semanticSuccess : DesignTokens.semanticDanger)
                        }
                    }
                    Spacer()
                    Button {
                        Task {
                            _ = await store.checkRoute(route, failureFallback: translations.get("commonOperationFailed", fallback: "Check failed"))
                        }
                    } label: {
                        Label(translations.get("hostNetworkCheckRoute", fallback: "Check"), systemImage: "network.badge.shield.half.filled")
                    }
                    .buttonStyle(.borderless)
                    if route.editable && !route.readOnly {
                        Button(role: .destructive) {
                            deleteRouteConfirmText = ""
                            pendingDeleteRoute = route
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                    }
                }
                .padding(.vertical, DesignTokens.spacingXs / 2)
            }
            Button {
                routeDestination = ""
                routeGateway = ""
                routeInterface = selectedInterfaceName ?? store.overview.interfaces.first?.name ?? ""
                routeFamily = "inet"
                routeMetric = "0"
                routeConfirmation = ""
                activeSheet = .addRoute
            } label: {
                Label(translations.get("hostNetworkAddRoute", fallback: "Add Route"), systemImage: "plus")
            }
        }
    }

    private var hostUsersSection: some View {
        Section(translations.get("hostUsersSectionTitle", fallback: "Host Users")) {
            if capabilities.hostUsers.isEmpty {
                Text(translations.get("hostUsersEmpty", fallback: "No users loaded"))
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: DesignTokens.spacingSm) {
                        ForEach(capabilities.hostUsers, id: \.self) { user in
                            StatusBadge(text: user, color: DesignTokens.moduleTerminal)
                        }
                    }
                }
            }
        }
    }

    private var addAddressSheet: some View {
        VStack(alignment: .leading, spacing: DesignTokens.spacingMd) {
            Text(translations.get("hostNetworkAddAddress", fallback: "Add IP Address")).font(.headline)
            Form {
                LabeledContent("Interface", value: targetInterfaceName)
                TextField("Address (CIDR)", text: $newAddress)
                TextField("Type \(targetInterfaceName) to confirm", text: $addressConfirmation)
            }
            .formStyle(.grouped)
            HStack {
                Spacer()
                Button(translations.get("commonCancel", fallback: "Cancel")) { activeSheet = nil }
                Button(translations.get("commonSave", fallback: "Save")) {
                    Task { await submitAddAddress() }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(
                    store.isMutating
                        || newAddress.trimmingCharacters(in: .whitespaces).isEmpty
                        || addressConfirmation.trimmingCharacters(in: .whitespaces) != targetInterfaceName
                )
            }
        }
        .padding(DesignTokens.spacingLg)
        .frame(width: 420)
    }

    private var addRouteSheet: some View {
        VStack(alignment: .leading, spacing: DesignTokens.spacingMd) {
            Text(translations.get("hostNetworkAddRoute", fallback: "Add Route")).font(.headline)
            Form {
                TextField("Destination (e.g. 10.0.0.0/24)", text: $routeDestination)
                TextField("Gateway (optional)", text: $routeGateway)
                Picker("Interface", selection: $routeInterface) {
                    ForEach(store.overview.interfaces) { iface in
                        Text(iface.name).tag(iface.name)
                    }
                }
                Picker("Family", selection: $routeFamily) {
                    Text("IPv4 (inet)").tag("inet")
                    Text("IPv6 (inet6)").tag("inet6")
                }
                TextField("Metric", text: $routeMetric)
                TextField("Type \(routeInterface) to confirm", text: $routeConfirmation)
            }
            .formStyle(.grouped)
            HStack {
                Spacer()
                Button(translations.get("commonCancel", fallback: "Cancel")) { activeSheet = nil }
                Button(translations.get("commonSave", fallback: "Save")) {
                    Task { await submitAddRoute() }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(
                    store.isMutating
                        || routeDestination.trimmingCharacters(in: .whitespaces).isEmpty
                        || routeConfirmation.trimmingCharacters(in: .whitespaces) != routeInterface
                )
            }
        }
        .padding(DesignTokens.spacingLg)
        .frame(width: 440)
    }

    private func reload() async {
        await store.load()
        await capabilities.loadHostUsers()
    }

    private func batchCheckRoutes() async {
        let targets = Array(store.overview.routes.prefix(HostNetworkStore.maxBatchCheckRoutes))
        let ok = await store.batchCheckRoutes(targets, failureFallback: translations.get("commonOperationFailed", fallback: "Batch check failed"))
        if ok {
            $notice.showOperationNotice("Checked \(targets.count) routes")
        }
    }

    private func submitAddAddress() async {
        let ok = await store.addAddress(
            interface: targetInterfaceName,
            address: newAddress.trimmingCharacters(in: .whitespaces),
            confirmation: addressConfirmation.trimmingCharacters(in: .whitespaces),
            failureFallback: translations.get("commonSaveFailed", fallback: "Save failed")
        )
        if ok {
            activeSheet = nil
            $notice.showOperationNotice(translations.get("commonSaveSuccess", fallback: "Saved"))
        }
    }

    private func confirmDeleteAddress() async {
        guard let item = pendingDeleteAddress else { return }
        pendingDeleteAddress = nil
        let ok = await store.deleteAddress(
            interface: item.iface,
            address: item.address.address,
            confirmation: deleteAddressConfirmText.trimmingCharacters(in: .whitespaces),
            failureFallback: translations.get("commonDeleteFailed", fallback: "Delete failed")
        )
        if ok {
            $notice.showOperationNotice(translations.get("commonDeleted", fallback: "Deleted"))
        }
    }

    private func submitAddRoute() async {
        let route = HostNetworkRoute(
            destination: routeDestination.trimmingCharacters(in: .whitespaces),
            gateway: routeGateway.trimmingCharacters(in: .whitespaces).isEmpty ? nil : routeGateway.trimmingCharacters(in: .whitespaces),
            interface: routeInterface.isEmpty ? nil : routeInterface,
            metric: Int(routeMetric) ?? 0,
            family: routeFamily
        )
        let ok = await store.addRoute(
            route: route,
            confirmation: routeConfirmation.trimmingCharacters(in: .whitespaces),
            failureFallback: translations.get("commonSaveFailed", fallback: "Save failed")
        )
        if ok {
            activeSheet = nil
            $notice.showOperationNotice(translations.get("commonSaveSuccess", fallback: "Saved"))
        }
    }

    private func confirmDeleteRoute() async {
        guard let route = pendingDeleteRoute else { return }
        pendingDeleteRoute = nil
        let ok = await store.deleteRoute(
            route: route,
            confirmation: deleteRouteConfirmText.trimmingCharacters(in: .whitespaces),
            failureFallback: translations.get("commonDeleteFailed", fallback: "Delete failed")
        )
        if ok {
            $notice.showOperationNotice(translations.get("commonDeleted", fallback: "Deleted"))
        }
    }
}

private enum HostNetworkSheet: String, Identifiable {
    case addAddress
    case addRoute
    var id: String { rawValue }
}
