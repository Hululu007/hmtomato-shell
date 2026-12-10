import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fqapp/models/media_item.dart';
import 'package:fqapp/pages/home_provider.dart';
import 'package:fqapp/services/home_feed_cache.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

// 漫画 tab 站源兜底（2026-12-10 空壳 12.81 真机报障：漫画页
// 「网络异常」打不开）。
//
// 定根：漫画是顶栏里唯一没有 tab_type 的分类，没有首页流，唯一数据路
// 是核心搜索（/api/v1/search?query=漫画&tab_type=8）；核心不可达时
// Dart 侧即 SocketException，整页死在错误页上。兜底：搜索抛错或回空
// 时，用站源直取（核心漫画站 + 登记的成人漫画源，同成人漫画轨道那
// 路，不走核心搜索）顶上去；兜底也空时才把原错原样透传。
void main() {
  setUpAll(() async {
    final directory = await Directory.systemTemp.createTemp(
      'fqapp-home-manga-fallback-test-',
    );
    Hive.init(directory.path);
  });

  tearDown(() async {
    await Hive.close();
    HomeFeedCache.hiveReady = false;
  });

  MediaItem item(String id) => MediaItem(
    id: id,
    title: id,
    cover: '',
    author: '',
    badge: '',
    ep: '',
    kind: 'manga',
  );

  Future<void> loadTab(HomeNotifier notifier, int tabIndex) async {
    notifier.selectTab(tabIndex);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  test('漫画搜索抛 SocketException 时兜底内容顶上，不显示错误页', () async {
    var fallbackCalled = false;
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final provider = NotifierProvider<HomeNotifier, HomeState>(
      () => HomeNotifier(
        mangaSearchLoader: ({int offset = 0}) async {
          throw const SocketException('Connection refused');
        },
        mangaFallbackLoader: () async {
          fallbackCalled = true;
          return [item('fallback-a'), item('fallback-b')];
        },
      ),
    );
    final notifier = container.read(provider.notifier);
    await loadTab(notifier, HomeNotifier.tabs.indexOf('漫画'));
    expect(fallbackCalled, isTrue);
    final state = container.read(provider);
    expect(state.error, isNull);
    expect(state.items.map((e) => e.id), ['fallback-a', 'fallback-b']);
    expect(state.items.every((e) => e.kind == 'manga'), isTrue);
  });

  test('漫画搜索抛错且兜底为空时原错透传，仍显示网络异常', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final provider = NotifierProvider<HomeNotifier, HomeState>(
      () => HomeNotifier(
        mangaSearchLoader: ({int offset = 0}) async {
          throw const SocketException('Connection refused');
        },
        mangaFallbackLoader: () async => const <MediaItem>[],
      ),
    );
    final notifier = container.read(provider.notifier);
    await loadTab(notifier, HomeNotifier.tabs.indexOf('漫画'));
    final state = container.read(provider);
    expect(state.items, isEmpty);
    expect(state.error, '网络连接异常，请稍后重试');
  });

  test('漫画搜索回空时兜底内容顶上', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final provider = NotifierProvider<HomeNotifier, HomeState>(
      () => HomeNotifier(
        mangaSearchLoader: ({int offset = 0}) async => const <SearchTab>[],
        mangaFallbackLoader: () async => [item('fallback-a')],
      ),
    );
    final notifier = container.read(provider.notifier);
    await loadTab(notifier, HomeNotifier.tabs.indexOf('漫画'));
    final state = container.read(provider);
    expect(state.error, isNull);
    expect(state.items.map((e) => e.id), ['fallback-a']);
  });

  test('漫画搜索正常回内容时不走兜底', () async {
    var fallbackCalled = false;
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final provider = NotifierProvider<HomeNotifier, HomeState>(
      () => HomeNotifier(
        mangaSearchLoader: ({int offset = 0}) async => [
          SearchTab(title: '漫画', items: [item('search-a')]),
        ],
        mangaFallbackLoader: () async {
          fallbackCalled = true;
          return [item('fallback-a')];
        },
      ),
    );
    final notifier = container.read(provider.notifier);
    await loadTab(notifier, HomeNotifier.tabs.indexOf('漫画'));
    expect(fallbackCalled, isFalse);
    expect(
      container.read(provider).items.map((e) => e.id),
      ['search-a'],
    );
  });

  test('非漫画 tab 搜索抛错时不走漫画兜底，原错透传', () async {
    var fallbackCalled = false;
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final provider = NotifierProvider<HomeNotifier, HomeState>(
      () => HomeNotifier(
        homepageLoader:
            ({
              int tabType = 2,
              int offset = 0,
              String? sessionId,
            }) async {
              throw const SocketException('Connection refused');
            },
        searchLoader: (query, {int page = 1}) async {
          throw const SocketException('Connection refused');
        },
        mangaFallbackLoader: () async {
          fallbackCalled = true;
          return [item('fallback-a')];
        },
      ),
    );
    final notifier = container.read(provider.notifier);
    await loadTab(notifier, HomeNotifier.tabs.indexOf('小说'));
    expect(fallbackCalled, isFalse);
    final state = container.read(provider);
    expect(state.items, isEmpty);
    expect(state.error, '网络连接异常，请稍后重试');
  });
}
