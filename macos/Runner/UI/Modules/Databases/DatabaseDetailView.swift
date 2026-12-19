import AppleSharedUI
import SwiftUI

/// macOS 数据库详情：基础信息、MySQL 用户管理与密码、删除。
struct DatabaseDetailView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @Environment(\.dismiss) private var dismiss
    let database: DatabaseModel

    @State private var baseInfo: [String: Any] = [:]
    @State private var isLoading = false
    @State private var loadError: String?
    @State private var users: [DatabaseUserRow] = []
    @State private var isLoadingUsers = false
    @State private var activeSheet: DatabaseDetailSheet?
    @State private var pendingAction: DatabasePendingAction?
    @State private var actionError: String?

    @State private var newUsername = ""
    @State private var newUserHost = "%"
    @State private var newUserPassword = ""
    @State private var databasePasswordDraft = ""
    @State private var userPasswordDraft = ""

    @StateObject private var v261Store = DatabaseUsersV261Store(channel: MacOSDataChannel(channelManager: .shared))
    @State private var showCreatePgUserSheet = false
    @State private var editingPgUser: PostgresqlUserRow?
    @State private var pgPasswordTarget: PostgresqlUserRow?
    @State private var pgPasswordSaveMode = false
    @State private var pgPasswordDraft = ""
    @State private var pgGrantTarget: PostgresqlUserRow?
    @State private var pgGrantDbName = ""
    @State private var pgUserToDelete: PostgresqlUserRow?
    @State private var pgUsernameDraft = ""
    @State private var pgDescriptionDraft = ""
    @State private var pgSuperUserDraft = false
    @State private var pgNewPasswordDraft = ""
    @State private var passwordCheckMessage: String?
    @State private var mysqlCheckTarget: DatabaseUserRow?
    @State private var mysqlCheckNewHost = "%"
    @State private var notice: String?

    var body: some View {
        VStack(spacing: 0) {
            List {
                Section(translations.get("databaseBaseInfoTitle", fallback: "Base Info")) {
                    InfoLine(label: translations.get("databaseNameLabel", fallback: "Name"),
                             value: database.name)
                    InfoLine(label: translations.get("databaseEngineLabel", fallback: "Engine"),
                             value: database.engine.isEmpty ? database.type : database.engine)
                    InfoLine(label: translations.get("databaseVersionLabel", fallback: "Version"),
                             value: database.version)
                    InfoLine(label: translations.get("commonStatus", fallback: "Status"),
                             value: database.status)
                    InfoLine(label: translations.get("databaseTypeMysql", fallback: "Scope"),
                             value: database.scope)
                    if !database.description.isEmpty {
                        InfoLine(label: translations.get("websitesRemarkLabel", fallback: "Remark"),
                                 value: database.description)
                    }
                }

                if !baseInfoFields.isEmpty {
                    Section(translations.get("databaseStatusTitle", fallback: "Status")) {
                        ForEach(baseInfoFields, id: \.0) { item in
                            InfoLine(label: item.0, value: item.1)
                        }
                    }
                }

                if database.scope == "mysql" {
                    Section(translations.get("databaseUserListTitle", fallback: "Database Users")) {
                        if isLoadingUsers && users.isEmpty {
                            ProgressView().controlSize(.small)
                        } else if users.isEmpty {
                            Text(translations.get("databaseUserEmpty", fallback: "No users"))
                                .foregroundStyle(.secondary)
                        }
                        ForEach(users) { user in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(user.username).font(.subheadline.weight(.medium))
                                    Text("@\(user.host)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button {
                                    mysqlCheckNewHost = user.host
                                    mysqlCheckTarget = user
                                } label: {
                                    Image(systemName: "checkmark.shield")
                                }
                                .buttonStyle(.borderless)
                                .help(translations.get("databaseCheckPassword", fallback: "Check Password"))
                                Button {
                                    userPasswordDraft = ""
                                    activeSheet = .changeUserPassword(user)
                                } label: {
                                    Image(systemName: "key")
                                }
                                .buttonStyle(.borderless)
                                .help(translations.get("databaseUserChangePassword",
                                                       fallback: "Change Password"))
                                Button(role: .destructive) {
                                    pendingAction = .deleteUser(user)
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                                .help(translations.get("commonDelete", fallback: "Delete"))
                            }
                            .padding(.vertical, 2)
                        }
                        Button {
                            newUsername = ""
                            newUserHost = "%"
                            newUserPassword = ""
                            activeSheet = .createUser
                        } label: {
                            Label(translations.get("databaseUserCreateAction", fallback: "New User"),
                                  systemImage: "person.badge.plus")
                        }
                        .disabled(database.lookupName.isEmpty)
                    }
                }

                if database.scope == "postgresql" {
                    postgresqlUsersSection
                }

                Section(translations.get("websitesDetailActionsTitle", fallback: "Quick actions")) {
                    Button {
                        databasePasswordDraft = ""
                        activeSheet = .changeDatabasePassword
                    } label: {
                        Label(translations.get("databaseChangePasswordAction",
                                               fallback: "Change Password"),
                              systemImage: "key")
                    }
                    .disabled(database.lookupName.isEmpty)
                    Button(role: .destructive) {
                        pendingAction = .deleteDatabase
                    } label: {
                        Label(translations.get("commonDelete", fallback: "Delete"),
                              systemImage: "trash")
                    }
                }

                if let loadError {
                    Section {
                        Text(loadError).font(.caption).foregroundStyle(.red)
                    }
                }
            }
            .listStyle(.inset)
        }
        .navigationTitle(database.name)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(translations.get("commonClose", fallback: "Close")) {
                    dismiss()
                }
            }
            ToolbarItem(placement: .automatic) {
                Button {
                    Task {
                        await loadBaseInfo()
                        if database.scope == "mysql" {
                            await loadUsers()
                        } else if database.scope == "postgresql" {
                            await v261Store.loadPostgresqlUsers(database: database.lookupName)
                        }
                    }
                } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"),
                          systemImage: "arrow.clockwise")
                }
                .disabled(isLoading)
                .help(translations.get("commonRefresh", fallback: "Refresh"))
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .createUser:
                createUserSheet
            case .changeDatabasePassword:
                databasePasswordSheet
            case .changeUserPassword(let user):
                userPasswordSheet(user)
            }
        }
        .sheet(isPresented: $showCreatePgUserSheet) {
            createPgUserSheet
        }
        .sheet(item: $editingPgUser) { user in
            editPgUserSheet(user)
        }
        .alert(
            translations.get("databasePasswordCheckTitle", fallback: "Password Check"),
            isPresented: Binding(get: { passwordCheckMessage != nil }, set: { if !$0 { passwordCheckMessage = nil } })
        ) {
            Button(translations.get("commonOk", fallback: "OK"), role: .cancel) { passwordCheckMessage = nil }
        } message: {
            Text(passwordCheckMessage ?? "")
        }
        .alert(
            translations.get("databaseCheckPassword", fallback: "Check MySQL Password"),
            isPresented: Binding(get: { mysqlCheckTarget != nil }, set: { if !$0 { mysqlCheckTarget = nil } })
        ) {
            TextField(translations.get("databaseUserHostLabel", fallback: "New Host"), text: $mysqlCheckNewHost)
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { mysqlCheckTarget = nil }
            Button(translations.get("databaseCheckAction", fallback: "Check")) {
                guard let target = mysqlCheckTarget else { return }
                let newHost = mysqlCheckNewHost.trimmingCharacters(in: .whitespaces)
                mysqlCheckTarget = nil
                Task {
                    if let res = await v261Store.checkMysqlPassword(
                        database: database.lookupName,
                        username: target.username,
                        host: target.host,
                        newHost: newHost.isEmpty ? target.host : newHost,
                        failureFallback: translations.get("commonOperationFailed", fallback: "Check failed")
                    ) {
                        passwordCheckMessage = res.hasConflicts
                            ? "Shared password users: \(res.users.joined(separator: ", "))"
                            : "No shared password conflicts found."
                    } else {
                        actionError = v261Store.errorMessage
                    }
                }
            }
        }
        .alert(
            pgPasswordSaveMode ? "Save Password Only" : "Change Password",
            isPresented: Binding(get: { pgPasswordTarget != nil }, set: { if !$0 { pgPasswordTarget = nil } })
        ) {
            SecureField("New Password", text: $pgPasswordDraft)
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { pgPasswordTarget = nil }
            Button(translations.get("commonSave", fallback: "Save")) {
                guard let user = pgPasswordTarget else { return }
                let pwd = pgPasswordDraft
                let saveOnly = pgPasswordSaveMode
                pgPasswordTarget = nil
                Task {
                    let ok = saveOnly
                        ? await v261Store.savePostgresqlPassword(
                            database: database.lookupName,
                            username: user.username,
                            password: pwd,
                            failureFallback: "Save failed"
                        )
                        : await v261Store.updatePostgresqlPassword(
                            database: database.lookupName,
                            username: user.username,
                            password: pwd,
                            failureFallback: "Save failed"
                        )
                    if ok {
                        $notice.showOperationNotice("Saved")
                    } else {
                        actionError = v261Store.errorMessage
                    }
                }
            }
        }
        .alert(
            "Grant Database",
            isPresented: Binding(get: { pgGrantTarget != nil }, set: { if !$0 { pgGrantTarget = nil } })
        ) {
            TextField("Database Name", text: $pgGrantDbName)
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { pgGrantTarget = nil }
            Button("Grant") {
                guard let user = pgGrantTarget else { return }
                let dbName = pgGrantDbName.trimmingCharacters(in: .whitespaces)
                pgGrantTarget = nil
                guard !dbName.isEmpty else { return }
                Task {
                    let ok = await v261Store.grantPostgresqlUser(
                        database: database.lookupName,
                        targetDatabase: dbName,
                        username: user.username,
                        failureFallback: "Grant failed"
                    )
                    if ok { $notice.showOperationNotice("Granted \(dbName)") }
                    else { actionError = v261Store.errorMessage }
                }
            }
        }
        .confirmationDialog(
            translations.get("deleteConfirmTitle", fallback: "Confirm Deletion"),
            isPresented: Binding(get: { pgUserToDelete != nil }, set: { if !$0 { pgUserToDelete = nil } }),
            titleVisibility: .visible
        ) {
            Button(translations.get("commonDelete", fallback: "Delete"), role: .destructive) {
                guard let user = pgUserToDelete else { return }
                pgUserToDelete = nil
                Task {
                    let ok = await v261Store.deletePostgresqlUser(
                        database: database.lookupName,
                        username: user.username,
                        failureFallback: "Delete failed"
                    )
                    if ok { $notice.showOperationNotice("Deleted") }
                    else { actionError = v261Store.errorMessage }
                }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { pgUserToDelete = nil }
        } message: {
            Text(pgUserToDelete?.username ?? "")
        }
        .operationNotice(notice)
        .confirmationDialog(
            pendingTitle,
            isPresented: Binding(
                get: { pendingAction != nil },
                set: { if !$0 { pendingAction = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let action = pendingAction {
                Button(pendingButton(action), role: .destructive) {
                    run(action)
                }
                Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) {
                    pendingAction = nil
                }
            }
        } message: {
            Text(pendingMessage)
        }
        .alert(
            translations.get("commonError", fallback: "Error"),
            isPresented: Binding(
                get: { actionError != nil },
                set: { if !$0 { actionError = nil } }
            )
        ) {
            Button(translations.get("commonOk", fallback: "OK"), role: .cancel) {
                actionError = nil
            }
        } message: {
            Text(actionError ?? "")
        }
        .task {
            await loadBaseInfo()
            if database.scope == "mysql" {
                await loadUsers()
            } else if database.scope == "postgresql" {
                await v261Store.loadPostgresqlUsers(database: database.lookupName)
            }
        }
    }

    private var postgresqlUsersSection: some View {
        Section(translations.get("databasePgUsersTitle", fallback: "PostgreSQL Users")) {
            if v261Store.isLoading && v261Store.pgUsers.isEmpty {
                ProgressView().controlSize(.small)
            } else if v261Store.pgUsers.isEmpty {
                Text(translations.get("databaseUserEmpty", fallback: "No users"))
                    .foregroundStyle(.secondary)
            }
            ForEach(v261Store.pgUsers) { user in
                VStack(alignment: .leading, spacing: DesignTokens.spacingXs) {
                    HStack(spacing: DesignTokens.spacingSm) {
                        Text(user.username).font(.subheadline.weight(.medium))
                        if user.superUser { StatusBadge(text: "SUPER", color: DesignTokens.semanticWarning) }
                        if user.isProtected { StatusBadge(text: "PROTECTED", color: DesignTokens.semanticInfo) }
                        Spacer()
                        Button("Grant") {
                            pgGrantDbName = database.name
                            pgGrantTarget = user
                        }.buttonStyle(.borderless)
                        Button("Check") {
                            Task {
                                if let res = await v261Store.checkPostgresqlPassword(
                                    database: database.lookupName,
                                    username: user.username,
                                    failureFallback: "Check failed"
                                ) {
                                    passwordCheckMessage = res.hasConflicts
                                        ? "Shared password users: \(res.users.joined(separator: ", "))"
                                        : "No shared password conflicts found."
                                } else {
                                    actionError = v261Store.errorMessage
                                }
                            }
                        }.buttonStyle(.borderless)
                        Button("Pwd") {
                            pgPasswordDraft = ""
                            pgPasswordSaveMode = false
                            pgPasswordTarget = user
                        }.buttonStyle(.borderless)
                        Button("Save Pwd") {
                            pgPasswordDraft = user.password
                            pgPasswordSaveMode = true
                            pgPasswordTarget = user
                        }.buttonStyle(.borderless)
                        Button("Edit") {
                            pgDescriptionDraft = user.description
                            pgSuperUserDraft = user.superUser
                            editingPgUser = user
                        }.buttonStyle(.borderless)
                        if !user.isProtected {
                            Button(role: .destructive) {
                                pgUserToDelete = user
                            } label: {
                                Image(systemName: "trash")
                            }.buttonStyle(.borderless)
                        }
                    }
                    if !user.description.isEmpty {
                        Text(user.description).font(.caption).foregroundStyle(.secondary)
                    }
                    if !user.databases.isEmpty {
                        HStack(spacing: DesignTokens.spacingXs) {
                            ForEach(user.databases, id: \.self) { db in
                                HStack(spacing: 4) {
                                    Text(db).font(.caption2)
                                    Button {
                                        Task {
                                            let ok = await v261Store.revokePostgresqlUser(
                                                database: database.lookupName,
                                                targetDatabase: db,
                                                username: user.username,
                                                failureFallback: "Revoke failed"
                                            )
                                            if ok { $notice.showOperationNotice("Revoked \(db)") }
                                            else { actionError = v261Store.errorMessage }
                                        }
                                    } label: {
                                        Image(systemName: "xmark.circle.fill").font(.caption2)
                                    }
                                    .buttonStyle(.borderless)
                                }
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(SemanticColors.surface)
                                .clipShape(Capsule())
                            }
                        }
                    }
                }
                .padding(.vertical, 2)
            }
            Button {
                pgUsernameDraft = ""
                pgNewPasswordDraft = ""
                pgDescriptionDraft = ""
                pgSuperUserDraft = false
                showCreatePgUserSheet = true
            } label: {
                Label(translations.get("databaseUserCreateAction", fallback: "New User"),
                      systemImage: "person.badge.plus")
            }
            .disabled(database.lookupName.isEmpty)
        }
    }

    private var createPgUserSheet: some View {
        VStack(alignment: .leading, spacing: DesignTokens.spacingMd) {
            Text("New PostgreSQL User").font(.headline)
            Form {
                TextField("Username", text: $pgUsernameDraft)
                SecureField("Password", text: $pgNewPasswordDraft)
                TextField("Description", text: $pgDescriptionDraft)
                Toggle("Super User", isOn: $pgSuperUserDraft)
            }
            .formStyle(.grouped)
            HStack {
                Spacer()
                Button(translations.get("commonCancel", fallback: "Cancel")) { showCreatePgUserSheet = false }
                Button(translations.get("commonSave", fallback: "Save")) {
                    Task {
                        let ok = await v261Store.createPostgresqlUser(
                            database: database.lookupName,
                            username: pgUsernameDraft.trimmingCharacters(in: .whitespaces),
                            password: pgNewPasswordDraft,
                            description: pgDescriptionDraft,
                            superUser: pgSuperUserDraft,
                            failureFallback: "Create failed"
                        )
                        if ok {
                            showCreatePgUserSheet = false
                            $notice.showOperationNotice("Saved")
                        } else {
                            actionError = v261Store.errorMessage
                        }
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(pgUsernameDraft.trimmingCharacters(in: .whitespaces).isEmpty || pgNewPasswordDraft.isEmpty)
            }
        }
        .padding(DesignTokens.spacingLg)
        .frame(width: 420)
    }

    private func editPgUserSheet(_ user: PostgresqlUserRow) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.spacingMd) {
            Text("Edit PostgreSQL User").font(.headline)
            Form {
                LabeledContent("Username", value: user.username)
                TextField("Description", text: $pgDescriptionDraft)
                Toggle("Super User", isOn: $pgSuperUserDraft)
            }
            .formStyle(.grouped)
            HStack {
                Spacer()
                Button(translations.get("commonCancel", fallback: "Cancel")) { editingPgUser = nil }
                Button(translations.get("commonSave", fallback: "Save")) {
                    Task {
                        let ok = await v261Store.updatePostgresqlUser(
                            database: database.lookupName,
                            username: user.username,
                            description: pgDescriptionDraft,
                            superUser: pgSuperUserDraft,
                            failureFallback: "Update failed"
                        )
                        if ok {
                            editingPgUser = nil
                            $notice.showOperationNotice("Saved")
                        } else {
                            actionError = v261Store.errorMessage
                        }
                    }
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(DesignTokens.spacingLg)
        .frame(width: 420)
    }

    private var createUserSheet: some View {
        NavigationStack {
            Form {
                TextField(translations.get("databaseUsernameLabel", fallback: "Username"),
                          text: $newUsername)
                TextField(translations.get("databaseUserHostLabel", fallback: "Host"),
                          text: $newUserHost)
                SecureField(translations.get("databasePasswordLabel", fallback: "Password"),
                            text: $newUserPassword)
            }
            .navigationTitle(translations.get("databaseUserCreateAction", fallback: "New User"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(translations.get("commonCancel", fallback: "Cancel")) {
                        activeSheet = nil
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(translations.get("commonSave", fallback: "Save")) {
                        Task { await createUser() }
                    }
                    .disabled(newUsername.trimmingCharacters(in: .whitespaces).isEmpty
                              || newUserHost.trimmingCharacters(in: .whitespaces).isEmpty
                              || newUserPassword.isEmpty)
                }
            }
            .formStyle(.grouped)
            .frame(minWidth: 440, minHeight: 280)
        }
    }

    private var databasePasswordSheet: some View {
        NavigationStack {
            Form {
                SecureField(translations.get("databasePasswordLabel", fallback: "Password"),
                            text: $databasePasswordDraft)
                Text(translations.get("databaseChangePasswordHint",
                                      fallback: "The database password is updated immediately."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .navigationTitle(translations.get("databaseChangePasswordAction", fallback: "Change Password"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(translations.get("commonCancel", fallback: "Cancel")) {
                        activeSheet = nil
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(translations.get("commonSave", fallback: "Save")) {
                        Task { await changeDatabasePassword() }
                    }
                    .disabled(databasePasswordDraft.isEmpty)
                }
            }
            .formStyle(.grouped)
            .frame(minWidth: 440, minHeight: 240)
        }
    }

    private func userPasswordSheet(_ user: DatabaseUserRow) -> some View {
        NavigationStack {
            Form {
                SecureField(translations.get("databaseUserNewPasswordLabel",
                                             fallback: "New Password"),
                            text: $userPasswordDraft)
            }
            .navigationTitle(translations.get("databaseUserChangePassword",
                                              fallback: "Change Password"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(translations.get("commonCancel", fallback: "Cancel")) {
                        activeSheet = nil
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(translations.get("commonSave", fallback: "Save")) {
                        Task { await changeUserPassword(user) }
                    }
                    .disabled(userPasswordDraft.isEmpty)
                }
            }
            .formStyle(.grouped)
            .frame(minWidth: 440, minHeight: 220)
        }
    }

    private var baseInfoFields: [(String, String)] {
        baseInfo
            .filter { _, value in
                value is String || value is Int || value is Double || value is Bool
            }
            .sorted { $0.key < $1.key }
            .map { ($0.key, "\($0.value)") }
    }

    private func loadBaseInfo() async {
        isLoading = true
        do {
            let raw = try await ChannelManager.shared.invokeDataMethodAsync(
                "getDatabaseBaseInfo",
                arguments: ["type": database.scope, "name": database.name]
            )
            baseInfo = raw as? [String: Any] ?? [:]
            loadError = nil
        } catch {
            loadError = error.localizedDescription
        }
        isLoading = false
    }

    private func loadUsers() async {
        guard database.scope == "mysql", !isLoadingUsers else { return }
        isLoadingUsers = true
        do {
            let raw = try await ChannelManager.shared.invokeDataMethodAsync(
                "getDatabaseUsers",
                arguments: ["database": database.lookupName]
            )
            let items = raw as? [[String: Any]] ?? []
            users = items.compactMap { item in
                guard let username = item["username"] as? String, !username.isEmpty else {
                    return nil
                }
                return DatabaseUserRow(
                    username: username,
                    host: item["host"] as? String ?? "%",
                    description: item["description"] as? String ?? ""
                )
            }
        } catch {
            loadError = error.localizedDescription
        }
        isLoadingUsers = false
    }

    private func createUser() async {
        do {
            let raw = try await ChannelManager.shared.invokeDataMethodAsync(
                "createDatabaseUser",
                arguments: [
                    "database": database.lookupName,
                    "username": newUsername.trimmingCharacters(in: .whitespaces),
                    "host": newUserHost.trimmingCharacters(in: .whitespaces),
                    "password": newUserPassword,
                    "description": "",
                ]
            )
            guard success(raw) else {
                actionError = translations.get("commonSaveFailed", fallback: "Save failed")
                return
            }
            activeSheet = nil
            await loadUsers()
        } catch {
            actionError = error.localizedDescription
        }
    }

    private func changeDatabasePassword() async {
        do {
            let raw = try await ChannelManager.shared.invokeDataMethodAsync(
                "changeDatabasePassword",
                arguments: [
                    "scope": database.scope,
                    "name": database.name,
                    "lookupName": database.lookupName,
                    "engine": database.engine,
                    "source": database.source,
                    "id": database.recordId ?? 0,
                    "password": databasePasswordDraft,
                ]
            )
            guard success(raw) else {
                actionError = translations.get("commonSaveFailed", fallback: "Save failed")
                return
            }
            activeSheet = nil
        } catch {
            actionError = error.localizedDescription
        }
    }

    private func changeUserPassword(_ user: DatabaseUserRow) async {
        do {
            let raw = try await ChannelManager.shared.invokeDataMethodAsync(
                "updateDatabaseUserPassword",
                arguments: [
                    "database": database.lookupName,
                    "username": user.username,
                    "host": user.host,
                    "password": userPasswordDraft,
                ]
            )
            guard success(raw) else {
                actionError = translations.get("commonSaveFailed", fallback: "Save failed")
                return
            }
            activeSheet = nil
        } catch {
            actionError = error.localizedDescription
        }
    }

    private func deleteUser(_ user: DatabaseUserRow) async {
        do {
            let raw = try await ChannelManager.shared.invokeDataMethodAsync(
                "deleteDatabaseUser",
                arguments: [
                    "database": database.lookupName,
                    "username": user.username,
                    "host": user.host,
                ]
            )
            guard success(raw) else {
                actionError = translations.get("commonDeleteFailed", fallback: "Delete failed")
                return
            }
            await loadUsers()
        } catch {
            actionError = error.localizedDescription
        }
    }

    private func deleteDatabase() async {
        guard let id = database.recordId else {
            actionError = translations.get("commonDeleteFailed", fallback: "Delete failed")
            return
        }
        do {
            let raw = try await ChannelManager.shared.invokeDataMethodAsync(
                "deleteDatabase",
                arguments: ["id": id]
            )
            guard success(raw) else {
                actionError = translations.get("commonDeleteFailed", fallback: "Delete failed")
                return
            }
            dismiss()
        } catch {
            actionError = error.localizedDescription
        }
    }

    private func success(_ raw: Any?) -> Bool {
        (raw as? [String: Any])?["success"] as? Bool ?? false
    }

    private var pendingTitle: String {
        guard let pendingAction else { return "" }
        switch pendingAction {
        case .deleteDatabase:
            return translations.get("deleteConfirmTitle", fallback: "Confirm Deletion")
        case .deleteUser:
            return translations.get("commonDelete", fallback: "Delete")
        }
    }

    private var pendingMessage: String {
        guard let pendingAction else { return "" }
        switch pendingAction {
        case .deleteDatabase:
            return translations.get("deleteCannotUndoMessage",
                                    fallback: "This action cannot be undone.")
        case .deleteUser(let user):
            return translations.get("databaseUserDeleteConfirm", fallback: "Delete user {name}?")
                .replacingOccurrences(of: "{name}", with: user.username)
                .replacingOccurrences(of: "{0}", with: user.username)
        }
    }

    private func pendingButton(_ action: DatabasePendingAction) -> String {
        switch action {
        case .deleteDatabase, .deleteUser:
            return translations.get("commonDelete", fallback: "Delete")
        }
    }

    private func run(_ action: DatabasePendingAction) {
        pendingAction = nil
        Task {
            switch action {
            case .deleteDatabase:
                await deleteDatabase()
            case .deleteUser(let user):
                await deleteUser(user)
            }
        }
    }
}

struct DatabaseUserRow: Identifiable {
    let username: String
    let host: String
    let description: String

    var id: String { "\(username)@\(host)" }
}

enum DatabaseDetailSheet: Identifiable {
    case createUser
    case changeDatabasePassword
    case changeUserPassword(DatabaseUserRow)

    var id: String {
        switch self {
        case .createUser: return "create-user"
        case .changeDatabasePassword: return "database-password"
        case .changeUserPassword(let user): return "user-password-\(user.id)"
        }
    }
}

enum DatabasePendingAction: Identifiable {
    case deleteDatabase
    case deleteUser(DatabaseUserRow)

    var id: String {
        switch self {
        case .deleteDatabase: return "delete-database"
        case .deleteUser(let user): return "delete-user-\(user.id)"
        }
    }
}