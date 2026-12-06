import 'package:equatable/equatable.dart';

class ImageBuild extends Equatable {
  final String? taskID;
  final String from;
  final String name;
  final String dockerfile;
  final List<String>? tags;
  final List<String>? args;

  const ImageBuild({
    this.taskID,
    required this.from,
    required this.name,
    required this.dockerfile,
    this.tags,
    this.args,
  });

  factory ImageBuild.fromJson(Map<String, dynamic> json) {
    return ImageBuild(
      taskID: json['taskID'] as String?,
      from: json['from'] as String? ?? '',
      name: json['name'] as String? ?? '',
      dockerfile: json['dockerfile'] as String? ?? '',
      tags: (json['tags'] as List?)?.cast<String>(),
      args: (json['args'] as List?)?.cast<String>(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (taskID != null) 'taskID': taskID,
      'from': from,
      'name': name,
      'dockerfile': dockerfile,
      if (tags != null) 'tags': tags,
      if (args != null) 'args': args,
    };
  }

  @override
  List<Object?> get props => [taskID, from, name, dockerfile, tags, args];
}

/// 镜像加载模型
class ImageLoad extends Equatable {
  final String? taskID;
  final List<String> paths;

  const ImageLoad({
    this.taskID,
    required this.paths,
  });

  factory ImageLoad.fromJson(Map<String, dynamic> json) {
    return ImageLoad(
      taskID: json['taskID'] as String?,
      paths: (json['paths'] as List?)?.cast<String>() ?? const <String>[],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (taskID != null) 'taskID': taskID,
      'paths': paths,
    };
  }

  @override
  List<Object?> get props => [taskID, paths];
}

/// 镜像拉取模型
class ImagePull extends Equatable {
  final String image;
  final String? tag;
  final bool? allTags;
  final String? platform;

  const ImagePull({
    required this.image,
    this.tag,
    this.allTags,
    this.platform,
  });

  factory ImagePull.fromJson(Map<String, dynamic> json) {
    final imageNames = json['imageName'];
    return ImagePull(
      image: json['image'] as String? ??
          (imageNames is List && imageNames.isNotEmpty
              ? imageNames.first.toString()
              : ''),
      tag: json['tag'] as String?,
      allTags: json['allTags'] as bool?,
      platform: json['platform'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    final reference = (tag == null || tag!.isEmpty || image.endsWith(':$tag'))
        ? image
        : '$image:$tag';
    return {
      'imageName': <String>[reference],
      'taskID': DateTime.now().millisecondsSinceEpoch.toString(),
    };
  }

  @override
  List<Object?> get props => [image, tag, allTags, platform];
}

/// 镜像推送模型
class ImagePush extends Equatable {
  final String? taskID;
  final int repoID;
  final String tagName;
  final String name;

  const ImagePush({
    this.taskID,
    required this.repoID,
    required this.tagName,
    required this.name,
  });

  factory ImagePush.fromJson(Map<String, dynamic> json) {
    return ImagePush(
      taskID: json['taskID'] as String?,
      repoID: (json['repoID'] as num?)?.toInt() ?? 0,
      tagName: json['tagName'] as String? ?? '',
      name: json['name'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (taskID != null) 'taskID': taskID,
      'repoID': repoID,
      'tagName': tagName,
      'name': name,
    };
  }

  @override
  List<Object?> get props => [taskID, repoID, tagName, name];
}

/// 镜像保存模型
class ImageSave extends Equatable {
  final String? taskID;
  final String tagName;
  final String path;
  final String name;

  const ImageSave({
    this.taskID,
    required this.tagName,
    required this.path,
    required this.name,
  });

  factory ImageSave.fromJson(Map<String, dynamic> json) {
    return ImageSave(
      taskID: json['taskID'] as String?,
      tagName: json['tagName'] as String? ?? '',
      path: json['path'] as String? ?? '',
      name: json['name'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (taskID != null) 'taskID': taskID,
      'tagName': tagName,
      'path': path,
      'name': name,
    };
  }

  @override
  List<Object?> get props => [taskID, tagName, path, name];
}

/// 镜像标记模型
class ImageTag extends Equatable {
  final String sourceID;
  final List<String> tags;

  const ImageTag({
    required this.sourceID,
    required this.tags,
  });

  factory ImageTag.fromJson(Map<String, dynamic> json) {
    return ImageTag(
      sourceID: json['sourceID'] as String? ?? '',
      tags: (json['tags'] as List?)?.cast<String>() ?? const <String>[],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sourceID': sourceID,
      'tags': tags,
    };
  }

  @override
  List<Object?> get props => [sourceID, tags];
}

/// 网络创建模型

