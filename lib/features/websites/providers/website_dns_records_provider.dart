import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/core/services/websites/website_dns_record_service.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/data/models/website_models.dart';

class WebsiteDnsRecordsState {
  const WebsiteDnsRecordsState({
    this.isLoadingZones = false,
    this.isLoadingRecords = false,
    this.isSubmitting = false,
    this.error,
    this.zones = const <DnsZone>[],
    this.selectedZone,
    this.records = const <DnsRecord>[],
  });

  final bool isLoadingZones;
  final bool isLoadingRecords;
  final bool isSubmitting;
  final String? error;
  final List<DnsZone> zones;
  final DnsZone? selectedZone;
  final List<DnsRecord> records;

  WebsiteDnsRecordsState copyWith({
    bool? isLoadingZones,
    bool? isLoadingRecords,
    bool? isSubmitting,
    String? error,
    bool clearError = false,
    List<DnsZone>? zones,
    DnsZone? selectedZone,
    bool clearSelectedZone = false,
    List<DnsRecord>? records,
  }) {
    return WebsiteDnsRecordsState(
      isLoadingZones: isLoadingZones ?? this.isLoadingZones,
      isLoadingRecords: isLoadingRecords ?? this.isLoadingRecords,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : (error ?? this.error),
      zones: zones ?? this.zones,
      selectedZone:
          clearSelectedZone ? null : (selectedZone ?? this.selectedZone),
      records: records ?? this.records,
    );
  }
}

class WebsiteDnsRecordsProvider extends ChangeNotifier
    with SafeChangeNotifier {
  WebsiteDnsRecordsProvider({
    required this.accountId,
    WebsiteDnsRecordService? service,
  }) : _service = service ?? WebsiteDnsRecordService();

  final int accountId;
  final WebsiteDnsRecordService _service;

  WebsiteDnsRecordsState _state = const WebsiteDnsRecordsState();
  WebsiteDnsRecordsState get state => _state;

  Future<void> loadZones() async {
    _state = _state.copyWith(isLoadingZones: true, clearError: true);
    notifyListeners();
    try {
      final zones = await _service.listZones(accountId);
      final currentId = _state.selectedZone?.id;
      DnsZone? nextZone;
      if (zones.isNotEmpty) {
        nextZone = zones.firstWhere(
          (zone) => zone.id == currentId,
          orElse: () => zones.first,
        );
      }
      _state = _state.copyWith(
        isLoadingZones: false,
        zones: zones,
        selectedZone: nextZone,
        clearSelectedZone: nextZone == null,
        records: nextZone == null ? const <DnsRecord>[] : _state.records,
      );
      notifyListeners();
      if (nextZone != null) {
        await loadRecords(zone: nextZone);
      }
    } catch (e) {
      _state = _state.copyWith(
        isLoadingZones: false,
        error: ErrorMessageUtils.userFacingMessage(e),
      );
      notifyListeners();
    }
  }

  Future<void> selectZone(DnsZone zone) async {
    if (_state.selectedZone?.id == zone.id) return;
    _state = _state.copyWith(
      selectedZone: zone,
      records: const <DnsRecord>[],
      clearError: true,
    );
    notifyListeners();
    await loadRecords(zone: zone);
  }

  Future<void> loadRecords({DnsZone? zone}) async {
    final target = zone ?? _state.selectedZone;
    if (target == null) return;
    _state = _state.copyWith(isLoadingRecords: true, clearError: true);
    notifyListeners();
    try {
      final records = await _service.listRecords(
        accountId: accountId,
        zoneId: target.id,
        zoneName: target.name,
      );
      _state = _state.copyWith(
        isLoadingRecords: false,
        records: records,
      );
    } catch (e) {
      _state = _state.copyWith(
        isLoadingRecords: false,
        error: ErrorMessageUtils.userFacingMessage(e),
      );
    }
    notifyListeners();
  }

  Future<bool> createRecord({
    required String name,
    required String type,
    required String value,
    int? ttl,
    int? priority,
    bool proxied = false,
    String remark = '',
  }) async {
    final zone = _state.selectedZone;
    if (zone == null) return false;
    return _runMutation(() async {
      await _service.createRecord(
        DnsRecordOperate(
          accountId: accountId,
          zoneId: zone.id,
          zoneName: zone.name,
          name: name,
          type: type,
          value: value,
          ttl: ttl,
          priority: priority,
          proxied: proxied,
          remark: remark,
        ),
      );
    });
  }

  Future<bool> updateRecord({
    required String id,
    required String name,
    required String type,
    required String value,
    int? ttl,
    int? priority,
    bool proxied = false,
    String remark = '',
  }) async {
    final zone = _state.selectedZone;
    if (zone == null) return false;
    return _runMutation(() async {
      await _service.updateRecord(
        DnsRecordOperate(
          accountId: accountId,
          zoneId: zone.id,
          zoneName: zone.name,
          id: id,
          name: name,
          type: type,
          value: value,
          ttl: ttl,
          priority: priority,
          proxied: proxied,
          remark: remark,
        ),
      );
    });
  }

  Future<bool> deleteRecord(DnsRecord record) async {
    final zone = _state.selectedZone;
    if (zone == null) return false;
    return _runMutation(() async {
      await _service.deleteRecord(
        DnsRecordDelete(
          accountId: accountId,
          zoneId: zone.id,
          zoneName: zone.name,
          id: record.id,
          name: record.name,
          type: record.type,
        ),
      );
    });
  }

  Future<bool> _runMutation(Future<void> Function() action) async {
    _state = _state.copyWith(isSubmitting: true, clearError: true);
    notifyListeners();
    try {
      await action();
      _state = _state.copyWith(isSubmitting: false);
      notifyListeners();
      await loadRecords();
      return true;
    } catch (e) {
      _state = _state.copyWith(
        isSubmitting: false,
        error: ErrorMessageUtils.userFacingMessage(e),
      );
      notifyListeners();
      return false;
    }
  }
}
