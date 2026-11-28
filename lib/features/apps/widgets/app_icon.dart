import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/cache/app_icon_cache.dart';
import '../../../data/models/app_models.dart';
import '../app_service.dart';

class AppIcon extends StatefulWidget {
  final AppItem? app;
  final int? appId;
  final String? appKey;
  final String? iconUrl;
  final double size;

  const AppIcon({
    super.key,
    this.app,
    this.appId,
    this.appKey,
    this.iconUrl,
    this.size = 40,
  });

  @override
  State<AppIcon> createState() => _AppIconState();
}

class _AppIconState extends State<AppIcon> with AutomaticKeepAliveClientMixin {
  static const int _maxMemoryEntries = 200;
  static final Map<String, Uint8List> _cache = {};
  Uint8List? _iconBytes;

  static void _putMemoryCache(String cacheKey, Uint8List bytes) {
    if (_cache.length >= _maxMemoryEntries && !_cache.containsKey(cacheKey)) {
      _cache.remove(_cache.keys.first);
    }
    _cache[cacheKey] = bytes;
  }

  @override
  void initState() {
    super.initState();
    _loadIcon();
  }

  @override
  void didUpdateWidget(covariant AppIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_getKey(oldWidget) != _getKey(widget) ||
        _getId(oldWidget) != _getId(widget)) {
      _loadIcon();
    }
  }

  String? _getKey(AppIcon widget) => widget.app?.key ?? widget.appKey;
  String? _getId(AppIcon widget) =>
      widget.app?.id?.toString() ?? widget.appId?.toString();

  Future<void> _loadIcon() async {
    final key = _getKey(widget);
    final id = _getId(widget);

    if (key == null && id == null) {
      return;
    }

    if (widget.iconUrl != null && widget.iconUrl!.isNotEmpty) {
      if (widget.iconUrl!.startsWith('http://') ||
          widget.iconUrl!.startsWith('https://')) {
        return; // Handled by Image.network directly in build
      }
    }

    if (key != null && _cache.containsKey(key)) {
      setState(() => _iconBytes = _cache[key]);
      return;
    }

    if (id != null && _cache.containsKey(id)) {
      setState(() => _iconBytes = _cache[id]);
      return;
    }

    final diskKey = key ?? id;
    if (!kIsWeb && diskKey != null) {
      final cachedBytes = await AppIconCache.readBytes(diskKey);
      if (cachedBytes != null && cachedBytes.isNotEmpty) {
        if (key != null) _putMemoryCache(key, cachedBytes);
        if (id != null) _putMemoryCache(id, cachedBytes);
        if (mounted) {
          setState(() => _iconBytes = cachedBytes);
        }
        return;
      }
    }

    if (!mounted) return;
    try {
      final appService = context.read<AppService>();
      Uint8List? bytes;

      try {
        if (key != null) {
          final response = await appService.getAppIcon(key);
          if (response.data != null && response.data!.isNotEmpty) {
            bytes = Uint8List.fromList(response.data!);
          }
        }
      } catch (_) {}

      try {
        if ((bytes == null || bytes.isEmpty) && id != null) {
          final response = await appService.getAppIcon(id);
          if (response.data != null && response.data!.isNotEmpty) {
            bytes = Uint8List.fromList(response.data!);
          }
        }
      } catch (_) {}

      if (bytes != null && bytes.isNotEmpty) {
        if (key != null) _putMemoryCache(key, bytes);
        if (id != null) _putMemoryCache(id, bytes);
        if (!kIsWeb && diskKey != null) {
          AppIconCache.write(diskKey, bytes);
        }
        if (mounted) {
          setState(() => _iconBytes = bytes);
        }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin

    if (widget.iconUrl != null && widget.iconUrl!.isNotEmpty) {
      if (widget.iconUrl!.startsWith('http://') ||
          widget.iconUrl!.startsWith('https://')) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            widget.iconUrl!,
            width: widget.size,
            height: widget.size,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => _buildDefaultIcon(),
          ),
        );
      }
    }

    if (_iconBytes != null) {
      return ClipRRect(
        borderRadius:
            BorderRadius.circular(8), // Optional: rounded corners for icon
        child: Image.memory(
          _iconBytes!,
          width: widget.size,
          height: widget.size,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => _buildDefaultIcon(),
        ),
      );
    }

    return _buildDefaultIcon();
  }

  Widget _buildDefaultIcon() {
    final name = widget.app?.name ?? widget.appKey ?? '?';
    final letter = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : '?';

    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          fontSize: widget.size * 0.5,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
