import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/services/websites/website_dns_record_service.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/website_group_models.dart';
import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/data/repositories/website_repository.dart';
import 'package:onepanel_client/features/websites/pages/website_dns_records_page.dart';
import 'package:onepanel_client/features/websites/providers/websites_provider.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';

class _FakeDnsRecordService extends WebsiteDnsRecordService {
  _FakeDnsRecordService({
    this.zones = const [],
    this.recordsByZone = const {},
  });

  final List<DnsZone> zones;
  final Map<String, List<DnsRecord>> recordsByZone;
  DnsRecordOperate? lastCreated;
  DnsRecordOperate? lastUpdated;
  DnsRecordDelete? lastDeleted;

  @override
  Future<List<DnsZone>> listZones(int accountId) async => zones;

  @override
  Future<List<DnsRecord>> listRecords({
    required int accountId,
    required String zoneId,
    required String zoneName,
  }) async =>
      recordsByZone[zoneId] ?? const <DnsRecord>[];

  @override
  Future<void> createRecord(DnsRecordOperate request) async {
    lastCreated = request;
  }

  @override
  Future<void> updateRecord(DnsRecordOperate request) async {
    lastUpdated = request;
  }

  @override
  Future<void> deleteRecord(DnsRecordDelete request) async {
    lastDeleted = request;
  }
}

class _FakeWebsiteListRepository extends WebsiteRepository {
  String? lastOrderBy;
  String? lastOrder;
  int? lastFavoriteId;
  bool? lastFavorite;
  List<int>? lastSortIds;
  List<int>? lastPhpIds;
  int? lastPhpRuntimeId;
  bool? lastPhpCreateIndex;

  @override
  Future<PageResult<WebsiteInfo>> searchWebsites({
    String? name,
    String? type,
    int? websiteGroupId,
    int page = 1,
    int pageSize = 100,
    String order = 'descending',
    String orderBy = 'createdAt',
    bool forceRefresh = false,
  }) async {
    lastOrderBy = orderBy;
    lastOrder = order;
    return const PageResult<WebsiteInfo>(
      items: [
        WebsiteInfo(
          id: 1,
          primaryDomain: 'a.example.test',
          status: 'Running',
          favorite: false,
          sortOrder: 0,
        ),
        WebsiteInfo(
          id: 2,
          primaryDomain: 'b.example.test',
          status: 'Stopped',
          favorite: true,
          sortOrder: 1,
        ),
      ],
      total: 2,
    );
  }

  @override
  Future<List<WebsiteGroup>> listWebsiteGroups({
    bool forceRefresh = false,
  }) async =>
      const [];

  @override
  Future<void> updateWebsiteFavorite({
    required int id,
    required bool favorite,
  }) async {
    lastFavoriteId = id;
    lastFavorite = favorite;
  }

  @override
  Future<void> updateWebsiteSort(List<int> ids) async {
    lastSortIds = ids;
  }

  @override
  Future<List<WebsiteBatchPhpVersionResult>> batchChangePhpVersion({
    required List<int> ids,
    required int runtimeId,
    bool createIndexFile = false,
  }) async {
    lastPhpIds = ids;
    lastPhpRuntimeId = runtimeId;
    lastPhpCreateIndex = createIndexFile;
    return const [
      WebsiteBatchPhpVersionResult(
        id: 1,
        domain: 'a.example.test',
        status: 'success',
      ),
    ];
  }
}

void main() {
  group('DNS record & website v2.6.1 models', () {
    test('DnsRecordOperate preserves explicit zero TTL and priority', () {
      const req = DnsRecordOperate(
        accountId: 3,
        zoneId: 'zone-1',
        zoneName: 'example.test',
        name: '@',
        type: 'MX',
        value: 'mail.example.test',
        ttl: 0,
        priority: 0,
      );
      final json = req.toJson();
      expect(json['ttl'], 0);
      expect(json['priority'], 0);
      expect(json.containsKey('id'), isFalse);
    });

    test('DnsZone, DnsRecord, and WebsiteInfo.sortOrder round-trip JSON', () {
      const zone = DnsZone(id: 'z1', name: 'example.test', commentLimit: 100);
      expect(DnsZone.fromJson(zone.toJson()), equals(zone));

      const record = DnsRecord(
        id: 'r1',
        name: 'www',
        type: 'A',
        value: '127.0.0.1',
        ttl: 600,
        proxied: true,
        readOnly: true,
        deleteProtected: true,
      );
      expect(DnsRecord.fromJson(record.toJson()), equals(record));

      const site = WebsiteInfo(
        id: 9,
        primaryDomain: 'example.test',
        favorite: true,
        sortOrder: 4,
      );
      final decodedSite = WebsiteInfo.fromJson(site.toJson());
      expect(decodedSite.favorite, isTrue);
      expect(decodedSite.sortOrder, 4);
    });
  });

  test('WebsitesProvider supports sort order, favorite, and batch PHP switch',
      () async {
    final repo = _FakeWebsiteListRepository();
    final provider = WebsitesProvider(repository: repo);

    await provider.loadWebsites(orderBy: 'sort_order', order: 'ascending');
    expect(repo.lastOrderBy, 'sort_order');
    expect(repo.lastOrder, 'ascending');

    expect(await provider.toggleFavorite(id: 1, favorite: true), isTrue);
    expect(repo.lastFavoriteId, 1);
    expect(repo.lastFavorite, isTrue);

    expect(await provider.updateSort([2, 1]), isTrue);
    expect(repo.lastSortIds, [2, 1]);

    final results = await provider.batchChangePhpVersion(
      ids: [1],
      runtimeId: 9,
      createIndexFile: true,
    );
    expect(results?.single.status, 'success');
    expect(repo.lastPhpIds, [1]);
    expect(repo.lastPhpRuntimeId, 9);
    expect(repo.lastPhpCreateIndex, isTrue);
  });

  testWidgets('WebsiteDnsRecordsPage renders records and respects readOnly',
      (tester) async {
    final service = _FakeDnsRecordService(
      zones: const [DnsZone(id: 'z1', name: 'example.test')],
      recordsByZone: const {
        'z1': [
          DnsRecord(
            id: 'r1',
            name: 'www',
            type: 'A',
            value: '127.0.0.1',
            ttl: 600,
          ),
          DnsRecord(
            id: 'r2',
            name: '@',
            type: 'NS',
            value: 'ns1.example.test',
            readOnly: true,
          ),
        ],
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: WebsiteDnsRecordsPage(
          accountId: 1,
          accountName: 'CloudFlare-Demo',
          accountType: 'CloudFlare',
          service: service,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('A · www'), findsOneWidget);
    expect(find.text('NS · @'), findsOneWidget);
    expect(find.text('只读'), findsOneWidget);
    // 只有非只读记录展示编辑与删除按钮
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);
  });
}
