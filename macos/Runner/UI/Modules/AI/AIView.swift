import SwiftUI
import AppleSharedUI

struct AIView: View {
    @StateObject private var viewModel = AIViewModel()
    @StateObject private var capabilities = V261CapabilitiesStore(channel: MacOSDataChannel(channelManager: .shared))
    @EnvironmentObject var theme: ThemeManager
    @EnvironmentObject var translations: TranslationsManager

    @State private var tab = "models"
    @State private var agentsReloadToken = 0
    @State private var modelToDelete: AIModel?
    @State private var showDeleteConfirm = false
    @State private var editingModel: AIModel?
    @State private var descriptionDraft = ""
    @State private var editingModelsAccount: MacAIAccountRow?
    @State private var accountModelsDraft: [AiAccountModelEntry] = [AiAccountModelEntry()]
    @State private var verifyModelDraft = ""
    @State private var notice: String?

    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: $tab) {
                Text(translations.get("hostAiTabModels", fallback: "Local Models")).tag("models")
                Text(translations.get("hostAiTabAccounts", fallback: "Accounts")).tag("accounts")
                Text(translations.get("hostAiTabAgents", fallback: "Agents")).tag("agents")
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 420)
            .padding(DesignTokens.spacingSm)

            if tab == "accounts" {
                accountsList
            } else if tab == "agents" {
                AppleSharedUI.AiAgentsWorkspaceView(
                    channel: MacOSDataChannel(channelManager: .shared)
                )
                .environment(\.translationsProvider, translations)
                .id(agentsReloadToken)
            } else if viewModel.isLoading && viewModel.models.isEmpty {
                LoadingView()
            } else if viewModel.models.isEmpty {
                EmptyStateView(
                    icon: "cpu.fill",
                    message: translations.get("aiModelsEmptyTitle", fallback: "No AI models found")
                )
            } else {
                List {
                    ForEach(viewModel.models) { model in
                        row(model)
                    }
                }
                .listStyle(.inset)
            }
        }
        .navigationTitle(translations.get("serverModuleAi", fallback: "AI"))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                if tab == "agents" {
                    Button {
                        agentsReloadToken += 1
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .help(translations.get("commonRefresh", fallback: "Refresh"))
                } else if viewModel.isProcessing {
                    ProgressView().scaleEffect(0.6)
                } else {
                    Button {
                        if tab == "accounts" { viewModel.fetchAccounts() }
                        else { viewModel.fetchModels() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .help(translations.get("commonRefresh", fallback: "Refresh"))
                }
            }
        }
        .confirmationDialog(
            translations.get("deleteConfirmTitle", fallback: "Delete model \"\(modelToDelete?.name ?? "")\"?"),
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button(translations.get("commonDelete", fallback: "Delete"), role: .destructive) {
                if let m = modelToDelete { Task { await viewModel.deleteModel(id: m.originalId) } }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) {}
        } message: {
            Text(translations.get("deleteCannotUndoMessage", fallback: "The model weights will be permanently deleted."))
        }
        .alert(translations.get("commonError", fallback: "Error"), isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button(translations.get("commonOk", fallback: "OK"), role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .sheet(item: $editingModel) { model in
            VStack(alignment: .leading, spacing: DesignTokens.spacingMd) {
                Text("Edit Description — \(model.name)").font(.headline)
                TextEditor(text: $descriptionDraft)
                    .frame(minHeight: 110)
                    .border(SemanticColors.border)
                HStack {
                    Text("\(descriptionDraft.count)/\(V261CapabilitiesStore.maxOllamaDescriptionLength)")
                        .font(.caption)
                        .foregroundStyle(
                            descriptionDraft.count > V261CapabilitiesStore.maxOllamaDescriptionLength
                                ? DesignTokens.semanticDanger
                                : Color.secondary
                        )
                    Spacer()
                    Button(translations.get("commonCancel", fallback: "Cancel")) { editingModel = nil }
                    Button(translations.get("commonSave", fallback: "Save")) {
                        guard let modelId = Int(model.originalId) else { return }
                        Task {
                            let ok = await capabilities.updateOllamaModelDescription(
                                id: modelId,
                                description: descriptionDraft,
                                failureFallback: "Save failed"
                            )
                            if ok {
                                editingModel = nil
                                viewModel.fetchModels()
                                $notice.showOperationNotice("Saved")
                            } else {
                                viewModel.errorMessage = capabilities.errorMessage
                            }
                        }
                    }
                    .keyboardShortcut(.defaultAction)
                    .disabled(
                        capabilities.isWorking
                            || descriptionDraft.count > V261CapabilitiesStore.maxOllamaDescriptionLength
                    )
                }
            }
            .padding(DesignTokens.spacingLg)
            .frame(width: 440)
        }
        .sheet(item: $editingModelsAccount) { account in
            VStack(alignment: .leading, spacing: DesignTokens.spacingMd) {
                Text("Edit Models — \(account.name)").font(.headline)
                ScrollView {
                    VStack(spacing: DesignTokens.spacingMd) {
                        ForEach($accountModelsDraft) { $entry in
                            Form {
                                TextField("Model ID", text: $entry.id)
                                TextField("Display Name", text: $entry.name)
                                TextField("Context Window", text: $entry.contextWindow)
                                TextField("Max Tokens", text: $entry.maxTokens)
                                Toggle("Reasoning", isOn: $entry.reasoning)
                            }
                            .formStyle(.grouped)
                        }
                        Button {
                            accountModelsDraft.append(AiAccountModelEntry())
                        } label: {
                            Label("Add Model", systemImage: "plus.circle")
                        }
                        TextField("Verify Model ID (optional)", text: $verifyModelDraft)
                            .textFieldStyle(.roundedBorder)
                    }
                }
                .frame(maxHeight: 340)
                HStack {
                    Spacer()
                    Button(translations.get("commonCancel", fallback: "Cancel")) { editingModelsAccount = nil }
                    Button(translations.get("commonSave", fallback: "Save")) {
                        Task {
                            let ok = await capabilities.updateAiAccountModels(
                                accountId: account.id,
                                models: accountModelsDraft,
                                verifyModel: verifyModelDraft,
                                failureFallback: "Save failed"
                            )
                            if ok {
                                editingModelsAccount = nil
                                $notice.showOperationNotice("Saved")
                                viewModel.fetchAccounts()
                            } else {
                                viewModel.errorMessage = capabilities.errorMessage
                            }
                        }
                    }
                    .keyboardShortcut(.defaultAction)
                    .disabled(
                        capabilities.isWorking
                            || accountModelsDraft.allSatisfy { $0.id.trimmingCharacters(in: .whitespaces).isEmpty }
                    )
                }
            }
            .padding(DesignTokens.spacingLg)
            .frame(width: 480)
        }
        .operationNotice(notice)
        .task {
            viewModel.fetchModels()
            viewModel.fetchAccounts()
        }
    }

    @ViewBuilder
    private var accountsList: some View {
        if viewModel.isLoading && viewModel.accounts.isEmpty {
            LoadingView()
        } else if viewModel.accounts.isEmpty {
            EmptyStateView(icon: "person.badge.key", message: translations.get("hostAiAccountsEmpty", fallback: "No accounts"))
        } else {
            List(viewModel.accounts) { account in
                ModuleRow(
                    icon: "person.badge.key",
                    iconColor: .purple,
                    title: account.name,
                    subtitle: [account.providerName, account.apiType, account.baseUrl].filter { !$0.isEmpty }.joined(separator: " · "),
                    badge: (account.verified ? "Enabled" : "Disabled", account.verified ? DesignTokens.semanticSuccess : SemanticColors.neutral)
                ) {
                    Button {
                        accountModelsDraft = [AiAccountModelEntry()]
                        verifyModelDraft = ""
                        editingModelsAccount = account
                    } label: {
                        Label("Models", systemImage: "slider.horizontal.3")
                    }
                    .buttonStyle(.borderless)
                }
            }
            .listStyle(.inset)
        }
    }

    private func row(_ model: AIModel) -> some View {
        ModuleRow(
            icon: "cpu.fill",
            iconColor: .purple,
            title: model.name,
            subtitle: [model.size, model.modified, model.description]
                .filter { !$0.isEmpty }
                .joined(separator: " · ")
        ) {
            RowActionsMenu {
                Button {
                    editingModel = model
                    descriptionDraft = model.description
                } label: {
                    Label("Edit Description", systemImage: "pencil")
                }
                Divider()
                Button(role: .destructive) {
                    modelToDelete = model
                    showDeleteConfirm = true
                } label: {
                    Label(translations.get("commonDelete", fallback: "Delete"),
                          systemImage: "trash")
                }
            }
            .disabled(viewModel.isProcessing)
        }
        .contextMenu {
            Button {
                editingModel = model
                descriptionDraft = model.description
            } label: {
                Label("Edit Description", systemImage: "pencil")
            }
            Divider()
            Button(role: .destructive) {
                modelToDelete = model
                showDeleteConfirm = true
            } label: {
                Label(translations.get("commonDelete", fallback: "Delete"),
                      systemImage: "trash")
            }
        }
    }
}
