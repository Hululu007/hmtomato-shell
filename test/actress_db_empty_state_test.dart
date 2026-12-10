import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fqapp/actress/actress_db_empty_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 导入数据库显示演员库批：空态＋导入引导单测。
/// 没导入数据库时只给空态＋导入引导，不摆任何女优／作品／数字。

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('空态文案与导入按钮', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ActressDbEmptyState())),
    );
    expect(find.text('演员库还没有导入数据库'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('actress-db-empty-import')),
      findsOneWidget,
    );
    expect(find.text('导入数据库'), findsOneWidget);
    // 不编造：空态里没有任何女优名、作品数、假数字。
    expect(find.textContaining('部作品'), findsNothing);
    expect(find.textContaining('位女优'), findsNothing);
  });

  testWidgets('“导入数据库”按钮可用（点通进管理页不在单测里做：管理页真源层'
      '在 flutter test 里挂起 5 秒定时器，见双库批的假件口径；本按钮只是'
      '一条 MaterialPageRoute 到 ActressDbManagePage，靠 analyze 验类型）', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ActressDbEmptyState())),
    );
    final button = tester.widget<FilledButton>(
      find.byKey(const ValueKey('actress-db-empty-import')),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('空态整页带“演员库”标题', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ActressDbEmptyStatePage()));
    expect(find.text('演员库'), findsOneWidget);
    expect(find.text('演员库还没有导入数据库'), findsOneWidget);
  });
}
