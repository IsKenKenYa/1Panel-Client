import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'package:onepanel_client/core/services/logger/logger_service.dart';

/// 应用图标的磁盘缓存。
///
/// 面板 `/apps/icon/:key` 对远程图标返回 302 跳转到图标 CDN，跟随跳转后
/// 必须等 CDN 响应，弱网下会超过请求超时。上游前端对远程图标直接把地址
/// 交给浏览器，只有本地图标才走面板接口；客户端同一套语义下仍需要
/// 落盘，避免每次进入页面都重新请求。
class AppIconCache {
  const AppIconCache._();

  static const Duration _maxAge = Duration(days: 30);
  static const String _directoryName = 'kenpanel_app_icons';

  static String _scopedKey(String appKey, String? panelScope) {
    final trimmed = panelScope?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return appKey;
    }
    return '$trimmed::$appKey';
  }

  /// 校验 `Content-Type` 是否为可显示的图片类型。
  static bool isValidImageContentType(
    String? contentType, {
    bool allowSvg = false,
  }) {
    final normalized = contentType?.split(';').first.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) {
      return false;
    }
    if (!normalized.startsWith('image/')) {
      return false;
    }
    if (!allowSvg && normalized == 'image/svg+xml') {
      return false;
    }
    return true;
  }

  /// 通过文件头魔数校验字节流是否为 `Image.memory` 可解码的位图格式（PNG/JPEG/GIF/WebP/BMP/ICO）。
  static bool isSupportedRasterBytes(List<int> bytes) {
    if (bytes.length < 4) return false;
    // PNG: 89 50 4E 47 0D 0A 1A 0A
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A) {
      return true;
    }
    // JPEG: FF D8 FF
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return true;
    }
    // GIF: GIF87a / GIF89a
    if (bytes.length >= 6 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x38 &&
        (bytes[4] == 0x37 || bytes[4] == 0x39) &&
        bytes[5] == 0x61) {
      return true;
    }
    // WebP: RIFF....WEBP
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return true;
    }
    // BMP: 42 4D
    if (bytes[0] == 0x42 && bytes[1] == 0x4D) {
      return true;
    }
    // ICO: 00 00 01 00
    if (bytes[0] == 0x00 &&
        bytes[1] == 0x00 &&
        bytes[2] == 0x01 &&
        bytes[3] == 0x00) {
      return true;
    }
    return false;
  }

  /// 校验网络响应是否为有效位图，避免将 HTML 错误页或空字节写入持久化缓存。
  static bool isValidRasterResponse({
    String? contentType,
    required List<int>? bytes,
  }) {
    if (bytes == null || bytes.isEmpty) return false;
    if (contentType != null && contentType.trim().isNotEmpty) {
      if (!isValidImageContentType(contentType, allowSvg: false)) {
        return false;
      }
    }
    return isSupportedRasterBytes(bytes);
  }

  /// 读取缓存原始字节，缺失或过期时返回 null。
  static Future<Uint8List?> readBytes(
    String appKey, {
    String? panelScope,
  }) async {
    try {
      final file = await _file(_scopedKey(appKey, panelScope));
      if (file == null) return null;
      if (!await file.exists()) return null;
      final modified = await file.lastModified();
      if (DateTime.now().difference(modified) > _maxAge) return null;
      final bytes = await file.readAsBytes();
      return bytes.isEmpty ? null : bytes;
    } catch (error) {
      appLogger.wWithPackage('app-icon', '读取图标缓存失败: $error');
      return null;
    }
  }

  /// 读取缓存，缺失或过期时返回 null。
  static Future<String?> read(
    String appKey, {
    String? panelScope,
  }) async {
    final bytes = await readBytes(appKey, panelScope: panelScope);
    if (bytes == null) return null;
    return 'data:image/png;base64,${base64Encode(bytes)}';
  }

  /// 写入缓存。字节来自网络，面板本身已按 PNG 返回。
  static Future<void> write(
    String appKey,
    Uint8List bytes, {
    String? panelScope,
  }) async {
    if (bytes.isEmpty) return;
    try {
      final file = await _file(_scopedKey(appKey, panelScope));
      if (file == null) return;
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes);
    } catch (error) {
      appLogger.wWithPackage('app-icon', '写入图标缓存失败: $error');
    }
  }

  /// 移除指定应用图标缓存，用于解码失败自愈。
  static Future<void> invalidate(
    String appKey, {
    String? panelScope,
  }) async {
    try {
      final file = await _file(_scopedKey(appKey, panelScope));
      if (file != null && await file.exists()) {
        await file.delete();
      }
    } catch (error) {
      appLogger.wWithPackage('app-icon', '删除无效图标缓存失败: $error');
    }
  }

  /// 清除全部图标缓存，供设置页缓存清理调用。
  static Future<void> clear() async {
    try {
      final directory = await _directory();
      if (await directory.exists()) await directory.delete(recursive: true);
    } catch (error) {
      appLogger.wWithPackage('app-icon', '清理图标缓存失败: $error');
    }
  }

  static Future<Directory> _directory() async {
    final support = await getApplicationSupportDirectory();
    return Directory(path.join(support.path, _directoryName));
  }

  static Future<File?> _file(String appKey) async {
    if (appKey.isEmpty) return null;
    final directory = await _directory();
    final digest = md5.convert(utf8.encode(appKey)).toString();
    return File(path.join(directory.path, '$digest.png'));
  }
}
