import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/shared/widgets/app_card.dart';

/// 键盘焦点环在真实组件上的呈现：按钮、输入框与可点击卡片在获得键盘焦点时
/// 描 2px 主色焦点环，未聚焦时不额外描边。
void main() {
  ThemeData lightTheme() => AppTheme.getLightTheme();

  testWidgets('FilledButton 键盘聚焦时 Material 外形带 2px 焦点环', (tester) async {
    final theme = lightTheme();
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Center(
            child: FilledButton(
              focusNode: focusNode,
              onPressed: () {},
              child: const Text('确定'),
            ),
          ),
        ),
      ),
    );
    focusNode.requestFocus();
    await tester.pumpAndSettle();

    final material = tester.widget<Material>(
      find.descendant(
        of: find.byType(FilledButton),
        matching: find.byType(Material),
      ).first,
    );
    final shape = material.shape! as StadiumBorder;
    expect(shape.side.color, AppTheme.focusRingColor(theme.colorScheme));
    expect(shape.side.width, AppTheme.focusRingWidth);
    expect(
      shape.side.strokeAlign,
      BorderSide.strokeAlignOutside,
      reason: '焦点环画在按钮边界外侧，主色填充按钮上仍可与页面底色形成对比',
    );

    focusNode.unfocus();
    await tester.pumpAndSettle();
    final unfocused = tester.widget<Material>(
      find.descendant(
        of: find.byType(FilledButton),
        matching: find.byType(Material),
      ).first,
    );
    expect((unfocused.shape! as StadiumBorder).side, BorderSide.none);
  });

  testWidgets('输入框键盘聚焦时使用 2px 焦点环描边', (tester) async {
    final theme = lightTheme();
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Center(
            child: TextField(
              focusNode: focusNode,
              decoration: const InputDecoration(labelText: '名称'),
            ),
          ),
        ),
      ),
    );
    focusNode.requestFocus();
    await tester.pumpAndSettle();

    final decorator = tester.widget<InputDecorator>(
      find.byType(InputDecorator),
    );
    final border = decorator.decoration.focusedBorder! as OutlineInputBorder;
    expect(border.borderSide.color, AppTheme.focusRingColor(theme.colorScheme));
    expect(border.borderSide.width, AppTheme.focusRingWidth);
  });

  testWidgets('AppCard 通过键盘 Tab 聚焦时描边转为 2px 焦点环', (tester) async {
    final theme = lightTheme();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Center(
            child: AppCard(title: '卡片标题', onTap: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Card cardWidget() => tester.widget<Card>(find.byType(Card));
    expect(
      (cardWidget().shape! as RoundedRectangleBorder).side.width,
      1,
      reason: '未聚焦时卡片保持 1px 常规描边',
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();

    final focusedSide =
        (cardWidget().shape! as RoundedRectangleBorder).side;
    expect(focusedSide.color, AppTheme.focusRingColor(theme.colorScheme));
    expect(focusedSide.width, AppTheme.focusRingWidth);

    final inkWell = tester.widget<InkWell>(
      find.descendant(of: find.byType(AppCard), matching: find.byType(InkWell)),
    );
    expect(inkWell.focusColor, AppTheme.focusOverlayColor(theme.colorScheme));
    expect(inkWell.onFocusChange, isNotNull);
  });
}
