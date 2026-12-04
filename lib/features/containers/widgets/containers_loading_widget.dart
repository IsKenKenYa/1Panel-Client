import 'package:flutter/material.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/features/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

class ContainersLoadingView extends StatelessWidget {
  const ContainersLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    final spec = AdaptiveLayoutSpec.of(context);
    return AdaptiveWidthContainer(
      maxWidth: spec.contentMaxWidth,
      child: AppSkeletonList(
        itemCount: 4,
        linesPerCard: 3,
        padding: spec.pagePadding + shellListBottomPadding(context),
      ),
    );
  }
}
