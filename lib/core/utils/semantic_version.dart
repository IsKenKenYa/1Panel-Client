import 'dart:math' show min;

/// 解析并比较发布 tag 中的语义化版本，忽略 `+build` 元数据。
class SemanticVersion implements Comparable<SemanticVersion> {
  const SemanticVersion({
    required this.major,
    required this.minor,
    required this.patch,
    this.preRelease = const <String>[],
  });

  final int major;
  final int minor;
  final int patch;
  final List<String> preRelease;

  static final RegExp _pattern = RegExp(
    r'(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?(?:\+[0-9A-Za-z.-]+)?',
  );

  static SemanticVersion? tryParse(String raw) {
    final match = _pattern.firstMatch(raw.trim());
    if (match == null) {
      return null;
    }
    final preRelease = match.group(4);
    return SemanticVersion(
      major: int.parse(match.group(1)!),
      minor: int.parse(match.group(2)!),
      patch: int.parse(match.group(3)!),
      preRelease: preRelease == null
          ? const <String>[]
          : preRelease.split('.').where((part) => part.isNotEmpty).toList(),
    );
  }

  bool get isStable => preRelease.isEmpty;

  @override
  int compareTo(SemanticVersion other) {
    if (major != other.major) {
      return major < other.major ? -1 : 1;
    }
    if (minor != other.minor) {
      return minor < other.minor ? -1 : 1;
    }
    if (patch != other.patch) {
      return patch < other.patch ? -1 : 1;
    }
    if (preRelease.isEmpty && other.preRelease.isEmpty) {
      return 0;
    }
    if (preRelease.isEmpty) {
      return 1;
    }
    if (other.preRelease.isEmpty) {
      return -1;
    }
    final length = min(preRelease.length, other.preRelease.length);
    for (var index = 0; index < length; index++) {
      final left = preRelease[index];
      final right = other.preRelease[index];
      final leftNumber = int.tryParse(left);
      final rightNumber = int.tryParse(right);
      if (leftNumber != null && rightNumber != null) {
        if (leftNumber != rightNumber) {
          return leftNumber < rightNumber ? -1 : 1;
        }
        continue;
      }
      if (leftNumber != null) {
        return -1;
      }
      if (rightNumber != null) {
        return 1;
      }
      if (left != right) {
        return left.compareTo(right) < 0 ? -1 : 1;
      }
    }
    if (preRelease.length == other.preRelease.length) {
      return 0;
    }
    return preRelease.length < other.preRelease.length ? -1 : 1;
  }

  bool isNewerThan(SemanticVersion other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) =>
      other is SemanticVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch, preRelease.join('.'));

  @override
  String toString() {
    final suffix = preRelease.isEmpty ? '' : '-${preRelease.join('.')}';
    return '$major.$minor.$patch$suffix';
  }
}
