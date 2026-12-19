import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/website_v2.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/models/website_models.dart';

void main() {
  group('WebsiteV2Api v2.6.1 routes', () {
    late HttpServer server;
    late WebsiteV2Api api;
    final paths = <String>[];

    setUp(() async {
      paths.clear();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) async {
        paths.add(req.uri.path);
        final dynamic data = switch (req.uri.path) {
          '/api/v2/websites/dns/record/zones' => [
              {'id': 'z1', 'name': 'example.test'},
            ],
          '/api/v2/websites/dns/record/search' => [
              {
                'id': 'r1',
                'name': '@',
                'type': 'A',
                'value': '127.0.0.1',
                'ttl': 300,
              },
            ],
          '/api/v2/websites/php/version/batch' => [
              {
                'id': 1,
                'domain': 'example.test',
                'status': 'success',
                'message': '',
              },
            ],
          _ => null,
        };
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'code': 200, 'message': 'ok', 'data': data}));
        await req.response.close();
      });
      api = WebsiteV2Api(
        DioClient(
          baseUrl: 'http://127.0.0.1:${server.port}',
          apiKey: 'TEST_TOKEN',
        ),
      );
    });

    tearDown(() async {
      await server.close(force: true);
    });

    test('calls all 5 DNS record routes and 3 website list/batch routes',
        () async {
      final zones =
          await api.listWebsiteDnsZones(const DnsZoneSearch(accountId: 1));
      expect(zones.single.name, 'example.test');

      final records = await api.listWebsiteDnsRecords(
        const DnsRecordSearch(
          accountId: 1,
          zoneId: 'z1',
          zoneName: 'example.test',
        ),
      );
      expect(records.single.value, '127.0.0.1');

      await api.createWebsiteDnsRecord(
        const DnsRecordOperate(
          accountId: 1,
          zoneId: 'z1',
          zoneName: 'example.test',
          name: 'api',
          type: 'A',
          value: '127.0.0.1',
        ),
      );
      await api.updateWebsiteDnsRecord(
        const DnsRecordOperate(
          accountId: 1,
          zoneId: 'z1',
          zoneName: 'example.test',
          id: 'r1',
          name: '@',
          type: 'A',
          value: '127.0.0.1',
        ),
      );
      await api.deleteWebsiteDnsRecord(
        const DnsRecordDelete(
          accountId: 1,
          zoneId: 'z1',
          zoneName: 'example.test',
          id: 'r1',
        ),
      );
      await api.updateWebsiteFavorite(id: 1, favorite: true);
      await api.updateWebsiteSort([2, 1]);
      final phpResults = await api.batchChangeWebsitePhpVersion(
        const WebsiteBatchPhpVersionRequest(
          ids: [1],
          runtimeID: 7,
          createIndexFile: true,
        ),
      );
      expect(phpResults.single.status, 'success');

      expect(paths, [
        '/api/v2/websites/dns/record/zones',
        '/api/v2/websites/dns/record/search',
        '/api/v2/websites/dns/record',
        '/api/v2/websites/dns/record/update',
        '/api/v2/websites/dns/record/del',
        '/api/v2/websites/favorite',
        '/api/v2/websites/sort/update',
        '/api/v2/websites/php/version/batch',
      ]);
    });
  });
}
