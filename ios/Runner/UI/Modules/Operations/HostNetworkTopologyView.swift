import AppleSharedUI
import SwiftUI

/// iOS 主机网络拓扑页面：可视化 Canvas 连线、网卡地址增删、路由增删、可达性检测与主机用户清单。
struct HostNetworkTopologyView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = HostNetworkStore(channel: IOSDataChannel(channelManager: .shared))
    @StateObject private var capabilities = V261CapabilitiesStore(channel: IOSDataChannel(channelManager: .shared))

    @State private var selectedInterfaceName: String?
    @State private var showAddAddressSheet = false
    @State private var targetInterfaceName = ""
    @State private var newAddress = ""
    @State private var addressConfirmation = ""

    @State private var pendingDeleteAddress: (iface: String, address: HostNetworkAddress)?
    @State private var deleteAddressConfirmText = ""

    @State private var showAddRouteSheet = false
    @State private var routeDestination = ""
    @State private var routeGateway = ""
    @State private var routeInterface = ""
    @State private var routeFamily = "inet"
    @State private var routeMetric = "0"
    @State private var routeConfirmation = ""

    @State private var pendingDeleteRoute: HostNetworkRoute?
    @State private var deleteRouteConfirmText = ""

    @State private var toastText: String?

    var body: some View {
        Group {
            if store.isLoading && store.overview.interfaces.isEmpty && store.overview.routes.isEmpty {
                LoadingView()
            } else if let error = store.errorMessage, store.overview.interfaces.isEmpty {
                ErrorView(message: error) {
                    Task { await reload() }
                }
            } else {
                List {
                    persistenceSection
                    topologySection
                    interfacesSection
                    routesSection
                    hostUsersSection
                }
                .listStyle(.insetGrouped)
                .refreshable {
                    await reload()
                }
            }
        }
        .navigationTitle(translations.get("hostNetworkTitle", fallback: "Network Topology"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                ModuleSwitcherMenu(current: .hostNetwork)
                Button {
                    Task { await batchCheckRoutes() }
                } label: {
                    if store.isChecking {
                        ProgressView().controlSize(.small)
                    } else {
                        Label(
                            translations.get("hostNetworkBatchCheck", fallback: "Check Routes"),
                            systemImage: "waveform.path.ecg"
                        )
                    }
                }
                .disabled(store.isChecking || store.overview.routes.isEmpty)
                .accessibilityLabel(translations.get("hostNetworkBatchCheck", fallback: "Batch check routes"))
                Button {
                    Task { await reload() }
                } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
            }
        }
        .sheet(isPresented: $showAddAddressSheet) {
            addAddressSheet
        }
        .sheet(isPresented: $showAddRouteSheet) {
            addRouteSheet
        }
        .alert(
            translations.get("hostNetworkDeleteAddressTitle", fallback: "Delete IP Address"),
            isPresented: Binding(
                get: { pendingDeleteAddress != nil },
                set: { if !$0 { pendingDeleteAddress = nil } }
            )
        ) {
            TextField(
                pendingDeleteAddress?.iface ?? "",
                text: $deleteAddressConfirmText
            )
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            Button(translations.get("commonDelete", fallback: "Delete"), role: .destructive) {
                Task { await confirmDeleteAddress() }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) {
                pendingDeleteAddress = nil
            }
        } message: {
            if let item = pendingDeleteAddress {
                Text(
                    translations.get(
                        "hostNetworkConfirmInterfacePrompt",
                        fallback: "Type interface name \"\(item.iface)\" to remove \(item.address.address)."
                    )
                )
            }
        }
        .alert(
            translations.get("hostNetworkDeleteRouteTitle", fallback: "Delete Route"),
            isPresented: Binding(
                get: { pendingDeleteRoute != nil },
                set: { if !$0 { pendingDeleteRoute = nil } }
            )
        ) {
            TextField(
                routeConfirmExpected(pendingDeleteRoute),
                text: $deleteRouteConfirmText
            )
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            Button(translations.get("commonDelete", fallback: "Delete"), role: .destructive) {
                Task { await confirmDeleteRoute() }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) {
                pendingDeleteRoute = nil
            }
        } message: {
            if let route = pendingDeleteRoute {
                Text(
                    translations.get(
                        "hostNetworkConfirmRoutePrompt",
                        fallback: "Type \"\(routeConfirmExpected(route))\" to remove route \(route.destination)."
                    )
                )
            }
        }
        .alert(
            translations.get("commonError", fallback: "Error"),
            isPresented: Binding(
                get: { store.errorMessage != nil && !store.overview.interfaces.isEmpty },
                set: { if !$0 { store.errorMessage = nil } }
            )
        ) {
            Button(translations.get("commonOk", fallback: "OK"), role: .cancel) {
                store.errorMessage = nil
            }
        } message: {
            Text(store.errorMessage ?? "")
        }
        .operationNotice(toastText)
        .task {
            await reload()
        }
    }

    private var persistenceSection: some View {
        Section {
            HStack(spacing: DesignTokens.spacingSm) {
                Image(systemName: store.overview.persistence.supported ? "checkmark.shield" : "exclamationmark.triangle")
                    .foregroundStyle(store.overview.persistence.supported ? DesignTokens.semanticSuccess : DesignTokens.semanticWarning)
                VStack(alignment: .leading, spacing: 2) {
                    Text(
                        store.overview.persistence.supported
                            ? translations.get("hostNetworkPersistSupported", fallback: "Persistence Supported")
                            : translations.get("hostNetworkPersistUnsupported", fallback: "Runtime Only")
                    )
                    .font(.subheadline.weight(.medium))
                    if !store.overview.persistence.reason.isEmpty {
                        Text(store.overview.persistence.reason)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else if !store.overview.persistence.os.isEmpty {
                        Text(store.overview.persistence.os)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var topologySection: some View {
        Section(translations.get("hostNetworkTopologySection", fallback: "Topology")) {
            HostNetworkTopologyCanvas(
                overview: store.overview,
                routeCheckResults: store.routeCheckResults,
                selectedInterfaceName: selectedInterfaceName,
                onSelectInterface: { name in
                    selectedInterfaceName = selectedInterfaceName == name ? nil : name
                }
            )
            .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
            .listRowBackground(Color.clear)
        }
    }

    private var interfacesSection: some View {
        let filtered = store.overview.interfaces.filter {
            selectedInterfaceName == nil || $0.name == selectedInterfaceName
        }
        return Section {
            ForEach(filtered) { iface in
                VStack(alignment: .leading, spacing: DesignTokens.spacingSm) {
                    HStack(spacing: DesignTokens.spacingSm) {
                        Text(iface.name)
                            .font(.subheadline.weight(.semibold))
                        StatusBadge(
                            text: iface.state.isEmpty ? iface.linkState : iface.state,
                            color: iface.isUp ? DesignTokens.semanticSuccess : DesignTokens.neutralColor
                        )
                        Spacer()
                        Button {
                            targetInterfaceName = iface.name
                            newAddress = ""
                            addressConfirmation = ""
                            showAddAddressSheet = true
                        } label: {
                            Image(systemName: "plus.circle")
                        }
                        .buttonStyle(.borderless)
                        .disabled(!store.overview.persistence.supported && iface.addresses.allSatisfy { !$0.editable })
                        .accessibilityLabel("Add IP address to \(iface.name)")
                    }
                    HStack(spacing: DesignTokens.spacingMd) {
                        if !iface.mac.isEmpty {
                            Text(iface.mac)
                                .font(.system(size: DesignTokens.fontCaption, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }
                        if iface.mtu > 0 {
                            Text("MTU \(iface.mtu)")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    ForEach(iface.addresses) { addr in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(addr.address)
                                    .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                                Text([addr.family, addr.scope, addr.managed ? "managed" : ""].filter { !$0.isEmpty }.joined(separator: " · "))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if addr.editable {
                                Button(role: .destructive) {
                                    deleteAddressConfirmText = ""
                                    pendingDeleteAddress = (iface: iface.name, address: addr)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.caption)
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel("Delete \(addr.address)")
                            }
                        }
                    }
                }
                .padding(.vertical, DesignTokens.spacingXs)
            }
        } header: {
            HStack {
                Text(translations.get("hostNetworkInterfacesSection", fallback: "Interfaces"))
                if let selectedInterfaceName {
                    Spacer()
                    Button(translations.get("commonShowAll", fallback: "Show All")) {
                        self.selectedInterfaceName = nil
                    }
                    .font(.caption)
                }
            }
        }
    }

    private var routesSection: some View {
        let filtered = store.overview.routes.filter {
            selectedInterfaceName == nil || $0.interface == selectedInterfaceName
        }
        return Section {
            ForEach(filtered) { route in
                let check = store.routeCheckResults[route.id]
                VStack(alignment: .leading, spacing: DesignTokens.spacingXs) {
                    HStack(spacing: DesignTokens.spacingSm) {
                        Text(route.destination)
                            .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                            .fontWeight(.medium)
                        Spacer()
                        if let check {
                            StatusBadge(
                                text: check.skipped ? "Skipped" : (check.reachable ? "Reachable" : "Failed"),
                                color: check.skipped ? DesignTokens.neutralColor : (check.reachable ? DesignTokens.semanticSuccess : DesignTokens.semanticDanger)
                            )
                        } else if route.readOnly {
                            StatusBadge(text: "RO", color: DesignTokens.neutralColor)
                        }
                    }
                    Text([
                        route.gateway.map { "via \($0)" },
                        route.interface.map { "dev \($0)" },
                        "metric \(route.metric)",
                        route.table.isEmpty ? nil : "table \(route.table)",
                    ].compactMap { $0 }.joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    if let check, !check.message.isEmpty {
                        Text(check.message)
                            .font(.caption2)
                            .foregroundStyle(check.reachable ? DesignTokens.semanticSuccess : DesignTokens.semanticDanger)
                    }
                    HStack(spacing: DesignTokens.spacingMd) {
                        Button {
                            Task {
                                _ = await store.checkRoute(
                                    route,
                                    failureFallback: translations.get("commonOperationFailed", fallback: "Check failed")
                                )
                            }
                        } label: {
                            Label(translations.get("hostNetworkCheckRoute", fallback: "Check"), systemImage: "network.badge.shield.half.filled")
                                .font(.caption)
                        }
                        .buttonStyle(.borderless)
                        if route.editable && !route.readOnly {
                            Button(role: .destructive) {
                                deleteRouteConfirmText = ""
                                pendingDeleteRoute = route
                            } label: {
                                Label(translations.get("commonDelete", fallback: "Delete"), systemImage: "trash")
                                    .font(.caption)
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                }
                .padding(.vertical, DesignTokens.spacingXs)
            }
            Button {
                routeDestination = ""
                routeGateway = ""
                routeInterface = selectedInterfaceName ?? store.overview.interfaces.first?.name ?? ""
                routeFamily = "inet"
                routeMetric = "0"
                routeConfirmation = ""
                showAddRouteSheet = true
            } label: {
                Label(translations.get("hostNetworkAddRoute", fallback: "Add Route"), systemImage: "plus")
            }
        } header: {
            Text(translations.get("hostNetworkRoutesSection", fallback: "Routes"))
        }
    }

    private var hostUsersSection: some View {
        Section(translations.get("hostUsersSectionTitle", fallback: "Host Users")) {
            if capabilities.hostUsers.isEmpty {
                Text(translations.get("hostUsersEmpty", fallback: "No users loaded"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: DesignTokens.spacingSm) {
                        ForEach(capabilities.hostUsers, id: \.self) { user in
                            StatusBadge(text: user, color: DesignTokens.moduleTerminal)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private var addAddressSheet: some View {
        NavigationStack {
            Form {
                Section(translations.get("hostNetworkInterfaceLabel", fallback: "Interface")) {
                    Text(targetInterfaceName)
                        .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                    TextField("192.168.1.10/24", text: $newAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                Section {
                    TextField(targetInterfaceName, text: $addressConfirmation)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text(translations.get("hostNetworkConfirmHeader", fallback: "Safety Confirmation"))
                } footer: {
                    Text(translations.get("hostNetworkConfirmFooter", fallback: "Type the exact interface name to confirm this network change."))
                }
            }
            .navigationTitle(translations.get("hostNetworkAddAddress", fallback: "Add IP Address"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(translations.get("commonCancel", fallback: "Cancel")) { showAddAddressSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(translations.get("commonSave", fallback: "Save")) {
                        Task { await submitAddAddress() }
                    }
                    .disabled(
                        store.isMutating
                            || newAddress.trimmingCharacters(in: .whitespaces).isEmpty
                            || addressConfirmation.trimmingCharacters(in: .whitespaces) != targetInterfaceName
                    )
                }
            }
        }
    }

    private var addRouteSheet: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Destination (e.g. 10.0.0.0/24)", text: $routeDestination)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Gateway (optional)", text: $routeGateway)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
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
                        .keyboardType(.numberPad)
                }
                Section {
                    TextField(routeInterface, text: $routeConfirmation)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text(translations.get("hostNetworkConfirmHeader", fallback: "Safety Confirmation"))
                } footer: {
                    Text(translations.get("hostNetworkConfirmRouteFooter", fallback: "Type the interface name \"\(routeInterface)\" to apply this route."))
                }
            }
            .navigationTitle(translations.get("hostNetworkAddRoute", fallback: "Add Route"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(translations.get("commonCancel", fallback: "Cancel")) { showAddRouteSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(translations.get("commonSave", fallback: "Save")) {
                        Task { await submitAddRoute() }
                    }
                    .disabled(
                        store.isMutating
                            || routeDestination.trimmingCharacters(in: .whitespaces).isEmpty
                            || routeConfirmation.trimmingCharacters(in: .whitespaces) != routeInterface
                    )
                }
            }
        }
    }

    private func reload() async {
        await store.load()
        await capabilities.loadHostUsers()
    }

    private func batchCheckRoutes() async {
        let targets = Array(store.overview.routes.prefix(HostNetworkStore.maxBatchCheckRoutes))
        let ok = await store.batchCheckRoutes(
            targets,
            failureFallback: translations.get("commonOperationFailed", fallback: "Batch check failed")
        )
        if ok {
            $toastText.showOperationNotice(
                translations.get("hostNetworkBatchCheckDone", fallback: "Checked \(targets.count) routes")
            )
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
            showAddAddressSheet = false
            $toastText.showOperationNotice(translations.get("commonSaveSuccess", fallback: "Saved"))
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
            $toastText.showOperationNotice(translations.get("commonDeleted", fallback: "Deleted"))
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
            showAddRouteSheet = false
            $toastText.showOperationNotice(translations.get("commonSaveSuccess", fallback: "Saved"))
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
            $toastText.showOperationNotice(translations.get("commonDeleted", fallback: "Deleted"))
        }
    }

    private func routeConfirmExpected(_ route: HostNetworkRoute?) -> String {
        route?.interface ?? route?.destination ?? ""
    }
}

private extension DesignTokens {
    static let neutralColor = SemanticColors.neutral
}
