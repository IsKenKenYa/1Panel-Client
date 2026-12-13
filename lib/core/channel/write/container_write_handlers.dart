import '../../../data/models/container_compose_models.dart';
import '../../../data/models/container_docker_models.dart';
import '../../../data/models/container_image_models.dart';
import '../../../data/repositories/process_repository.dart';
import '../../../features/orchestration/services/orchestration_service.dart';
import '../../config/api_constants.dart';
import '../../network/api_client_manager.dart';
import '../../services/logger/logger_service.dart';
import 'write_channel_support.dart';
import 'write_channel_services.dart';

/// 写通道容器域：容器启停与生命周期、容器建/删、镜像构建推送拉取、镜像仓库、
/// 编排模版、网络、存储卷、端口进程，以及编排 Compose 的操作与建/改/校验。
class NativeChannelContainerWriteHandlers {
  /// 切换容器启停状态。参数：`{id: String, state: String}`
  static Future<Map<String, dynamic>> toggleContainerState(
      dynamic arguments) async {
    try {
      final id = arguments['id'] as String;
      final state = arguments['state'] as String? ?? '';
      final service = writeContainerService();
      if (state == 'running') {
        await service.stopContainer(id);
      } else {
        await service.startContainer(id);
      }
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'toggleContainerState failed: $e');
      return writeError(e);
    }
  }

  /// 重启容器。参数：`{id: String}`
  static Future<Map<String, dynamic>> restartContainer(
      dynamic arguments) async {
    try {
      final id = arguments['id'] as String;
      final service = writeContainerService();
      await service.restartContainer(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'restartContainer failed: $e');
      return writeError(e);
    }
  }

  /// 强制停止容器。参数：`{id: String}`
  static Future<Map<String, dynamic>> killContainer(dynamic arguments) async {
    try {
      final id = (arguments['id'] as String? ?? '').trim();
      if (id.isEmpty) {
        return {'success': false, 'error': 'id is required'};
      }
      await writeContainerService().killContainer(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'killContainer failed: $e');
      return writeError(e);
    }
  }

  /// 暂停容器。参数：`{id: String}`
  static Future<Map<String, dynamic>> pauseContainer(dynamic arguments) async {
    try {
      final id = (arguments['id'] as String? ?? '').trim();
      if (id.isEmpty) {
        return {'success': false, 'error': 'id is required'};
      }
      await writeContainerService().pauseContainer(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'pauseContainer failed: $e');
      return writeError(e);
    }
  }

  /// 恢复已暂停容器。参数：`{id: String}`
  static Future<Map<String, dynamic>> unpauseContainer(dynamic arguments) async {
    try {
      final id = (arguments['id'] as String? ?? '').trim();
      if (id.isEmpty) {
        return {'success': false, 'error': 'id is required'};
      }
      await writeContainerService().unpauseContainer(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'unpauseContainer failed: $e');
      return writeError(e);
    }
  }

  /// 启动容器。参数：`{id: String}`
  static Future<Map<String, dynamic>> startContainer(dynamic arguments) async {
    try {
      final id = arguments['id'] as String;
      await writeContainerService().startContainer(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'startContainer failed: $e');
      return writeError(e);
    }
  }

  /// 停止容器。参数：`{id: String}`
  static Future<Map<String, dynamic>> stopContainer(dynamic arguments) async {
    try {
      final id = arguments['id'] as String;
      await writeContainerService().stopContainer(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'stopContainer failed: $e');
      return writeError(e);
    }
  }

  /// 新建容器。参数：
  /// `{image: String, name: String, env?: [String], exposedPorts?: [{containerPort, hostPort?, hostIP?, protocol?}],
  ///   volumes?: [{sourceDir, containerDir, mode?, type?}], networks?: [String],
  ///   restartPolicy?: String, autoRemove?, privileged?, publishAllPorts?, tty?, openStdin?, forcePull?}`
  static Future<Map<String, dynamic>> createContainer(dynamic arguments) async {
    try {
      final image = (arguments['image'] as String? ?? '').trim();
      final name = (arguments['name'] as String? ?? '').trim();
      if (image.isEmpty || name.isEmpty) {
        return {'success': false, 'error': 'image and name are required'};
      }
      final taskID = DateTime.now().millisecondsSinceEpoch.toString();
      final body = <String, dynamic>{
        'image': image,
        'name': name,
        'taskID': taskID,
      };
      if (arguments['env'] is List) {
        body['env'] = (arguments['env'] as List).map((e) => '$e').toList();
      }
      if (arguments['exposedPorts'] is List) {
        body['exposedPorts'] = (arguments['exposedPorts'] as List)
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList();
      }
      if (arguments['volumes'] is List) {
        body['volumes'] = (arguments['volumes'] as List)
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList();
      }
      if (arguments['networks'] is List &&
          (arguments['networks'] as List).isNotEmpty) {
        body['networks'] = (arguments['networks'] as List)
            .map((e) => e is Map ? {'network': '${e['network'] ?? ''}'} : {'network': '$e'})
            .toList();
      } else {
        // 服务端创建容器要求显式网络，缺省使用 bridge。
        body['networks'] = [
          {'network': 'bridge'},
        ];
      }
      if (arguments['cmd'] is List) {
        body['cmd'] = (arguments['cmd'] as List).map((e) => '$e').toList();
      }
      for (final key in <String>[
        'restartPolicy',
        'autoRemove',
        'privileged',
        'publishAllPorts',
        'tty',
        'openStdin',
        'forcePull',
        'hostname',
      ]) {
        if (arguments[key] != null) {
          body[key] = arguments[key];
        }
      }
      final client = await ApiClientManager.instance.getCurrentClient();
      await client.post<Map<String, dynamic>>(
        ApiConstants.buildApiPath('/containers'),
        data: body,
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createContainer failed: $e');
      return writeError(e);
    }
  }

  /// 构建镜像。参数：
  /// `{name: String, from: 'path'|'edit', dockerfile: String, tags?: [String], args?: [String]}`
  /// 服务端 dto.ImageBuild 要求 from/name/dockerfile，返回任务编号供任务日志查看。
  static Future<Map<String, dynamic>> buildContainerImage(
      dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      final from = (arguments['from'] as String? ?? 'path').trim();
      final dockerfile = arguments['dockerfile'] as String? ?? '';
      if (name.isEmpty || from.isEmpty || dockerfile.trim().isEmpty) {
        return {
          'success': false,
          'error': 'name, from and dockerfile are required',
        };
      }
      final taskID = DateTime.now().millisecondsSinceEpoch.toString();
      final body = <String, dynamic>{
        'from': from,
        'name': name,
        'dockerfile': dockerfile,
        'taskID': taskID,
      };
      if (arguments['tags'] is List) {
        body['tags'] = (arguments['tags'] as List).map((e) => '$e').toList();
      }
      if (arguments['args'] is List) {
        body['args'] = (arguments['args'] as List).map((e) => '$e').toList();
      }
      final client = await ApiClientManager.instance.getCurrentClient();
      await client.post<Map<String, dynamic>>(
        ApiConstants.buildApiPath('/containers/image/build'),
        data: body,
      );
      return {'success': true, 'taskId': taskID};
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'buildContainerImage failed: $e');
      return writeError(e);
    }
  }

  /// 推送镜像到仓库。参数：`{image: String, name: String, repository: String}`。
  /// 服务端 dto.ImagePush 以 tagName 作为本地源镜像引用，以 name 作为仓库内目标名。
  static Future<Map<String, dynamic>> pushContainerImage(
      dynamic arguments) async {
    try {
      final image = (arguments['image'] as String? ?? '').trim();
      final name = (arguments['name'] as String? ?? '').trim();
      final repository = (arguments['repository'] as String? ?? '').trim();
      if (image.isEmpty || name.isEmpty || repository.isEmpty) {
        return {
          'success': false,
          'error': 'image, name and repository are required',
        };
      }
      final service = writeContainerService();
      final repos = await service.listRepos();
      final repo = repos.firstWhere(
        (item) => '${item.id}' == repository || item.name == repository,
        orElse: () => throw StateError('repository not found: $repository'),
      );
      final taskID = DateTime.now().millisecondsSinceEpoch.toString();
      await service.pushImage(
        ImagePush(
          taskID: taskID,
          repoID: repo.id,
          tagName: image,
          name: name,
        ),
      );
      return {'success': true, 'taskId': taskID};
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'pushContainerImage failed: $e');
      return writeError(e);
    }
  }

  /// 新建镜像仓库。参数：`{name, downloadUrl, username?, password?}`
  static Future<Map<String, dynamic>> createContainerRepo(
      dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      final downloadUrl = (arguments['downloadUrl'] as String? ?? '').trim();
      if (name.isEmpty || downloadUrl.isEmpty) {
        return {'success': false, 'error': 'name and downloadUrl are required'};
      }
      await writeContainerService().createRepo(
        ContainerRepoOperate(
          name: name,
          downloadUrl: downloadUrl,
          username: arguments['username'] as String?,
          password: arguments['password'] as String?,
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createContainerRepo failed: $e');
      return writeError(e);
    }
  }

  /// 删除镜像仓库。参数：`{id: int}`。
  static Future<Map<String, dynamic>> deleteContainerRepo(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      if (id == null) {
        return {'success': false, 'error': 'id is required'};
      }
      final client = await ApiClientManager.instance.getCurrentClient();
      await client.post<Map<String, dynamic>>(
        ApiConstants.buildApiPath('/containers/repo/del'),
        data: {'id': id},
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteContainerRepo failed: $e');
      return writeError(e);
    }
  }

  /// 新建编排模版。参数：`{name, description?, content}`。
  static Future<Map<String, dynamic>> createContainerTemplate(
      dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      final content = arguments['content'] as String? ?? '';
      if (name.isEmpty || content.trim().isEmpty) {
        return {'success': false, 'error': 'name and content are required'};
      }
      await writeContainerService().createTemplate(
        ContainerTemplateOperate(
          name: name,
          description: arguments['description'] as String? ?? '',
          content: content,
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createContainerTemplate failed: $e');
      return writeError(e);
    }
  }

  /// 删除编排模版。参数：`{id: int}`。
  static Future<Map<String, dynamic>> deleteContainerTemplate(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      if (id == null) {
        return {'success': false, 'error': 'id is required'};
      }
      final client = await ApiClientManager.instance.getCurrentClient();
      await client.post<Map<String, dynamic>>(
        ApiConstants.buildApiPath('/containers/template/del'),
        data: {
          'ids': [id],
        },
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteContainerTemplate failed: $e');
      return writeError(e);
    }
  }

  /// 停止监听端口进程。参数：`{pid: int}`。POST /process/stop。
  static Future<Map<String, dynamic>> stopListeningProcess(
      dynamic arguments) async {
    try {
      final pid = int.tryParse('${arguments['pid'] ?? ''}');
      if (pid == null) {
        return {'success': false, 'error': 'pid is required'};
      }
      await ProcessRepository().stopProcess(pid);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'stopListeningProcess failed: $e');
      return writeError(e);
    }
  }

  /// 删除容器。参数：`{id: String}`
  static Future<Map<String, dynamic>> deleteContainer(
      dynamic arguments) async {
    try {
      final id = arguments['id'] as String;
      final service = writeContainerService();
      await service.removeContainer(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteContainer failed: $e');
      return writeError(e);
    }
  }

  /// 删除镜像。参数：`{id: String}`。上游按 `names` 数组 + taskID 定位。
  static Future<Map<String, dynamic>> deleteContainerImage(
      dynamic arguments) async {
    try {
      final id = (arguments['id'] as String? ?? '').trim();
      if (id.isEmpty) {
        return {'success': false, 'error': 'id is required'};
      }
      final client = await ApiClientManager.instance.getCurrentClient();
      await client.post<Map<String, dynamic>>(
        ApiConstants.buildApiPath('/containers/image/remove'),
        data: {
          'names': [id],
          'taskID': DateTime.now().millisecondsSinceEpoch.toString(),
        },
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteContainerImage failed: $e');
      return writeError(e);
    }
  }

  /// 拉取镜像。参数：`{image: String, tag?: String}`。
  /// POST /containers/image/pull。
  static Future<Map<String, dynamic>> pullContainerImage(
      dynamic arguments) async {
    try {
      final image = (arguments['image'] as String? ?? '').trim();
      if (image.isEmpty) {
        return {'success': false, 'error': 'image is required'};
      }
      await OrchestrationService().pullImage(
        ImagePull(
          image: image,
          tag: (arguments['tag'] as String? ?? '').trim().isEmpty
              ? null
              : (arguments['tag'] as String).trim(),
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'pullContainerImage failed: $e');
      return writeError(e);
    }
  }

  /// 删除网络。参数：`{name: String}`。
  static Future<Map<String, dynamic>> deleteContainerNetwork(
      dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      if (name.isEmpty) {
        return {'success': false, 'error': 'name is required'};
      }
      final client = await ApiClientManager.instance.getCurrentClient();
      await client.post<Map<String, dynamic>>(
        ApiConstants.buildApiPath('/containers/network/del'),
        data: {
          'names': [name],
          'taskID': DateTime.now().millisecondsSinceEpoch.toString(),
        },
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteContainerNetwork failed: $e');
      return writeError(e);
    }
  }

  /// 创建网络。参数：`{name: String, driver?: String, subnet?: String, gateway?: String}`。
  static Future<Map<String, dynamic>> createContainerNetwork(
      dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      if (name.isEmpty) {
        return {'success': false, 'error': 'name is required'};
      }
      final payload = <String, dynamic>{
        'name': name,
        'driver': arguments['driver'] as String? ?? 'bridge',
        'ipv4': true,
      };
      final subnet = (arguments['subnet'] as String? ?? '').trim();
      if (subnet.isNotEmpty) payload['subnet'] = subnet;
      final gateway = (arguments['gateway'] as String? ?? '').trim();
      if (gateway.isNotEmpty) payload['gateway'] = gateway;
      final client = await ApiClientManager.instance.getCurrentClient();
      await client.post<Map<String, dynamic>>(
        ApiConstants.buildApiPath('/containers/network'),
        data: payload,
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createContainerNetwork failed: $e');
      return writeError(e);
    }
  }

  /// 删除存储卷。参数：`{name: String}`。
  static Future<Map<String, dynamic>> deleteContainerVolume(
      dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      if (name.isEmpty) {
        return {'success': false, 'error': 'name is required'};
      }
      final client = await ApiClientManager.instance.getCurrentClient();
      await client.post<Map<String, dynamic>>(
        ApiConstants.buildApiPath('/containers/volume/del'),
        data: {
          'names': [name],
          'taskID': DateTime.now().millisecondsSinceEpoch.toString(),
        },
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteContainerVolume failed: $e');
      return writeError(e);
    }
  }

  /// 创建存储卷。参数：`{name: String, driver?: String}`。
  static Future<Map<String, dynamic>> createContainerVolume(
      dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      if (name.isEmpty) {
        return {'success': false, 'error': 'name is required'};
      }
      final client = await ApiClientManager.instance.getCurrentClient();
      await client.post<Map<String, dynamic>>(
        ApiConstants.buildApiPath('/containers/volume'),
        data: {
          'name': name,
          'driver': arguments['driver'] as String? ?? 'local',
        },
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createContainerVolume failed: $e');
      return writeError(e);
    }
  }

  // ── 编排 Compose（B18，操作最小集）──────────────────────────────────────

  static const Set<String> _composeActions = {
    'up', 'down', 'start', 'stop', 'restart', 'delete', 'rebuild',
  };

  /// Compose 项目操作。参数：
  /// `{name: String 必填, operation: up|start|restart|stop|down|delete|rebuild 必填,
  ///   path?: String}`
  /// 服务端 ComposeOperation 契约（2026-09-08 swagger 实证）：以 name +
  /// operation 定位，无 id 字段；字段名为 operation 而非 action。
  static Future<Map<String, dynamic>> composeOperate(dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      final operation = (arguments['operation'] ?? arguments['action'] ?? '')
          .toString()
          .trim();
      final path = (arguments['path'] as String? ?? '').trim();
      if (name.isEmpty) {
        return {'success': false, 'error': 'name is required'};
      }
      if (!_composeActions.contains(operation)) {
        return {'success': false, 'error': 'Unsupported operation: $operation'};
      }
      final compose = ContainerCompose(
        id: '',
        name: name,
        path: path.isEmpty ? null : path,
      );
      final service = OrchestrationService();
      switch (operation) {
        case 'up':
          await service.upCompose(compose);
        case 'down':
          await service.downCompose(compose);
        case 'start':
          await service.startCompose(compose);
        case 'stop':
          await service.stopCompose(compose);
        case 'restart':
          await service.restartCompose(compose);
        case 'delete':
          await service.deleteCompose(
            compose,
            force: arguments['force'] == true,
            withFile: arguments['withFile'] == true,
          );
      }
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'composeOperate failed: $e');
      return writeError(e);
    }
  }

  // ── Compose 建/改（B19）──────────────────────────────────────────────────

  /// 新建 Compose。参数：
  /// `{name: String 必填, from?: 'path'|'raw'|'edit' 默认 'path', path?: String(from=path 必填), file?: String(内容)}`
  /// 服务端 ComposeCreate.from 枚举为 edit|path|template（无 raw，上游 400
  /// oneof 校验实测），'raw' 在此归一化为 'edit'。
  static Future<Map<String, dynamic>> createCompose(dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      if (name.isEmpty) {
        return {'success': false, 'error': 'name is required'};
      }
      var from = arguments['from'] as String? ?? 'path';
      if (from == 'raw') {
        from = 'edit';
      }
      final path = (arguments['path'] as String? ?? '').trim();
      if (from == 'path' && path.isEmpty) {
        return {'success': false, 'error': 'path is required when from=path'};
      }
      if (from == 'template' &&
          int.tryParse('${arguments['template'] ?? ''}') == null) {
        return {'success': false, 'error': 'template is required when from=template'};
      }
      await OrchestrationService().createCompose(
        ContainerComposeCreate(
          from: from,
          name: name,
          path: path.isEmpty ? null : path,
          file: arguments['file'] as String?,
          template: int.tryParse('${arguments['template'] ?? ''}'),
          taskID: DateTime.now().millisecondsSinceEpoch.toString(),
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createCompose failed: $e');
      return writeError(e);
    }
  }

  /// 编辑 Compose 配置。参数：
  /// `{name: String 必填, path: String 必填, content: String 必填, detailPath?: String}`
  static Future<Map<String, dynamic>> updateCompose(dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      final path = (arguments['path'] as String? ?? '').trim();
      final content = arguments['content'] as String? ?? '';
      final detailPath = (arguments['detailPath'] as String? ?? '').trim();
      if (name.isEmpty || path.isEmpty || content.trim().isEmpty) {
        return {'success': false, 'error': 'name, path and content are required'};
      }
      await OrchestrationService().updateCompose(
        ContainerComposeUpdateRequest(
          name: name,
          path: path,
          content: content,
          detailPath: detailPath.isEmpty ? null : detailPath,
          taskID: DateTime.now().millisecondsSinceEpoch.toString(),
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateCompose failed: $e');
      return writeError(e);
    }
  }

  /// 校验 Compose 配置。参数：`{name: String 必填, content: String 必填}`
  static Future<Map<String, dynamic>> testCompose(dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      final content = arguments['content'] as String? ?? '';
      if (name.isEmpty || content.trim().isEmpty) {
        return {'success': false, 'error': 'name and content are required'};
      }
      await OrchestrationService().testCompose(
        ContainerComposeCreate(
          from: 'edit',
          name: name,
          file: content,
          taskID: DateTime.now().millisecondsSinceEpoch.toString(),
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'testCompose failed: $e');
      return writeError(e);
    }
  }

  /// 清理 Compose 日志。参数：`{name: String 必填, path: String 必填}`
  static Future<Map<String, dynamic>> cleanComposeLog(dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      final path = (arguments['path'] as String? ?? '').trim();
      if (name.isEmpty || path.isEmpty) {
        return {'success': false, 'error': 'name and path are required'};
      }
      await OrchestrationService().cleanComposeLog(
        ContainerComposeLogCleanRequest(name: name, path: path),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'cleanComposeLog failed: $e');
      return writeError(e);
    }
  }
}
