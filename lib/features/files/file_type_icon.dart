import 'package:flutter/material.dart';

/// 文件列表里按扩展名选择图标的唯一实现。
///
/// 文件列表、收藏夹与回收站共用这一份映射，避免各处维护自己的扩展名表。
IconData fileTypeIcon(String fileName) {
  final ext = fileName.split('.').last.toLowerCase();
  switch (ext) {
    case 'pdf':
      return Icons.picture_as_pdf_outlined;
    case 'jpg':
    case 'jpeg':
    case 'png':
    case 'gif':
    case 'webp':
      return Icons.image_outlined;
    case 'mp4':
    case 'avi':
    case 'mkv':
    case 'mov':
      return Icons.video_file_outlined;
    case 'mp3':
    case 'wav':
    case 'flac':
      return Icons.audio_file_outlined;
    case 'zip':
    case 'tar':
    case 'gz':
    case '7z':
    case 'rar':
      return Icons.folder_zip_outlined;
    case 'dart':
    case 'js':
    case 'ts':
    case 'py':
    case 'java':
    case 'swift':
    case 'kt':
      return Icons.code_outlined;
    case 'json':
    case 'yaml':
    case 'yml':
    case 'xml':
      return Icons.data_object_outlined;
    case 'md':
    case 'txt':
      return Icons.description_outlined;
    default:
      return Icons.insert_drive_file_outlined;
  }
}

/// 与 [fileTypeIcon] 配套的图标颜色。
Color fileTypeIconColor(String fileName, ColorScheme colorScheme) {
  final ext = fileName.split('.').last.toLowerCase();
  switch (ext) {
    case 'pdf':
      return colorScheme.error;
    case 'jpg':
    case 'jpeg':
    case 'png':
    case 'gif':
    case 'webp':
      return colorScheme.primary;
    case 'mp4':
    case 'avi':
    case 'mkv':
    case 'mov':
      return colorScheme.tertiary;
    case 'mp3':
    case 'wav':
    case 'flac':
      return colorScheme.secondary;
    case 'zip':
    case 'tar':
    case 'gz':
    case '7z':
    case 'rar':
      return colorScheme.tertiaryContainer;
    case 'dart':
      return colorScheme.primary;
    case 'js':
    case 'ts':
      return colorScheme.secondary;
    case 'py':
      return colorScheme.tertiary;
    case 'json':
    case 'yaml':
    case 'yml':
      return colorScheme.secondaryContainer;
    default:
      return colorScheme.onSurfaceVariant;
  }
}
