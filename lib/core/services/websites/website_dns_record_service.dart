import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/data/repositories/website_repository.dart';

class WebsiteDnsRecordService {
  WebsiteDnsRecordService({WebsiteRepository? repository})
      : _repository = repository ?? WebsiteRepository();

  final WebsiteRepository _repository;

  Future<List<DnsZone>> listZones(int accountId) {
    return _repository.listDnsZones(accountId);
  }

  Future<List<DnsRecord>> listRecords({
    required int accountId,
    required String zoneId,
    required String zoneName,
  }) {
    return _repository.listDnsRecords(
      accountId: accountId,
      zoneId: zoneId,
      zoneName: zoneName,
    );
  }

  Future<void> createRecord(DnsRecordOperate request) {
    return _repository.createDnsRecord(request);
  }

  Future<void> updateRecord(DnsRecordOperate request) {
    return _repository.updateDnsRecord(request);
  }

  Future<void> deleteRecord(DnsRecordDelete request) {
    return _repository.deleteDnsRecord(request);
  }
}
