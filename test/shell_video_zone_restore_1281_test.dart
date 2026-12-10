// 空壳版影视区恢复（用户 2026-12-10 令：摘站点不摘影视区）。
//
// 旧口径「18 开关关 → 影视区整区隐藏」废止：顶栏影视入口常驻，
// 站表 18 关时只滤成人站；无站时空态指去市场装影视站点合集。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fqapp/pages/home_page.dart';
import 'package:fqapp/pages/home_provider.dart';
import 'package:fqapp/pages/video_page.dart';
import 'package:fqapp/services/api_client.dart';
import 'package:fqapp/services/midnight_gate.dart';
import 'package:fqapp/services/source_registry.dart';
import 'package:fqapp/widgets/home/home_tab_bar.dart';

/// 非成人用户导入影视站（py，第四路进统一表）。
const _plainSite = SourceEntry(
  id: 'user-plain-film',
  name: '测试影视',
  kind: SourceKind.pyImport,
  extra: {'contentType': 'video'},
);

/// 名带 🔞 的成人站（名判据）。
const _adultNamedSite = SourceEntry(
  id: 'user-adult-film',
  name: '🔞测试成人',
  kind: SourceKind.pyImport,
  extra: {'contentType': 'video'},
);

/// 成人登记表里的站（id 判据，名不带 🔞）。
const _adultRegistrySite = SourceEntry(
  id: 'seed_missav',
  name: '种子站',
  kind: SourceKind.pyImport,
  extra: {'builtin': true, 'contentType': 'video'},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() => MidnightGate.activated.value = false);

  group('visibleVideoZoneSites：18 关只滤成人站', () {
    test('关时非成人站照常列出，成人站（名/登记表）都不出', () {
      MidnightGate.activated.value = false;
      final sites = visibleVideoZoneSites([
        _plainSite,
        _adultNamedSite,
        _adultRegistrySite,
      ]);
      final ids = sites.map((site) => site.id).toList();
      expect(ids, contains('user-plain-film'));
      expect(ids, isNot(contains('user-adult-film')));
      expect(ids, isNot(contains('seed_missav')));
    });

    test('开时整表照常', () {
      MidnightGate.activated.value = true;
      final sites = visibleVideoZoneSites([
        _plainSite,
        _adultNamedSite,
        _adultRegistrySite,
      ]);
      final ids = sites.map((site) => site.id).toList();
      expect(
        ids,
        containsAll(['user-plain-film', 'user-adult-film', 'seed_missav']),
      );
    });

    test('关时空表仍为空', () {
      MidnightGate.activated.value = false;
      expect(visibleVideoZoneSites(const []), isEmpty);
    });
  });

  group('顶栏影视入口：18 关也常驻', () {
    Future<void> pumpTabBar(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                SliverPersistentHeader(
                  pinned: true,
                  delegate: HomeTabBarDelegate(
                    selectedIndex: 0,
                    onSelect: (_) {},
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('18 关：影视照常画出', (tester) async {
      MidnightGate.activated.value = false;
      await pumpTabBar(tester);
      expect(find.text('影视'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('18 开：影视照常画出', (tester) async {
      MidnightGate.activated.value = true;
      await pumpTabBar(tester);
      expect(find.text('影视'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('影视 tab 无站：空态指去市场装影视站点合集', (tester) async {
    MidnightGate.activated.value = false;
    SharedPreferences.setMockInitialValues({});
    // 先在真实异步里预热登记表：首页 initState 里 unawaited 的
    // _loadFilmSite 要等它，单测假时钟下它走不完，空态出不来。
    await tester.runAsync(() async {
      await SourceRegistry.instance.load();
    });
    await tester.binding.setSurfaceSize(const Size(320, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
    HomeNotifier testNotifier() => HomeNotifier(
      usesLocalTabs: true,
      homepageLoader:
          ({
            int tabType = 2,
            int offset = 0,
            String? sessionId,
          }) async => HomepagePage(
            items: const [],
            nextOffset: null,
            sessionId: null,
          ),
      searchLoader: (query, {int page = 1}) async => const [],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [homeProvider.overrideWith(testNotifier)],
        child: const MaterialApp(home: HomePage()),
      ),
    );
    // 首页在单测环境里永不静止（常驻轮播/定时器），不用 pumpAndSettle，
    // 改用有界 pump 等影视站装载完成。
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    final filmTab = find.byKey(const ValueKey('home_category_3'));
    await tester.ensureVisible(filmTab);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(filmTab);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('暂无影视站源'), findsOneWidget);
    expect(find.textContaining('影视站点合集'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
