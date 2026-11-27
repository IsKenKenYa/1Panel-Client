import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/data/panels/dpanel_adapter.dart';

/// 第三方受支持面板的识别图标，仅用于兼容连接类型区分标识。
class PanelBrandIcon extends StatelessWidget {
  const PanelBrandIcon({
    super.key,
    required this.panelType,
    this.size = 22,
    this.color,
  });

  final String panelType;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fallbackColor = color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    if (panelType == ApiConfig.onePanelType) {
      return SvgPicture.asset(
        'assets/branding/panels/1panel.svg',
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(fallbackColor, BlendMode.srcIn),
        placeholderBuilder: (_) => Icon(
          Icons.dns_outlined,
          size: size,
          color: fallbackColor,
        ),
      );
    }
    if (panelType == DPanelAdapter.panelTypeId) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.22),
        child: Image.asset(
          'assets/branding/panels/dpanel.png',
          width: size,
          height: size,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => Icon(
            Icons.view_in_ar_rounded,
            size: size,
            color: fallbackColor,
          ),
        ),
      );
    }
    return Icon(Icons.dns_outlined, size: size, color: fallbackColor);
  }
}
