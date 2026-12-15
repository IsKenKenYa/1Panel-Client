import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// 交互组件的最小触控目标边长，单位为逻辑像素。
const double kMinimumTappableLogicalSize = 48.0;

/// 违规描述前缀：可点击节点缺少语义标签。
const String kUnlabeledViolationKind = '可点击节点缺少语义标签';

/// 违规描述前缀：可点击节点触控目标过小。
const String kSmallTapTargetViolationKind = '可点击节点触控目标过小';

/// 遍历当前渲染结果的语义树，收集可点击节点的无障碍违规描述。
///
/// 判定标准：
/// - 语义标签：可点击节点的 `label` 与 `tooltip` 都为空时记为违规。
///   `tooltip` 会被读屏播报，可充当可访问名称，判定与 flutter_test 的
///   `labeledTapTargetGuideline` 一致；[allowUnlabeledTooltips] 里列出的 tooltip
///   文本不参与名称判定，用于指定「只给指针设备悬停看、不能当作可访问名称」的 tooltip。
/// - 触控目标：可点击节点的逻辑尺寸任一边小于 [kMinimumTappableLogicalSize] 时记为违规；
///   贴住视口边缘或滚动容器边缘、被裁掉一部分的节点不做尺寸判定。
///
/// 遍历方式与 flutter_test 的 `MinimumTapTargetGuideline` 相同：从 `RenderView`
/// 的语义树根节点递归，跳过已合并进父节点的子节点，尺寸取节点 `rect` 叠加各级
/// `transform` 后的绘制边界，再除以设备像素比换算成逻辑像素。
///
/// 调用方需要先 `pumpWidget` 完成一帧；函数内部会开启无障碍支持并补一帧，
/// 以便读取与当前渲染结果一致的语义树。
Future<List<String>> collectTappableA11yViolations(
  WidgetTester tester, {
  Set<String> allowUnlabeledTooltips = const <String>{},
}) async {
  final SemanticsHandle handle = tester.ensureSemantics();
  final violations = <String>[];
  try {
    await tester.pump();
    for (final RenderView view in tester.binding.renderViews) {
      final viewport = Offset.zero & view.flutterView.physicalSize;
      for (final SemanticsNode node in _collectTappableNodes(view)) {
        _checkNode(
          node,
          viewport: viewport,
          devicePixelRatio: view.flutterView.devicePixelRatio,
          violations: violations,
          allowUnlabeledTooltips: allowUnlabeledTooltips,
        );
      }
    }
  } finally {
    handle.dispose();
  }
  return violations;
}

/// 收集当前语义树里的可点击节点。
///
/// 用例可以据此断言遍历确实覆盖到了页面上的交互组件，避免违规列表为空时形成
/// 「没找到节点」的假通过。返回的节点是当前帧的语义快照，适合立即读取名称与尺寸。
Future<List<SemanticsNode>> collectTappableNodes(WidgetTester tester) async {
  final SemanticsHandle handle = tester.ensureSemantics();
  try {
    await tester.pump();
    return [
      for (final RenderView view in tester.binding.renderViews)
        ..._collectTappableNodes(view),
    ];
  } finally {
    handle.dispose();
  }
}

/// 深度优先收集一个视图内参与点击交互且未被合并的语义节点。
List<SemanticsNode> _collectTappableNodes(RenderView view) {
  final root = view.owner?.semanticsOwner?.rootSemanticsNode;
  if (root == null) {
    return const <SemanticsNode>[];
  }
  final nodes = <SemanticsNode>[];
  void walk(SemanticsNode node) {
    node.visitChildren((SemanticsNode child) {
      walk(child);
      return true;
    });
    if (node.isMergedIntoParent || node.isInvisible) {
      return;
    }
    final SemanticsData data = node.getSemanticsData();
    if (!_isTappable(data) || data.flagsCollection.isHidden) {
      return;
    }
    nodes.add(node);
  }

  walk(root);
  return nodes;
}

void _checkNode(
  SemanticsNode node, {
  required Rect viewport,
  required double devicePixelRatio,
  required List<String> violations,
  required Set<String> allowUnlabeledTooltips,
}) {
  final SemanticsData data = node.getSemanticsData();
  final String label = data.label.trim();
  final String tooltip = data.tooltip.trim();
  final bool tooltipIsName =
      tooltip.isNotEmpty && !allowUnlabeledTooltips.contains(tooltip);
  if (label.isEmpty && !tooltipIsName) {
    violations.add(
      '$kUnlabeledViolationKind：label 与 tooltip 均为空 '
      '（node #${node.id}，rect=${_formatRect(data.rect)}）',
    );
  }

  // 链接的命中区不适用最小尺寸规则（WCAG 2.1 目标尺寸例外）。
  if (data.flagsCollection.isLink) {
    return;
  }

  final (Rect paintBounds, bool clipped) = _paintBounds(node, viewport);
  if (clipped) {
    return;
  }
  final Size logicalSize = paintBounds.size / devicePixelRatio;
  if (logicalSize.width <
          kMinimumTappableLogicalSize - precisionErrorTolerance ||
      logicalSize.height <
          kMinimumTappableLogicalSize - precisionErrorTolerance) {
    violations.add(
      '$kSmallTapTargetViolationKind：实测 ${_formatSize(logicalSize)} 逻辑像素，'
      '小于 ${kMinimumTappableLogicalSize.toStringAsFixed(0)}x'
      '${kMinimumTappableLogicalSize.toStringAsFixed(0)} '
      '（node #${node.id}，label="$label"，tooltip="$tooltip"，'
      'rect=${_formatRect(data.rect)}）',
    );
  }
}

/// 判断节点是否参与点击交互。
bool _isTappable(SemanticsData data) {
  return data.flagsCollection.isButton ||
      data.hasAction(SemanticsAction.tap) ||
      data.hasAction(SemanticsAction.longPress);
}

/// 把节点 `rect` 逐级叠加祖先 `transform`，换算到视口坐标系。
///
/// 返回的第二项表示节点被视口或滚动容器裁掉了一部分，此时尺寸不可靠。
(Rect, bool) _paintBounds(SemanticsNode node, Rect viewport) {
  var paintBounds = node.rect;
  SemanticsNode? current = node;
  while (current != null) {
    final Matrix4? transform = current.transform;
    if (transform != null) {
      paintBounds = MatrixUtils.transformRect(transform, paintBounds);
    }
    if (current.flagsCollection.hasImplicitScrolling &&
        _isAtBoundary(paintBounds, current.rect)) {
      return (paintBounds, true);
    }
    current = current.parent;
  }
  return (paintBounds, _isAtBoundary(paintBounds, viewport));
}

/// 判断 [child] 是否贴住 [parent] 的任意一边。
bool _isAtBoundary(Rect child, Rect parent) {
  const double gap = 0.001;
  if (child.left - parent.left > gap &&
      parent.right - child.right > gap &&
      child.top - parent.top > gap &&
      parent.bottom - child.bottom > gap) {
    return false;
  }
  return true;
}

String _formatSize(Size size) {
  return '${size.width.toStringAsFixed(1)}x${size.height.toStringAsFixed(1)}';
}

String _formatRect(Rect rect) {
  return 'Rect.fromLTWH(${rect.left.toStringAsFixed(1)}, '
      '${rect.top.toStringAsFixed(1)}, ${rect.width.toStringAsFixed(1)}, '
      '${rect.height.toStringAsFixed(1)})';
}
