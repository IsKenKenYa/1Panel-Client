import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/features/websites/widgets/website_composer_form.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('Composer 表单呈现命令、用户与目录字段', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: const Scaffold(body: WebsiteComposerForm()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Composer command'), findsOneWidget);
    expect(find.text('Run as user'), findsOneWidget);
    expect(find.text('Working directory'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<String>), findsNWidgets(2));
    expect(find.byType(TextField), findsNWidgets(2));
  });
}
