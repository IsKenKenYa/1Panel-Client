import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/features/databases/widgets/database_pg_user_cards_widget.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';

void main() {
  group('PostgreSQL user & MySQL password check models', () {
    test('PostgresqlUser round-trips JSON including protected and databases', () {
      const user = PostgresqlUser(
        username: 'app_reader',
        password: 'secret',
        description: 'read only',
        superUser: false,
        protected: true,
        databases: ['app_db', 'audit_db'],
      );
      final decoded = PostgresqlUser.fromJson(user.toJson());
      expect(decoded, equals(user));
    });

    test('MysqlUserPasswordCheck serializes required newHost', () {
      const req = MysqlUserPasswordCheck(
        database: 'mysql-main',
        username: 'wp_user',
        host: '%',
        newHost: '127.0.0.1',
      );
      expect(req.toJson(), {
        'database': 'mysql-main',
        'username': 'wp_user',
        'host': '%',
        'newHost': '127.0.0.1',
      });
      expect(MysqlUserPasswordCheck.fromJson(req.toJson()), equals(req));
    });

    test('PostgresqlUserGrantRequest round-trips JSON', () {
      const req = PostgresqlUserGrantRequest(
        database: 'pg-main',
        name: 'app_db',
        username: 'app_user',
      );
      expect(PostgresqlUserGrantRequest.fromJson(req.toJson()), equals(req));
    });
  });

  testWidgets('DatabasePgUserListCardWidget guards protected users and revokes grants',
      (tester) async {
    var created = false;
    String? revokedDb;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DatabasePgUserListCardWidget(
            users: const [
              PostgresqlUser(
                username: 'postgres',
                superUser: true,
                protected: true,
              ),
              PostgresqlUser(
                username: 'app_user',
                description: 'service account',
                databases: ['app_db'],
              ),
            ],
            onCreate: () => created = true,
            onEdit: (_) {},
            onChangePassword: (_) {},
            onSavePassword: (_) {},
            onGrant: (_) {},
            onRevoke: (_, db) => revokedDb = db,
            onDelete: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('受保护'), findsOneWidget);
    expect(find.text('app_db'), findsOneWidget);
    expect(find.byType(PopupMenuButton<String>), findsOneWidget);

    await tester.tap(find.text('创建'));
    await tester.pump();
    expect(created, isTrue);

    await tester.tap(find.byTooltip('撤销授权'));
    await tester.pump();
    expect(revokedDb, 'app_db');
  });
}
