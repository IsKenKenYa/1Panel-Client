import SwiftUI
import AppleSharedUI

/// 数据库详情：基础信息、MySQL 用户管理、修改密码与删除。
/// 列表行已携带 scope/名称等字段，详情页按需再取服务端基础信息。
struct DatabaseUserRow: Identifiable {
    let username: String
    let host: String
    let description: String

    var id: String { "\(username)@\(host)" }
}

struct DatabaseDetailView: View {
    let reference: DatabaseRef
    @EnvironmentObject var translations: TranslationsManager
    @Environment(\.dismiss) private var dismiss

    @State private var baseInfo: [String: Any] = [:]
    @State private var isLoading = false
    @State private var showPasswordSheet = false
    @State private var showDeleteConfirm = false
    @State private var newPassword = ""
    @State private var toastText: String?

    @State private var users: [DatabaseUserRow] = []
    @State private var isLoadingUsers = false
    @State private var showCreateUserSheet = false
    @State private var newUsername = ""
    @State private var newUserHost = "%"
    @State private var newUserPassword = ""
    @State private var userForPassword: DatabaseUserRow?
    @State private var userPasswordDraft = ""
    @State private var userToDelete: DatabaseUserRow?

    @StateObject private var v261Store = DatabaseUsersV261Store(channel: IOSDataChannel(channelManager: .shared))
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

    var body: some View {
        List {
            Section(translations.get("databaseBaseInfoTitle", fallback: "Base Info")) {
                InfoLine(label: translations.get("databaseNameLabel", fallback: "Name"),
                         value: reference.name)
                InfoLine(label: translations.get("databaseTypeMysql", fallback: "MySQL"),
                         value: reference.scope)
                InfoLine(label: translations.get("databaseEngineLabel", fallback: "Engine"),
                         value: reference.engine)
                InfoLine(label: translations.get("databaseVersionLabel", fallback: "Version"),
                         value: reference.version)
                InfoLine(label: translations.get("commonStatus", fallback: "Status"),
                         value: reference.status)
                if !reference.description.isEmpty {
                    InfoLine(label: translations.get("websitesRemarkLabel", fallback: "Remark"),
                             value: reference.description)
                }
            }

            if !baseInfoFields.isEmpty {
                Section(translations.get("databaseStatusTitle", fallback: "Status")) {
                    ForEach(baseInfoFields, id: \.0) { item in
                        InfoLine(label: item.0, value: item.1)
                    }
                }
            }

            if reference.scope == "mysql" {
                Section {
                    ForEach(users) { user in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(user.username)
                                .font(.subheadline.weight(.medium))
                            Text("@\(user.host)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                userToDelete = user
                            } label: {
                                Label(translations.get("commonDelete", fallback: "Delete"),
                                      systemImage: "trash")
                            }
                            Button {
                                mysqlCheckNewHost = user.host
                                mysqlCheckTarget = user
                            } label: {
                                Label(translations.get("databaseCheckPassword", fallback: "Check"),
                                      systemImage: "checkmark.shield")
                            }
                            .tint(.blue)
                            Button {
                                userPasswordDraft = ""
                                userForPassword = user
                            } label: {
                                Label(translations.get("databaseUserChangePassword", fallback: "Change Password"),
                                      systemImage: "key")
                            }
                            .tint(.orange)
                        }
                    }
                    Button {
                        newUsername = ""
                        newUserHost = "%"
                        newUserPassword = ""
                        showCreateUserSheet = true
                    } label: {
                        Label(translations.get("databaseUserCreateAction", fallback: "New User"),
                              systemImage: "person.badge.plus")
                    }
                } header: {
                    Text(translations.get("databaseUserListTitle", fallback: "Database Users"))
                }
            }

            if reference.scope == "postgresql" {
                postgresqlUsersSection
            }

            Section(translations.get("websitesDetailActionsTitle", fallback: "Quick actions")) {
                Button {
                    newPassword = ""
                    showPasswordSheet = true
                } label: {
                    Label(translations.get("databaseChangePasswordAction", fallback: "Change Password"),
                          systemImage: "key")
                }
                Button(role: .destructive) {
                    showDeleteConfirm = true
                } label: {
                    Label(translations.get("commonDelete", fallback: "Delete"),
                          systemImage: "trash")
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(reference.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                ModuleSwitcherMenu(current: .databases)
                Button {
                    fetchBaseInfo()
                    if reference.scope == "mysql" {
                        fetchUsers()
                    } else if reference.scope == "postgresql" {
                        Task { await v261Store.loadPostgresqlUsers(database: reference.lookupName) }
                    }
                } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(isLoading)
            }
        }
        .sheet(isPresented: $showPasswordSheet) {
            passwordSheet
        }
        .sheet(isPresented: $showCreateUserSheet) {
            createUserSheet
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
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { mysqlCheckTarget = nil }
            Button(translations.get("databaseCheckAction", fallback: "Check")) {
                guard let target = mysqlCheckTarget else { return }
                let newHost = mysqlCheckNewHost.trimmingCharacters(in: .whitespaces)
                mysqlCheckTarget = nil
                Task {
                    if let res = await v261Store.checkMysqlPassword(
                        database: reference.lookupName,
                        username: target.username,
                        host: target.host,
                        newHost: newHost.isEmpty ? target.host : newHost,
                        failureFallback: translations.get("commonOperationFailed", fallback: "Check failed")
                    ) {
                        passwordCheckMessage = res.hasConflicts
                            ? "Shared password users: \(res.users.joined(separator: ", "))"
                            : "No shared password conflicts found."
                    } else if let err = v261Store.errorMessage {
                        showToast(err)
                    }
                }
            }
        }
        .alert(
            pgPasswordSaveMode
                ? translations.get("databasePgSavePassword", fallback: "Save Password Only")
                : translations.get("databaseUserChangePassword", fallback: "Change Password"),
            isPresented: Binding(get: { pgPasswordTarget != nil }, set: { if !$0 { pgPasswordTarget = nil } })
        ) {
            SecureField(translations.get("databaseUserNewPasswordLabel", fallback: "New Password"), text: $pgPasswordDraft)
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { pgPasswordTarget = nil }
            Button(translations.get("commonSave", fallback: "Save")) {
                guard let user = pgPasswordTarget else { return }
                let pwd = pgPasswordDraft
                let saveOnly = pgPasswordSaveMode
                pgPasswordTarget = nil
                Task {
                    let ok = saveOnly
                        ? await v261Store.savePostgresqlPassword(
                            database: reference.lookupName,
                            username: user.username,
                            password: pwd,
                            failureFallback: translations.get("commonSaveFailed", fallback: "Save failed")
                        )
                        : await v261Store.updatePostgresqlPassword(
                            database: reference.lookupName,
                            username: user.username,
                            password: pwd,
                            failureFallback: translations.get("commonSaveFailed", fallback: "Save failed")
                        )
                    showToast(ok
                        ? translations.get("commonSaveSuccess", fallback: "Saved")
                        : (v261Store.errorMessage ?? translations.get("commonSaveFailed", fallback: "Save failed")))
                }
            }
        }
        .alert(
            translations.get("databasePgGrantTitle", fallback: "Grant Database"),
            isPresented: Binding(get: { pgGrantTarget != nil }, set: { if !$0 { pgGrantTarget = nil } })
        ) {
            TextField(translations.get("databaseNameLabel", fallback: "Database Name"), text: $pgGrantDbName)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { pgGrantTarget = nil }
            Button(translations.get("databasePgGrantAction", fallback: "Grant")) {
                guard let user = pgGrantTarget else { return }
                let dbName = pgGrantDbName.trimmingCharacters(in: .whitespaces)
                pgGrantTarget = nil
                guard !dbName.isEmpty else { return }
                Task {
                    let ok = await v261Store.grantPostgresqlUser(
                        database: reference.lookupName,
                        targetDatabase: dbName,
                        username: user.username,
                        failureFallback: translations.get("commonSaveFailed", fallback: "Grant failed")
                    )
                    showToast(ok
                        ? translations.get("commonSaveSuccess", fallback: "Saved")
                        : (v261Store.errorMessage ?? translations.get("commonSaveFailed", fallback: "Grant failed")))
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
                        database: reference.lookupName,
                        username: user.username,
                        failureFallback: translations.get("commonDeleteFailed", fallback: "Delete failed")
                    )
                    showToast(ok
                        ? translations.get("commonDeleted", fallback: "Deleted")
                        : (v261Store.errorMessage ?? translations.get("commonDeleteFailed", fallback: "Delete failed")))
                }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { pgUserToDelete = nil }
        } message: {
            Text(pgUserToDelete?.username ?? "")
        }
        .confirmationDialog(
            translations.get("deleteConfirmTitle", fallback: "Confirm Deletion"),
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button(translations.get("commonDelete", fallback: "Delete"), role: .destructive) {
                deleteDatabase()
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) {}
        } message: {
            Text(translations.get("deleteCannotUndoMessage", fallback: "This action cannot be undone."))
        }
        .confirmationDialog(
            userDeleteMessage,
            isPresented: Binding(
                get: { userToDelete != nil },
                set: { if !$0 { userToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button(translations.get("commonDelete", fallback: "Delete"), role: .destructive) {
                deleteUser()
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) {
                userToDelete = nil
            }
        }
        .alert(
            translations.get("databaseUserChangePassword", fallback: "Change Password"),
            isPresented: Binding(
                get: { userForPassword != nil },
                set: { if !$0 { userForPassword = nil } }
            )
        ) {
            SecureField(translations.get("databaseUserNewPasswordLabel", fallback: "New Password"),
                        text: $userPasswordDraft)
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) {
                userForPassword = nil
            }
            Button(translations.get("commonSave", fallback: "Save")) {
                changeUserPassword()
            }
        }
        .operationNotice(toastText)
        .onAppear {
            fetchBaseInfo()
            if reference.scope == "mysql" {
                fetchUsers()
            } else if reference.scope == "postgresql" {
                Task { await v261Store.loadPostgresqlUsers(database: reference.lookupName) }
            }
        }
    }

    private var postgresqlUsersSection: some View {
        Section(translations.get("databasePgUsersTitle", fallback: "PostgreSQL Users")) {
            if v261Store.isLoading && v261Store.pgUsers.isEmpty {
                ProgressView().controlSize(.small)
            } else if v261Store.pgUsers.isEmpty {
                Text(translations.get("databaseUserEmpty", fallback: "No users"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(v261Store.pgUsers) { user in
                    VStack(alignment: .leading, spacing: DesignTokens.spacingXs) {
                        HStack(spacing: DesignTokens.spacingSm) {
                            Text(user.username).font(.subheadline.weight(.medium))
                            if user.superUser {
                                StatusBadge(text: "SUPER", color: DesignTokens.semanticWarning)
                            }
                            if user.isProtected {
                                StatusBadge(text: "PROTECTED", color: DesignTokens.semanticInfo)
                            }
                            Spacer()
                        }
                        if !user.description.isEmpty {
                            Text(user.description).font(.caption).foregroundStyle(.secondary)
                        }
                        if !user.databases.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: DesignTokens.spacingXs) {
                                    ForEach(user.databases, id: \.self) { db in
                                        HStack(spacing: 4) {
                                            Text(db).font(.caption2)
                                            Button {
                                                Task {
                                                    let ok = await v261Store.revokePostgresqlUser(
                                                        database: reference.lookupName,
                                                        targetDatabase: db,
                                                        username: user.username,
                                                        failureFallback: translations.get("commonOperationFailed", fallback: "Revoke failed")
                                                    )
                                                    showToast(ok ? "Revoked \(db)" : (v261Store.errorMessage ?? "Revoke failed"))
                                                }
                                            } label: {
                                                Image(systemName: "xmark.circle.fill").font(.caption2)
                                            }
                                            .buttonStyle(.borderless)
                                            .accessibilityLabel("Revoke \(db) from \(user.username)")
                                        }
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(SemanticColors.surface)
                                        .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                        HStack(spacing: DesignTokens.spacingMd) {
                            Button("Grant") {
                                pgGrantDbName = reference.name
                                pgGrantTarget = user
                            }
                            .font(.caption)
                            .buttonStyle(.borderless)
                            Button("Check") {
                                Task {
                                    if let res = await v261Store.checkPostgresqlPassword(
                                        database: reference.lookupName,
                                        username: user.username,
                                        failureFallback: "Check failed"
                                    ) {
                                        passwordCheckMessage = res.hasConflicts
                                            ? "Shared password users: \(res.users.joined(separator: ", "))"
                                            : "No shared password conflicts found."
                                    } else if let err = v261Store.errorMessage {
                                        showToast(err)
                                    }
                                }
                            }
                            .font(.caption)
                            .buttonStyle(.borderless)
                            Button("Password") {
                                pgPasswordDraft = ""
                                pgPasswordSaveMode = false
                                pgPasswordTarget = user
                            }
                            .font(.caption)
                            .buttonStyle(.borderless)
                            Button("Save Pwd") {
                                pgPasswordDraft = user.password
                                pgPasswordSaveMode = true
                                pgPasswordTarget = user
                            }
                            .font(.caption)
                            .buttonStyle(.borderless)
                            Button("Edit") {
                                pgDescriptionDraft = user.description
                                pgSuperUserDraft = user.superUser
                                editingPgUser = user
                            }
                            .font(.caption)
                            .buttonStyle(.borderless)
                            if !user.isProtected {
                                Button("Delete", role: .destructive) {
                                    pgUserToDelete = user
                                }
                                .font(.caption)
                                .buttonStyle(.borderless)
                            }
                        }
                    }
                    .padding(.vertical, DesignTokens.spacingXs / 2)
                }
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
        }
    }

    private var createPgUserSheet: some View {
        NavigationStack {
            Form {
                TextField("Username", text: $pgUsernameDraft)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                SecureField("Password", text: $pgNewPasswordDraft)
                TextField("Description", text: $pgDescriptionDraft)
                Toggle("Super User", isOn: $pgSuperUserDraft)
            }
            .navigationTitle("New PostgreSQL User")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(translations.get("commonCancel", fallback: "Cancel")) { showCreatePgUserSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(translations.get("commonSave", fallback: "Save")) {
                        Task {
                            let ok = await v261Store.createPostgresqlUser(
                                database: reference.lookupName,
                                username: pgUsernameDraft.trimmingCharacters(in: .whitespaces),
                                password: pgNewPasswordDraft,
                                description: pgDescriptionDraft,
                                superUser: pgSuperUserDraft,
                                failureFallback: "Create failed"
                            )
                            if ok {
                                showCreatePgUserSheet = false
                                showToast(translations.get("commonSaveSuccess", fallback: "Saved"))
                            } else {
                                showToast(v261Store.errorMessage ?? "Create failed")
                            }
                        }
                    }
                    .disabled(pgUsernameDraft.trimmingCharacters(in: .whitespaces).isEmpty || pgNewPasswordDraft.isEmpty)
                }
            }
        }
    }

    private func editPgUserSheet(_ user: PostgresqlUserRow) -> some View {
        NavigationStack {
            Form {
                LabeledContent("Username", value: user.username)
                TextField("Description", text: $pgDescriptionDraft)
                Toggle("Super User", isOn: $pgSuperUserDraft)
            }
            .navigationTitle("Edit PostgreSQL User")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(translations.get("commonCancel", fallback: "Cancel")) { editingPgUser = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(translations.get("commonSave", fallback: "Save")) {
                        Task {
                            let ok = await v261Store.updatePostgresqlUser(
                                database: reference.lookupName,
                                username: user.username,
                                description: pgDescriptionDraft,
                                superUser: pgSuperUserDraft,
                                failureFallback: "Update failed"
                            )
                            if ok {
                                editingPgUser = nil
                                showToast(translations.get("commonSaveSuccess", fallback: "Saved"))
                            } else {
                                showToast(v261Store.errorMessage ?? "Update failed")
                            }
                        }
                    }
                }
            }
        }
    }

    private var createUserSheet: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(translations.get("databaseUsernameLabel", fallback: "Username"),
                              text: $newUsername)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField(translations.get("databaseUserHostLabel", fallback: "Host"),
                              text: $newUserHost)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField(translations.get("databasePasswordLabel", fallback: "Password"),
                                text: $newUserPassword)
                }
            }
            .navigationTitle(translations.get("databaseUserCreateAction", fallback: "New User"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(translations.get("commonCancel", fallback: "Cancel")) {
                        showCreateUserSheet = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(translations.get("commonSave", fallback: "Save")) {
                        createUser()
                    }
                    .disabled(newUsername.trimmingCharacters(in: .whitespaces).isEmpty
                              || newUserHost.trimmingCharacters(in: .whitespaces).isEmpty
                              || newUserPassword.isEmpty)
                }
            }
        }
    }

    private var passwordSheet: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField(translations.get("databasePasswordLabel", fallback: "Password"),
                                text: $newPassword)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } footer: {
                    Text(translations.get("databaseChangePasswordHint",
                                          fallback: "The database password is updated immediately."))
                        .font(.footnote)
                }
            }
            .navigationTitle(translations.get("databaseChangePasswordAction", fallback: "Change Password"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(translations.get("commonCancel", fallback: "Cancel")) {
                        showPasswordSheet = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(translations.get("commonSave", fallback: "Save")) {
                        submitPassword()
                    }
                    .disabled(newPassword.isEmpty)
                }
            }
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

    private func fetchBaseInfo() {
        isLoading = true
        ChannelManager.shared.invokeDataMethod(
            "getDatabaseBaseInfo",
            arguments: ["type": reference.scope, "name": reference.name]
        ) { result in
            DispatchQueue.main.async {
                isLoading = false
                if let dict = result as? [String: Any] {
                    baseInfo = dict
                }
            }
        }
    }

    private func fetchUsers() {
        guard !isLoadingUsers else { return }
        isLoadingUsers = true
        ChannelManager.shared.invokeDataMethod(
            "getDatabaseUsers",
            arguments: ["database": reference.lookupName]
        ) { result in
            DispatchQueue.main.async {
                isLoadingUsers = false
                guard let items = result as? [[String: Any]] else { return }
                users = items.compactMap { item in
                    guard let username = item["username"] as? String, !username.isEmpty else { return nil }
                    return DatabaseUserRow(
                        username: username,
                        host: item["host"] as? String ?? "%",
                        description: item["description"] as? String ?? ""
                    )
                }
            }
        }
    }

    private var userDeleteMessage: String {
        let template = translations.get("databaseUserDeleteConfirm", fallback: "Delete user {name}?")
        return template.replacingOccurrences(of: "{name}", with: userToDelete?.username ?? "")
    }

    private func createUser() {
        let username = newUsername.trimmingCharacters(in: .whitespaces)
        let host = newUserHost.trimmingCharacters(in: .whitespaces)
        guard !username.isEmpty, !host.isEmpty, !newUserPassword.isEmpty else { return }
        ChannelManager.shared.invokeDataMethod(
            "createDatabaseUser",
            arguments: [
                "database": reference.lookupName,
                "username": username,
                "host": host,
                "password": newUserPassword,
                "description": "",
            ]
        ) { result in
            DispatchQueue.main.async {
                let success = (result as? [String: Any])?["success"] as? Bool ?? false
                showCreateUserSheet = false
                showToast(success
                    ? translations.get("commonSaveSuccess", fallback: "Saved")
                    : translations.get("commonSaveFailed", fallback: "Save failed"))
                fetchUsers()
            }
        }
    }

    private func deleteUser() {
        guard let user = userToDelete else { return }
        userToDelete = nil
        ChannelManager.shared.invokeDataMethod(
            "deleteDatabaseUser",
            arguments: [
                "database": reference.lookupName,
                "username": user.username,
                "host": user.host,
            ]
        ) { result in
            DispatchQueue.main.async {
                let success = (result as? [String: Any])?["success"] as? Bool ?? false
                showToast(success
                    ? translations.get("commonDeleted", fallback: "Deleted")
                    : translations.get("commonDeleteFailed", fallback: "Delete failed"))
                fetchUsers()
            }
        }
    }

    private func changeUserPassword() {
        guard let user = userForPassword, !userPasswordDraft.isEmpty else { return }
        let password = userPasswordDraft
        userForPassword = nil
        ChannelManager.shared.invokeDataMethod(
            "updateDatabaseUserPassword",
            arguments: [
                "database": reference.lookupName,
                "username": user.username,
                "host": user.host,
                "password": password,
            ]
        ) { result in
            DispatchQueue.main.async {
                let success = (result as? [String: Any])?["success"] as? Bool ?? false
                showToast(success
                    ? translations.get("commonSaveSuccess", fallback: "Saved")
                    : translations.get("commonSaveFailed", fallback: "Save failed"))
            }
        }
    }

    private func submitPassword() {
        guard !newPassword.isEmpty else { return }
        ChannelManager.shared.invokeDataMethod(
            "changeDatabasePassword",
            arguments: [
                "scope": reference.scope,
                "name": reference.name,
                "lookupName": reference.lookupName,
                "engine": reference.engine,
                "source": reference.source,
                "id": reference.id ?? 0,
                "password": newPassword,
            ]
        ) { result in
            DispatchQueue.main.async {
                let success = (result as? [String: Any])?["success"] as? Bool ?? false
                showPasswordSheet = false
                showToast(success
                    ? translations.get("commonSaveSuccess", fallback: "Saved")
                    : translations.get("commonSaveFailed", fallback: "Save failed"))
            }
        }
    }

    private func deleteDatabase() {
        guard let id = reference.id else {
            showToast(translations.get("commonDeleteFailed", fallback: "Delete failed"))
            return
        }
        ChannelManager.shared.invokeDataMethod(
            "deleteDatabase",
            arguments: ["id": id]
        ) { result in
            DispatchQueue.main.async {
                let success = (result as? [String: Any])?["success"] as? Bool ?? false
                if success {
                    dismiss()
                } else {
                    showToast(translations.get("commonDeleteFailed", fallback: "Delete failed"))
                }
            }
        }
    }

    private func showToast(_ text: String) {
        toastText = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            if toastText == text {
                toastText = nil
            }
        }
    }
}
