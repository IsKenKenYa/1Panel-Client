import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'model_downloader_models.g.dart';

/// 推荐模型条目（dto.FeaturedModel）。
///
/// sources / sourceModelIds / description 在上游为值类型集合，服务端
/// 始终返回这三个键（可能为空集合）。
@JsonSerializable()
class FeaturedModel extends Equatable {
  @JsonKey(defaultValue: '')
  final String key;
  @JsonKey(defaultValue: '')
  final String repoID;
  @JsonKey(defaultValue: '')
  final String family;
  @JsonKey(defaultValue: '')
  final String architecture;
  @JsonKey(defaultValue: '')
  final String backboneParams;
  @JsonKey(defaultValue: '')
  final String activeParams;
  @JsonKey(defaultValue: '')
  final String engram;
  @JsonKey(defaultValue: 0)
  final double weightGB;
  @JsonKey(defaultValue: <String>[])
  final List<String> sources;
  @JsonKey(defaultValue: <String, String>{})
  final Map<String, String> sourceModelIds;
  @JsonKey(defaultValue: <String, String>{})
  final Map<String, String> description;
  @JsonKey(defaultValue: 0)
  final int sort;

  const FeaturedModel({
    this.key = '',
    this.repoID = '',
    this.family = '',
    this.architecture = '',
    this.backboneParams = '',
    this.activeParams = '',
    this.engram = '',
    this.weightGB = 0,
    this.sources = const <String>[],
    this.sourceModelIds = const <String, String>{},
    this.description = const <String, String>{},
    this.sort = 0,
  });

  factory FeaturedModel.fromJson(Map<String, dynamic> json) =>
      _$FeaturedModelFromJson(json);

  Map<String, dynamic> toJson() => _$FeaturedModelToJson(this);

  @override
  List<Object?> get props => <Object?>[
        key,
        repoID,
        family,
        architecture,
        backboneParams,
        activeParams,
        engram,
        weightGB,
        sources,
        sourceModelIds,
        description,
        sort,
      ];
}

/// 推荐模型分页结果（dto.FeaturedModelPage）。
@JsonSerializable()
class FeaturedModelPage extends Equatable {
  @JsonKey(defaultValue: <FeaturedModel>[])
  final List<FeaturedModel> items;
  @JsonKey(defaultValue: 0)
  final int total;
  @JsonKey(defaultValue: <String>[])
  final List<String> families;

  const FeaturedModelPage({
    this.items = const <FeaturedModel>[],
    this.total = 0,
    this.families = const <String>[],
  });

  factory FeaturedModelPage.fromJson(Map<String, dynamic> json) =>
      _$FeaturedModelPageFromJson(json);

  Map<String, dynamic> toJson() => _$FeaturedModelPageToJson(this);

  @override
  List<Object?> get props => <Object?>[items, total, families];
}

/// 推荐模型分页请求（dto.FeaturedModelSearch）。
@JsonSerializable()
class FeaturedModelSearch extends Equatable {
  final int page;
  final int pageSize;
  final String? family;
  final String? info;

  const FeaturedModelSearch({
    this.page = 1,
    this.pageSize = 20,
    this.family,
    this.info,
  });

  factory FeaturedModelSearch.fromJson(Map<String, dynamic> json) =>
      _$FeaturedModelSearchFromJson(json);

  Map<String, dynamic> toJson() => _$FeaturedModelSearchToJson(this);

  @override
  List<Object?> get props => <Object?>[page, pageSize, family, info];
}

/// 模型市场条目（dto.ModelItem；HF/ModelScope 搜索结果）。
@JsonSerializable()
class ModelItem extends Equatable {
  @JsonKey(defaultValue: '')
  final String repoID;
  @JsonKey(defaultValue: '')
  final String name;
  @JsonKey(defaultValue: 0)
  final int downloads;
  @JsonKey(defaultValue: 0)
  final int likes;
  @JsonKey(defaultValue: 0)
  final int size;
  @JsonKey(defaultValue: '')
  final String sizeFormatted;

  const ModelItem({
    this.repoID = '',
    this.name = '',
    this.downloads = 0,
    this.likes = 0,
    this.size = 0,
    this.sizeFormatted = '',
  });

  factory ModelItem.fromJson(Map<String, dynamic> json) =>
      _$ModelItemFromJson(json);

  Map<String, dynamic> toJson() => _$ModelItemToJson(this);

  @override
  List<Object?> get props =>
      <Object?>[repoID, name, downloads, likes, size, sizeFormatted];
}

/// HF/ModelScope 模型搜索请求（dto.ModelSearch）。
///
/// sort 取值：trending / downloads / updated / created / likes /
/// most_params / least_params；pageSize 上限 100。
@JsonSerializable()
class ModelSearch extends Equatable {
  final int page;
  final int pageSize;
  final String? query;
  final String? sort;
  final int? limit;

  const ModelSearch({
    this.page = 1,
    this.pageSize = 20,
    this.query,
    this.sort,
    this.limit,
  });

  factory ModelSearch.fromJson(Map<String, dynamic> json) =>
      _$ModelSearchFromJson(json);

  Map<String, dynamic> toJson() => _$ModelSearchToJson(this);

  @override
  List<Object?> get props => <Object?>[page, pageSize, query, sort, limit];
}

/// 模型文件（dto.ModelFile）。
@JsonSerializable()
class ModelFile extends Equatable {
  @JsonKey(defaultValue: '')
  final String name;
  @JsonKey(defaultValue: 0)
  final int size;
  @JsonKey(defaultValue: '')
  final String sizeFormatted;

  const ModelFile({
    this.name = '',
    this.size = 0,
    this.sizeFormatted = '',
  });

  factory ModelFile.fromJson(Map<String, dynamic> json) =>
      _$ModelFileFromJson(json);

  Map<String, dynamic> toJson() => _$ModelFileToJson(this);

  @override
  List<Object?> get props => <Object?>[name, size, sizeFormatted];
}

/// 模型详情（dto.ModelInfo；HF/ModelScope info）。
@JsonSerializable()
class ModelInfo extends Equatable {
  @JsonKey(defaultValue: '')
  final String repoID;
  @JsonKey(defaultValue: '')
  final String name;
  @JsonKey(defaultValue: 0)
  final int downloads;
  @JsonKey(defaultValue: 0)
  final int likes;
  @JsonKey(defaultValue: 0)
  final int size;
  @JsonKey(defaultValue: '')
  final String sizeFormatted;
  @JsonKey(defaultValue: '')
  final String modelCard;
  @JsonKey(defaultValue: <ModelFile>[])
  final List<ModelFile> files;

  const ModelInfo({
    this.repoID = '',
    this.name = '',
    this.downloads = 0,
    this.likes = 0,
    this.size = 0,
    this.sizeFormatted = '',
    this.modelCard = '',
    this.files = const <ModelFile>[],
  });

  factory ModelInfo.fromJson(Map<String, dynamic> json) =>
      _$ModelInfoFromJson(json);

  Map<String, dynamic> toJson() => _$ModelInfoToJson(this);

  @override
  List<Object?> get props => <Object?>[
        repoID,
        name,
        downloads,
        likes,
        size,
        sizeFormatted,
        modelCard,
        files,
      ];
}

/// 模型详情请求（dto.ModelInfoReq）。
@JsonSerializable()
class ModelInfoReq extends Equatable {
  final String repoID;
  final String? revision;

  const ModelInfoReq({required this.repoID, this.revision});

  factory ModelInfoReq.fromJson(Map<String, dynamic> json) =>
      _$ModelInfoReqFromJson(json);

  Map<String, dynamic> toJson() => _$ModelInfoReqToJson(this);

  @override
  List<Object?> get props => <Object?>[repoID, revision];
}

/// 模型下载请求（dto.ModelDownload）。
///
/// downloadType 取值：all / tokenizer。
@JsonSerializable()
class ModelDownload extends Equatable {
  final String repoID;
  final String? revision;
  final String? downloadType;

  const ModelDownload({
    required this.repoID,
    this.revision,
    this.downloadType,
  });

  factory ModelDownload.fromJson(Map<String, dynamic> json) =>
      _$ModelDownloadFromJson(json);

  Map<String, dynamic> toJson() => _$ModelDownloadToJson(this);

  @override
  List<Object?> get props => <Object?>[repoID, revision, downloadType];
}

/// 本地已下载模型（dto.LocalModelItem）。
@JsonSerializable()
class LocalModelItem extends Equatable {
  @JsonKey(defaultValue: '')
  final String name;
  @JsonKey(defaultValue: '')
  final String repoID;
  @JsonKey(defaultValue: '')
  final String revision;
  @JsonKey(defaultValue: '')
  final String downloadType;
  @JsonKey(defaultValue: '')
  final String source;
  @JsonKey(defaultValue: '')
  final String path;
  @JsonKey(defaultValue: 0)
  final int size;
  @JsonKey(defaultValue: '')
  final String sizeFormatted;
  @JsonKey(defaultValue: '')
  final String createdAt;

  const LocalModelItem({
    this.name = '',
    this.repoID = '',
    this.revision = '',
    this.downloadType = '',
    this.source = '',
    this.path = '',
    this.size = 0,
    this.sizeFormatted = '',
    this.createdAt = '',
  });

  factory LocalModelItem.fromJson(Map<String, dynamic> json) =>
      _$LocalModelItemFromJson(json);

  Map<String, dynamic> toJson() => _$LocalModelItemToJson(this);

  @override
  List<Object?> get props => <Object?>[
        name,
        repoID,
        revision,
        downloadType,
        source,
        path,
        size,
        sizeFormatted,
        createdAt,
      ];
}

/// 本地模型分页请求（dto.LocalModelSearch）。
@JsonSerializable()
class LocalModelSearch extends Equatable {
  final int page;
  final int pageSize;
  final String? info;
  final String? downloadType;

  const LocalModelSearch({
    this.page = 1,
    this.pageSize = 20,
    this.info,
    this.downloadType,
  });

  factory LocalModelSearch.fromJson(Map<String, dynamic> json) =>
      _$LocalModelSearchFromJson(json);

  Map<String, dynamic> toJson() => _$LocalModelSearchToJson(this);

  @override
  List<Object?> get props => <Object?>[page, pageSize, info, downloadType];
}

/// 本地模型删除请求（dto.LocalModelDelete）。
@JsonSerializable()
class LocalModelDelete extends Equatable {
  final String name;
  final String? downloadType;
  final bool? withFile;

  const LocalModelDelete({
    required this.name,
    this.downloadType,
    this.withFile,
  });

  factory LocalModelDelete.fromJson(Map<String, dynamic> json) =>
      _$LocalModelDeleteFromJson(json);

  Map<String, dynamic> toJson() => _$LocalModelDeleteToJson(this);

  @override
  List<Object?> get props => <Object?>[name, downloadType, withFile];
}

/// 模型下载任务（dto.ModelDownloadTaskItem）。
///
/// errorMessage 与三个时间戳在上游为指针，任务未开始或未结束时为空。
@JsonSerializable()
class ModelDownloadTaskItem extends Equatable {
  @JsonKey(defaultValue: 0)
  final int id;
  @JsonKey(defaultValue: '')
  final String modelName;
  @JsonKey(defaultValue: '')
  final String repoID;
  @JsonKey(defaultValue: '')
  final String revision;
  @JsonKey(defaultValue: '')
  final String downloadType;
  @JsonKey(defaultValue: '')
  final String source;
  @JsonKey(defaultValue: '')
  final String status;
  @JsonKey(defaultValue: 0)
  final double progress;
  @JsonKey(defaultValue: 0)
  final int downloadedSize;
  @JsonKey(defaultValue: 0)
  final int totalSize;
  @JsonKey(defaultValue: '')
  final String targetDir;
  final String? errorMessage;
  final String? createdAt;
  final String? startedAt;
  final String? completedAt;
  @JsonKey(defaultValue: false)
  final bool canCancel;
  @JsonKey(defaultValue: false)
  final bool canRetry;
  @JsonKey(defaultValue: false)
  final bool canRemoveRecord;
  final LocalModelItem? localModel;

  const ModelDownloadTaskItem({
    this.id = 0,
    this.modelName = '',
    this.repoID = '',
    this.revision = '',
    this.downloadType = '',
    this.source = '',
    this.status = '',
    this.progress = 0,
    this.downloadedSize = 0,
    this.totalSize = 0,
    this.targetDir = '',
    this.errorMessage,
    this.createdAt,
    this.startedAt,
    this.completedAt,
    this.canCancel = false,
    this.canRetry = false,
    this.canRemoveRecord = false,
    this.localModel,
  });

  factory ModelDownloadTaskItem.fromJson(Map<String, dynamic> json) =>
      _$ModelDownloadTaskItemFromJson(json);

  Map<String, dynamic> toJson() => _$ModelDownloadTaskItemToJson(this);

  @override
  List<Object?> get props => <Object?>[
        id,
        modelName,
        repoID,
        revision,
        downloadType,
        source,
        status,
        progress,
        downloadedSize,
        totalSize,
        targetDir,
        errorMessage,
        createdAt,
        startedAt,
        completedAt,
        canCancel,
        canRetry,
        canRemoveRecord,
        localModel,
      ];
}

/// 下载任务分页请求（dto.ModelDownloadTaskSearch）。
///
/// includeLocal 为 true 时同时返回本地已下载模型。
@JsonSerializable()
class ModelDownloadTaskSearch extends Equatable {
  final int page;
  final int pageSize;
  final String? info;
  final String? status;
  final String? downloadType;
  final bool? includeLocal;

  const ModelDownloadTaskSearch({
    this.page = 1,
    this.pageSize = 20,
    this.info,
    this.status,
    this.downloadType,
    this.includeLocal,
  });

  factory ModelDownloadTaskSearch.fromJson(Map<String, dynamic> json) =>
      _$ModelDownloadTaskSearchFromJson(json);

  Map<String, dynamic> toJson() => _$ModelDownloadTaskSearchToJson(this);

  @override
  List<Object?> get props =>
      <Object?>[page, pageSize, info, status, downloadType, includeLocal];
}

/// 下载任务取消/移除请求（dto.ModelDownloadTaskOperate）。
@JsonSerializable()
class ModelDownloadTaskOperate extends Equatable {
  final int id;
  final bool? withFile;

  const ModelDownloadTaskOperate({required this.id, this.withFile});

  factory ModelDownloadTaskOperate.fromJson(Map<String, dynamic> json) =>
      _$ModelDownloadTaskOperateFromJson(json);

  Map<String, dynamic> toJson() => _$ModelDownloadTaskOperateToJson(this);

  @override
  List<Object?> get props => <Object?>[id, withFile];
}

/// 推荐模型自动同步设置请求（dto.ModelDownloaderSyncSetting）。
///
/// value 取值：Enable / Disable。
@JsonSerializable()
class ModelDownloaderSyncSetting extends Equatable {
  final String value;

  const ModelDownloaderSyncSetting({required this.value});

  factory ModelDownloaderSyncSetting.fromJson(Map<String, dynamic> json) =>
      _$ModelDownloaderSyncSettingFromJson(json);

  Map<String, dynamic> toJson() => _$ModelDownloaderSyncSettingToJson(this);

  @override
  List<Object?> get props => <Object?>[value];
}
