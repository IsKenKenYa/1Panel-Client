import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/database_v2.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/models/database_models.dart';

void main() {
  group('DatabaseV2Api v2.6.1 routes', () {
    late HttpServer server;
    late DatabaseV2Api api;
    final requests = <({String path, Map<String, dynamic> body})>[];

    setUp(() async {
      requests.clear();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) async {
        final rawBody = await utf8.decoder.bind(req).join();
        final decoded = rawBody.isEmpty
            ? <String, dynamic>{}
            : Map<String, dynamic>.from(jsonDecode(rawBody) as Map);
        requests.add((path: req.uri.path, body: decoded));

        final dynamic data = switch (req.uri.path) {
          '/api/v2/databases/users/password/check' => ['wordpress'],
          '/api/v2/databases/pg/users/password/check' => ['gitea'],
          '/api/v2/databases/pg/users/search' => [
              {
                'username': 'pg_app',
                'superUser': false,
                'protected': false,
                'databases': ['app_db'],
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
      api = DatabaseV2Api(
        DioClient(
          baseUrl: 'http://127.0.0.1:${server.port}',
          apiKey: 'TEST_TOKEN',
        ),
      );
    });

    tearDown(() async {
      await server.close(force: true);
    });

    test('calls MySQL password check and all 9 PG user/grant routes', () async {
      final mysqlCheck = await api.checkDatabaseUserPassword(
        const MysqlUserPasswordCheck(
          database: 'mysql-main',
          username: 'wp',
          host: '%',
          newHost: '127.0.0.1',
        ).toJson(),
      );
      expect(mysqlCheck.data, ['wordpress']);

      final users = await api.searchPostgresqlUsers('pg-main');
      expect(users.data?.single['username'], 'pg_app');

      await api.createPostgresqlUser({
        'database': 'pg-main',
        'username': 'reader',
        'password': 'c2VjcmV0',
        'superUser': false,
      });
      await api.updatePostgresqlUser({
        'database': 'pg-main',
        'username': 'reader',
        'description': 'ro',
        'superUser': false,
      });
      final pgCheck = await api.checkPostgresqlUserPassword({
        'database': 'pg-main',
        'username': 'reader',
      });
      expect(pgCheck.data, ['gitea']);
      await api.changePostgresqlUserPassword({
        'database': 'pg-main',
        'username': 'reader',
        'password': 'bmV3',
      });
      await api.savePostgresqlUserPassword({
        'database': 'pg-main',
        'username': 'reader',
        'password': 'bG9jYWw=',
      });
      await api.grantPostgresqlUser({
        'database': 'pg-main',
        'name': 'app_db',
        'username': 'reader',
      });
      await api.revokePostgresqlUser({
        'database': 'pg-main',
        'name': 'app_db',
        'username': 'reader',
      });
      await api.deletePostgresqlUser({
        'database': 'pg-main',
        'username': 'reader',
      });

      expect(
        requests.map((r) => r.path).toList(),
        [
          '/api/v2/databases/users/password/check',
          '/api/v2/databases/pg/users/search',
          '/api/v2/databases/pg/users',
          '/api/v2/databases/pg/users/update',
          '/api/v2/databases/pg/users/password/check',
          '/api/v2/databases/pg/users/password',
          '/api/v2/databases/pg/users/password/save',
          '/api/v2/databases/pg/grants',
          '/api/v2/databases/pg/grants/del',
          '/api/v2/databases/pg/users/del',
        ],
      );
      expect(requests.first.body['newHost'], '127.0.0.1');
    });
  });
}
