import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/ai_models.dart';
import 'package:onepanel_client/features/ai/providers/ai_provider.dart';
import 'package:onepanel_client/features/ai/widgets/ai_domain_tab_actions.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

class AIDomainTabWidget extends StatefulWidget {
  const AIDomainTabWidget({super.key});

  @override
  State<AIDomainTabWidget> createState() => _AIDomainTabWidgetState();
}

class _AIDomainTabWidgetState extends State<AIDomainTabWidget> {
  final _formKey = GlobalKey<FormState>();
  final _appInstallIdController = TextEditingController();
  final _domainController = TextEditingController();
  final _ipListController = TextEditingController();
  final _sslIdController = TextEditingController();
  final _websiteIdController = TextEditingController();

  @override
  void dispose() {
    _appInstallIdController.dispose();
    _domainController.dispose();
    _ipListController.dispose();
    _sslIdController.dispose();
    _websiteIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    final bottomPad = shellListBottomPadding(context);

    return Selector<AIProvider, (bool, OllamaBindDomainRes?)>(
      selector: (_, p) => (p.isLoading, p.bindDomainInfo),
      builder: (context, slice, _) {
        final provider = context.read<AIProvider>();
        return Form(
          key: _formKey,
          child: ListView(
            padding: spec.pagePadding + bottomPad,
            children: [
              AdaptiveWidthContainer(
                maxWidth: spec.contentMaxWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionCard(
                      title: l10n.aiTabDomain,
                      description: l10n.aiDomainHint,
                      padding: AppDesignTokens.cardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _appInstallIdController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: l10n.aiAppInstallIdLabel,
                            ),
                            validator: (value) {
                              final parsed =
                                  AIDomainTabActions.parseInt(value ?? '');
                              if (parsed == null || parsed <= 0) {
                                return l10n.aiAppInstallIdRequired;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppDesignTokens.spacingMd),
                          TextFormField(
                            controller: _domainController,
                            decoration: InputDecoration(
                              labelText: l10n.websitesDomainLabel,
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return l10n.websitesDomainValidationRequired;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppDesignTokens.spacingMd),
                          TextFormField(
                            controller: _ipListController,
                            maxLines: 3,
                            decoration: InputDecoration(
                              labelText: l10n.aiIpAllowListLabel,
                            ),
                          ),
                          const SizedBox(height: AppDesignTokens.spacingMd),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _sslIdController,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    labelText: l10n.aiSslIdOptionalLabel,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppDesignTokens.spacingMd),
                              Expanded(
                                child: TextFormField(
                                  controller: _websiteIdController,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    labelText: l10n.aiWebsiteIdOptionalLabel,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppDesignTokens.spacingLg),
                          Wrap(
                            spacing: AppDesignTokens.spacingSm,
                            runSpacing: AppDesignTokens.spacingSm,
                            alignment: WrapAlignment.end,
                            children: [
                              OutlinedButton.icon(
                                onPressed: provider.isLoading
                                    ? null
                                    : () => AIDomainTabActions.loadDomainBinding(
                                          context,
                                          appInstallIdController:
                                              _appInstallIdController,
                                          domainController: _domainController,
                                          ipListController: _ipListController,
                                          sslIdController: _sslIdController,
                                          websiteIdController:
                                              _websiteIdController,
                                        ),
                                icon: const Icon(Icons.download_outlined),
                                label: Text(l10n.aiLoadBinding),
                              ),
                              OutlinedButton.icon(
                                onPressed: provider.isLoading
                                    ? null
                                    : () => AIDomainTabActions.submitDomainUpdate(
                                          context,
                                          formKey: _formKey,
                                          appInstallIdController:
                                              _appInstallIdController,
                                          domainController: _domainController,
                                          ipListController: _ipListController,
                                          sslIdController: _sslIdController,
                                          websiteIdController:
                                              _websiteIdController,
                                        ),
                                icon: const Icon(Icons.edit_outlined),
                                label: Text(l10n.commonEdit),
                              ),
                              FilledButton.icon(
                                onPressed: provider.isLoading
                                    ? null
                                    : () => AIDomainTabActions.submitDomainBinding(
                                          context,
                                          formKey: _formKey,
                                          appInstallIdController:
                                              _appInstallIdController,
                                          domainController: _domainController,
                                          ipListController: _ipListController,
                                          sslIdController: _sslIdController,
                                          websiteIdController:
                                              _websiteIdController,
                                        ),
                                icon: const Icon(Icons.save_outlined),
                                label: Text(l10n.aiBindDomain),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (provider.bindDomainInfo != null) ...[
                      const SizedBox(height: AppDesignTokens.spacingLg),
                      SectionPropertyList(
                        title: l10n.aiCurrentBinding,
                        properties: [
                          SectionProperty(
                            label: l10n.websitesDomainLabel,
                            value: provider.bindDomainInfo?.domain ?? '-',
                          ),
                          SectionProperty(
                            label: l10n.aiConnUrl,
                            value: provider.bindDomainInfo?.connUrl ?? '-',
                          ),
                          SectionProperty(
                            label: l10n.aiIpAllowListLabel,
                            value: (provider.bindDomainInfo?.allowIPs ??
                                    const <String>[])
                                .join(', '),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
