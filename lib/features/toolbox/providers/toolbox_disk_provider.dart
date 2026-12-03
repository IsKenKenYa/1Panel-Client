import 'package:onepanel_client/data/models/disk_management_models.dart';
import 'package:onepanel_client/features/toolbox/services/toolbox_disk_service.dart';

import 'toolbox_snapshot_provider.dart';

class ToolboxDiskProvider extends ToolboxSnapshotProvider {
  ToolboxDiskProvider({ToolboxDiskService? service, String? serverId})
      : _service = service ?? ToolboxDiskService(serverId: serverId);

  final ToolboxDiskService _service;

  CompleteDiskInfo _diskInfo = const CompleteDiskInfo();

  CompleteDiskInfo get diskInfo => _diskInfo;
  List<DiskInfo> get dataDisks => _diskInfo.disks
      .where((DiskInfo item) => !item.isSystem)
      .toList(growable: false);

  Future<void> load() {
    clearFailure();
    return loadSnapshot(
      fetch: _service.loadSnapshot,
      apply: (snapshot) => _diskInfo = snapshot,
      logPackage: 'features.toolbox.providers.toolbox_disk',
    );
  }

  Future<bool> mountDisk(DiskMountRequest request) {
    return _mutate(() => _service.mountDisk(request));
  }

  Future<bool> partitionDisk(DiskPartitionRequest request) {
    return _mutate(() => _service.partitionDisk(request));
  }

  Future<bool> unmountDisk(DiskUnmountRequest request) {
    return _mutate(() => _service.unmountDisk(request));
  }

  @override
  Future<void> reloadAfterMutation() => load();

  Future<bool> _mutate(Future<void> Function() action) {
    return runMutation(
      action: action,
      logPackage: 'features.toolbox.providers.toolbox_disk',
      logMessage: 'disk mutation failed',
    );
  }
}
