import AppleSharedUI
import SwiftUI

/// macOS 网站 DNS 记录管理视图：支持账户与 Zone 选择、全类型记录增删改查。
struct WebsiteDnsRecordsView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @Environment(\.dismiss) private var dismiss
    @StateObject private var store = WebsiteDnsStore(channel: MacOSDataChannel(channelManager: .shared))

    @State private var selectedAccountId: Int?
    @State private var selectedZone: WebsiteDnsZone?
    @State private var showRecordSheet = false
    @State private var editingRecord: WebsiteDnsRecord?
    @State private var pendingDelete: WebsiteDnsRecord?

    @State private var recordName = ""
    @State private var recordType: WebsiteDnsRecordType = .A
    @State private var recordValue = ""
    @State private var recordTtl = "600"
    @State private var recordPriority = "0"
    @State private var recordProxied = false
    @State private var recordRemark = ""
    @State private var notice: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: DesignTokens.spacingMd) {
                if !store.accounts.isEmpty {
                    Picker(
                        translations.get("websiteDnsAccountLabel", fallback: "Account"),
                        selection: Binding(
                            get: { selectedAccountId ?? 0 },
                            set: { newId in
                                selectedAccountId = newId == 0 ? nil : newId
                                selectedZone = nil
                                guard newId > 0 else { return }
                                Task {
                                    await store.loadZones(accountId: newId)
                                    if let zone = store.zones.first {
                                        selectedZone = zone
                                        await store.loadRecords(accountId: newId, zone: zone)
                                    }
                                }
                            }
                        )
                    ) {
                        ForEach(store.accounts) { account in
                            Text(account.type.isEmpty ? account.name : "\(account.name) (\(account.type))").tag(account.id)
                        }
                    }
                    .frame(maxWidth: 260)
                }
                if !store.zones.isEmpty {
                    Picker(
                        translations.get("websiteDnsZoneLabel", fallback: "Zone"),
                        selection: Binding(
                            get: { selectedZone?.id ?? "" },
                            set: { zoneId in
                                guard let zone = store.zones.first(where: { $0.id == zoneId }),
                                      let accountId = selectedAccountId else { return }
                                selectedZone = zone
                                Task { await store.loadRecords(accountId: accountId, zone: zone) }
                            }
                        )
                    ) {
                        ForEach(store.zones) { zone in
                            Text(zone.name).tag(zone.id)
                        }
                    }
                    .frame(maxWidth: 240)
                }
                Spacer()
                Button {
                    prepareCreate()
                } label: {
                    Label(translations.get("commonAdd", fallback: "Add"), systemImage: "plus")
                }
                .disabled(selectedAccountId == nil || selectedZone == nil)
                Button {
                    Task { await refreshCurrent() }
                } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
            }
            .padding(DesignTokens.spacingMd)

            Divider()

            if store.isLoading && store.accounts.isEmpty {
                LoadingView()
            } else if store.accounts.isEmpty {
                EmptyStateView(icon: "network", message: translations.get("websiteDnsNoAccount", fallback: "No DNS accounts configured"))
            } else if store.records.isEmpty {
                EmptyStateView(icon: "list.bullet", message: translations.get("websiteDnsEmpty", fallback: "No DNS records"))
            } else {
                Table(store.records) {
                    TableColumn("Type") { record in
                        StatusBadge(text: record.type, color: DesignTokens.moduleWebsites)
                    }
                    .width(72)
                    TableColumn("Name") { record in
                        Text(record.name.isEmpty ? "@" : record.name)
                    }
                    TableColumn("Value") { record in
                        Text(record.value)
                            .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                            .lineLimit(1)
                    }
                    TableColumn("TTL") { record in
                        Text("\(record.ttl)").monospacedDigit()
                    }
                    .width(64)
                    TableColumn("Proxied") { record in
                        Image(systemName: record.proxied ? "cloud.fill" : "cloud")
                            .foregroundStyle(record.proxied ? DesignTokens.semanticWarning : SemanticColors.neutral)
                    }
                    .width(64)
                    TableColumn("") { record in
                        HStack(spacing: DesignTokens.spacingSm) {
                            if !record.readOnly {
                                Button {
                                    prepareEdit(record)
                                } label: {
                                    Image(systemName: "pencil")
                                }
                                .buttonStyle(.borderless)
                            }
                            if !record.readOnly && !record.deleteProtected {
                                Button(role: .destructive) {
                                    pendingDelete = record
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                    }
                    .width(64)
                }
            }
        }
        .navigationTitle(translations.get("websiteDnsTitle", fallback: "DNS Records"))
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(translations.get("commonClose", fallback: "Close")) { dismiss() }
            }
        }
        .sheet(isPresented: $showRecordSheet) {
            recordFormSheet
        }
        .confirmationDialog(
            translations.get("deleteConfirmTitle", fallback: "Confirm Deletion"),
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            titleVisibility: .visible
        ) {
            Button(translations.get("commonDelete", fallback: "Delete"), role: .destructive) {
                Task { await confirmDelete() }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { pendingDelete = nil }
        } message: {
            Text(pendingDelete.map { "\($0.type) \($0.name) → \($0.value)" } ?? "")
        }
        .alert(
            translations.get("commonError", fallback: "Error"),
            isPresented: Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })
        ) {
            Button(translations.get("commonOk", fallback: "OK"), role: .cancel) { store.errorMessage = nil }
        } message: {
            Text(store.errorMessage ?? "")
        }
        .operationNotice(notice)
        .task {
            await store.loadAccounts()
            if selectedAccountId == nil, let first = store.accounts.first {
                selectedAccountId = first.id
                await store.loadZones(accountId: first.id)
                if let zone = store.zones.first {
                    selectedZone = zone
                    await store.loadRecords(accountId: first.id, zone: zone)
                }
            }
        }
    }

    private var recordFormSheet: some View {
        VStack(alignment: .leading, spacing: DesignTokens.spacingMd) {
            Text(editingRecord == nil ? "New DNS Record" : "Edit DNS Record").font(.headline)
            Form {
                Picker("Type", selection: $recordType) {
                    ForEach(WebsiteDnsRecordType.allCases) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
                TextField("Name (e.g. www or @)", text: $recordName)
                TextField("Value", text: $recordValue)
                TextField("TTL", text: $recordTtl)
                if recordType == .MX || recordType == .SRV {
                    TextField("Priority", text: $recordPriority)
                }
                Toggle("Proxied", isOn: $recordProxied)
                TextField("Remark", text: $recordRemark)
            }
            .formStyle(.grouped)
            HStack {
                Spacer()
                Button(translations.get("commonCancel", fallback: "Cancel")) { showRecordSheet = false }
                Button(translations.get("commonSave", fallback: "Save")) {
                    Task { await submitRecord() }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(store.isMutating || recordValue.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(DesignTokens.spacingLg)
        .frame(width: 440)
    }

    private func prepareCreate() {
        editingRecord = nil
        recordName = ""
        recordType = .A
        recordValue = ""
        recordTtl = "600"
        recordPriority = "0"
        recordProxied = false
        recordRemark = ""
        showRecordSheet = true
    }

    private func prepareEdit(_ record: WebsiteDnsRecord) {
        editingRecord = record
        recordName = record.name
        recordType = WebsiteDnsRecordType(rawValue: record.type.uppercased()) ?? .A
        recordValue = record.value
        recordTtl = "\(record.ttl)"
        recordPriority = "\(record.priority)"
        recordProxied = record.proxied
        recordRemark = record.remark
        showRecordSheet = true
    }

    private func refreshCurrent() async {
        if let accountId = selectedAccountId, let zone = selectedZone {
            await store.loadRecords(accountId: accountId, zone: zone)
        } else if let accountId = selectedAccountId {
            await store.loadZones(accountId: accountId)
        } else {
            await store.loadAccounts()
        }
    }

    private func submitRecord() async {
        guard let accountId = selectedAccountId, let zone = selectedZone else { return }
        let ttl = Int(recordTtl) ?? 600
        let priority = Int(recordPriority) ?? 0
        let ok: Bool
        if let editingRecord {
            ok = await store.updateRecord(
                accountId: accountId,
                zone: zone,
                id: editingRecord.id,
                name: recordName.trimmingCharacters(in: .whitespaces),
                type: recordType.rawValue,
                value: recordValue.trimmingCharacters(in: .whitespaces),
                ttl: ttl,
                priority: priority,
                proxied: recordProxied,
                remark: recordRemark,
                failureFallback: translations.get("commonSaveFailed", fallback: "Save failed")
            )
        } else {
            ok = await store.createRecord(
                accountId: accountId,
                zone: zone,
                name: recordName.trimmingCharacters(in: .whitespaces),
                type: recordType.rawValue,
                value: recordValue.trimmingCharacters(in: .whitespaces),
                ttl: ttl,
                priority: priority,
                proxied: recordProxied,
                remark: recordRemark,
                failureFallback: translations.get("commonSaveFailed", fallback: "Save failed")
            )
        }
        if ok {
            showRecordSheet = false
            $notice.showOperationNotice(translations.get("commonSaveSuccess", fallback: "Saved"))
        }
    }

    private func confirmDelete() async {
        guard let record = pendingDelete, let accountId = selectedAccountId, let zone = selectedZone else { return }
        pendingDelete = nil
        let ok = await store.deleteRecord(
            accountId: accountId,
            zone: zone,
            record: record,
            failureFallback: translations.get("commonDeleteFailed", fallback: "Delete failed")
        )
        if ok {
            $notice.showOperationNotice(translations.get("commonDeleted", fallback: "Deleted"))
        }
    }
}
