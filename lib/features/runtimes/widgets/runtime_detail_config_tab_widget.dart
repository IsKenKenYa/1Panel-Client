import 'package:flutter/material.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/data/models/runtime_models.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

class RuntimeDetailConfigTabWidget extends StatelessWidget {
  const RuntimeDetailConfigTabWidget({
    super.key,
    required this.runtime,
  });

  final RuntimeInfo runtime;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final params = runtime.params ?? const <String, dynamic>{};
    return ListView(
      padding: AppDesignTokens.cardPadding,
      children: <Widget>[
        SectionCard(
          padding: AppDesignTokens.cardPadding,
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if ((runtime.image ?? '').isNotEmpty)
                  _buildConfigLine(
                    context,
                    '${l10n.runtimeFieldImage}: ${runtime.image}',
                  ),
                if ((runtime.codeDir ?? '').isNotEmpty)
                  _buildConfigLine(
                    context,
                    '${l10n.runtimeFieldCodeDir}: ${runtime.codeDir}',
                  ),
                if ((runtime.path ?? '').isNotEmpty)
                  _buildConfigLine(
                    context,
                    '${l10n.runtimeFieldPath}: ${runtime.path}',
                  ),
                if ((runtime.source ?? '').isNotEmpty)
                  _buildConfigLine(
                    context,
                    '${l10n.runtimeFieldSource}: ${runtime.source}',
                  ),
                if ((runtime.port ?? '').isNotEmpty)
                  _buildConfigLine(
                    context,
                    '${l10n.runtimeFieldExternalPort}: ${runtime.port}',
                  ),
                if ((runtime.container ?? '').isNotEmpty)
                  _buildConfigLine(
                    context,
                    '${l10n.runtimeFieldContainerName}: ${runtime.container}',
                  ),
                if ((runtime.containerStatus ?? '').isNotEmpty)
                  _buildConfigLine(
                    context,
                    '${l10n.runtimeFieldContainerStatus}: ${runtime.containerStatus}',
                  ),
                if (params.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  Text(
                    l10n.runtimeFieldParams,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ...params.entries.map(
                    (entry) => _buildConfigLine(
                      context,
                      '${entry.key}: ${entry.value}',
                    ),
                  ),
                ],
              ],
            ),
        ),
      ],
    );
  }

  Widget _buildConfigLine(BuildContext context, String value) {
    return Text(
      value,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodyMedium,
    );
  }
}
