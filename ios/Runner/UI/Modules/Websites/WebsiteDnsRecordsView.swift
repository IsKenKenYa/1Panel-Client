import AppleSharedUI
import SwiftUI

/// iOS 网站 DNS 记录管理页：选择 DNS 账户与 Zone 后增删改查解析记录。
struct WebsiteDnsRecordsView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = WebsiteDnsStore(channel: IOSDataChannel(channelManager: .shared))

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
    @State private var toastText: String?

    var body: some View {
        Group {
            if store.isLoading && store.accounts.isEmpty {
                LoadingView()
            } else if store.accounts.isEmpty {
                EmptyStateView(
                    icon: "network",
                    message: translations.get("websiteDnsNoAccount", fallback: "No DNS accounts configured")
                )
            } else {
                List {
                    selectorSection
                    recordsSection
                }
                .listStyle(.insetGrouped)
                .refreshable {
                    await refreshCurrent()
                }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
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
        }
        .sheet(isPresented: $showRecordSheet) {
            recordFormSheet
        }
        .confirmationDialog(
            translations.get("deleteConfirmTitle", fallback: "Confirm Deletion"),
            isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button(translations.get("commonDelete", fallback: "Delete"), role: .destructive) {
                Task { await confirmDelete() }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) {
                pendingDelete = nil
            }
        } message: {
            Text(pendingDelete.map { "\($0.type) \($0.name) → \($0.value)" } ?? "")
        }
        .alert(
            translations.get("commonError", fallback: "Error"),
            isPresented: Binding(
                get: { store.errorMessage != nil },
                set: { if !$0 { store.errorMessage = nil } }
            )
        ) {
            Button(translations.get("commonOk", fallback: "OK"), role: .cancel) { store.errorMessage = nil }
        } message: {
            Text(store.errorMessage ?? "")
        }
        .operationNotice(toastText)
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

    private var selectorSection: some View {
        Section(translations.get("websiteDnsZoneSection", fallback: "DNS Zone")) {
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
            }
        }
    }

    private var recordsSection: some View {
        Section(translations.get("websiteDnsRecordsSection", fallback: "Records")) {
            if store.isLoading && store.records.isEmpty {
                ProgressView().controlSize(.small)
            } else if store.records.isEmpty {
                Text(translations.get("websiteDnsEmpty", fallback: "No DNS records"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(store.records) { record in
                    VStack(alignment: .leading, spacing: DesignTokens.spacingXs) {
                        HStack(spacing: DesignTokens.spacingSm) {
                            StatusBadge(text: record.type, color: DesignTokens.moduleWebsites)
                            Text(record.name.isEmpty ? "@" : record.name)
                                .font(.subheadline.weight(.medium))
                                .lineLimit(1)
                            Spacer()
                            if record.proxied {
                                Image(systemName: "cloud.fill")
                                    .font(.caption)
                                    .foregroundStyle(DesignTokens.semanticWarning)
                                    .accessibilityLabel("Proxied")
                            }
                            Text("TTL \(record.ttl)")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        Text(record.value)
                            .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                        if !record.remark.isEmpty {
                            Text(record.remark)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, DesignTokens.spacingXs / 2)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if !record.readOnly {
                            prepareEdit(record)
                        }
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        if !record.readOnly && !record.deleteProtected {
                            Button(role: .destructive) {
                                pendingDelete = record
                            } label: {
                                Label(translations.get("commonDelete", fallback: "Delete"), systemImage: "trash")
                            }
                        }
                        if !record.readOnly {
                            Button {
                                prepareEdit(record)
                            } label: {
                                Label(translations.get("commonEdit", fallback: "Edit"), systemImage: "pencil")
                            }
                            .tint(.blue)
                        }
                    }
                }
            }
        }
    }

    private var recordFormSheet: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Type", selection: $recordType) {
                        ForEach(WebsiteDnsRecordType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    TextField("Name (e.g. www or @)", text: $recordName)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Value", text: $recordValue)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("TTL", text: $recordTtl)
                        .keyboardType(.numberPad)
                    if recordType == .MX || recordType == .SRV {
                        TextField("Priority", text: $recordPriority)
                            .keyboardType(.numberPad)
                    }
                    Toggle("Proxied", isOn: $recordProxied)
                    TextField("Remark", text: $recordRemark)
                }
            }
            .navigationTitle(
                editingRecord == nil
                    ? translations.get("websiteDnsCreateTitle", fallback: "New DNS Record")
                    : translations.get("websiteDnsEditTitle", fallback: "Edit DNS Record")
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(translations.get("commonCancel", fallback: "Cancel")) { showRecordSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(translations.get("commonSave", fallback: "Save")) {
                        Task { await submitRecord() }
                    }
                    .disabled(store.isMutating || recordValue.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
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
            $toastText.showOperationNotice(translations.get("commonSaveSuccess", fallback: "Saved"))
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
            $toastText.showOperationNotice(translations.get("commonDeleted", fallback: "Deleted"))
        }
    }
}
