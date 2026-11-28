import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/cache/app_icon_cache.dart';
import '../../../data/models/app_models.dart';
import '../../shell/controllers/current_server_controller.dart';
import '../app_service.dart';

class AppIcon extends StatefulWidget {
  final AppItem? app;
  final int? appId;
  final String? appKey;
  final String? iconUrl;
  final String? panelScope;
  final double size;

  const AppIcon({
    super.key,
    this.app,
    this.appId,
    this.appKey,
    this.iconUrl,
    this.panelScope,
    this.size = 40,
  });

  @override
  State<AppIcon> createState() => _AppIconState();
}

class _AppIconState extends State<AppIcon> with AutomaticKeepAliveClientMixin {
  static const int _maxMemoryEntries = 200;
  static final Map<String, Uint8List> _cache = {};
  Uint8List? _iconBytes;
  String? _activePanelScope;
  bool _evictionScheduled = false;

  static void _putMemoryCache(String cacheKey, Uint8List bytes) {
    if (_cache.length >= _maxMemoryEntries && !_cache.containsKey(cacheKey)) {
      _cache.remove(_cache.keys.first);
    }
    _cache[cacheKey] = bytes;
  }

  static String _memoryKey(String panelScope, String itemKey) =>
      '$panelScope::$itemKey';

  @override
  void initState() {
    super.initState();
    _loadIcon();
  }

  @override
  void didUpdateWidget(covariant AppIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_getKey(oldWidget) != _getKey(widget) ||
        _getId(oldWidget) != _getId(widget) ||
        oldWidget.panelScope != widget.panelScope) {
      _loadIcon();
    }
  }

  String? _getKey(AppIcon widget) => widget.app?.key ?? widget.appKey;
  String? _getId(AppIcon widget) =>
      widget.app?.id?.toString() ?? widget.appId?.toString();

  String _resolvePanelScope() {
    final explicit = widget.panelScope?.trim();
    if (explicit != null && explicit.isNotEmpty) {
      return explicit;
    }
    try {
      final serverId =
          context.read<CurrentServerController?>()?.currentServerId?.trim();
      if (serverId != null && serverId.isNotEmpty) {
        return serverId;
      }
    } on ProviderNotFoundException {
      // 无服务器上下文的局部组件测试保留默认隔离键。
    }
    return 'default';
  }

  Uint8List? _extractValidBytes(Response<List<int>> response) {
    final raw = response.data;
    final contentType = response.headers.value('content-type');
    if (!AppIconCache.isValidRasterResponse(
      contentType: contentType,
      bytes: raw,
    )) {
      return null;
    }
    return Uint8List.fromList(raw!);
  }

  void _invalidateFailedEntry() {
    if (_evictionScheduled) return;
    _evictionScheduled = true;
    final key = _getKey(widget);
    final id = _getId(widget);
    final scope = _activePanelScope ?? _resolvePanelScope();
    if (key != null) _cache.remove(_memoryKey(scope, key));
    if (id != null) _cache.remove(_memoryKey(scope, id));
    final diskKey = key ?? id;
    if (!kIsWeb && diskKey != null) {
      AppIconCache.invalidate(diskKey, panelScope: scope);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _evictionScheduled = false;
      if (mounted && _iconBytes != null) {
        setState(() => _iconBytes = null);
      }
    });
  }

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

    final panelScope = _resolvePanelScope();
    _activePanelScope = panelScope;

    final scopedKey = key == null ? null : _memoryKey(panelScope, key);
    final scopedId = id == null ? null : _memoryKey(panelScope, id);

    if (scopedKey != null && _cache.containsKey(scopedKey)) {
      final cached = _cache[scopedKey]!;
      if (AppIconCache.isSupportedRasterBytes(cached)) {
        setState(() => _iconBytes = cached);
        return;
      }
      _cache.remove(scopedKey);
    }

    if (scopedId != null && _cache.containsKey(scopedId)) {
      final cached = _cache[scopedId]!;
      if (AppIconCache.isSupportedRasterBytes(cached)) {
        setState(() => _iconBytes = cached);
        return;
      }
      _cache.remove(scopedId);
    }

    if (_iconBytes != null && mounted) {
      setState(() => _iconBytes = null);
    }

    final diskKey = key ?? id;
    if (!kIsWeb && diskKey != null) {
      final cachedBytes =
          await AppIconCache.readBytes(diskKey, panelScope: panelScope);
      if (cachedBytes != null && cachedBytes.isNotEmpty) {
        if (AppIconCache.isSupportedRasterBytes(cachedBytes)) {
          if (scopedKey != null) _putMemoryCache(scopedKey, cachedBytes);
          if (scopedId != null) _putMemoryCache(scopedId, cachedBytes);
          if (mounted) {
            setState(() => _iconBytes = cachedBytes);
          }
          return;
        }
        await AppIconCache.invalidate(diskKey, panelScope: panelScope);
      }
    }

    if (!mounted) return;
    try {
      final appService = context.read<AppService>();
      Uint8List? bytes;
      String? resolvedScope;

      try {
        if (key != null) {
          final response = await appService.getAppIcon(key);
          bytes = _extractValidBytes(response);
          final host = response.requestOptions.uri.authority;
          if (host.isNotEmpty) resolvedScope = host;
        }
      } catch (_) {}

      try {
        if (bytes == null && id != null) {
          final response = await appService.getAppIcon(id);
          bytes = _extractValidBytes(response);
          final host = response.requestOptions.uri.authority;
          if (host.isNotEmpty) resolvedScope = host;
        }
      } catch (_) {}

      if (bytes != null && bytes.isNotEmpty) {
        final effectiveScope = panelScope == 'default' && resolvedScope != null
            ? resolvedScope
            : panelScope;
        _activePanelScope = effectiveScope;
        if (key != null) {
          _putMemoryCache(_memoryKey(effectiveScope, key), bytes);
        }
        if (id != null) {
          _putMemoryCache(_memoryKey(effectiveScope, id), bytes);
        }
        if (!kIsWeb && diskKey != null) {
          AppIconCache.write(diskKey, bytes, panelScope: effectiveScope);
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
          errorBuilder: (context, error, stackTrace) {
            _invalidateFailedEntry();
            return _buildDefaultIcon();
          },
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
