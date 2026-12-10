import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fqapp/actress/actress_db_presence.dart';
import 'package:fqapp/actress/actress_db_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 导入数据库显示演员库批：[ActressDbPresence] 单测。
/// 只认 [ActressDbSource.status] 的 hasUsableLibrary；revision 一变
/// 就重读；读失败不翻面。

ActressDbSourceStatus usableStatus() => ActressDbSourceStatus(
  selection: ActressDbSlot.imported,
  effectiveSlot: ActressDbSlot.imported,
  effectivePath: '/tmp/actress.db',
  fellBack: false,
  external: const ActressDbSlotInfo(
    slot: ActressDbSlot.external,
    dbPath: '',
    exists: false,
  ),
  imported: const ActressDbSlotInfo(
    slot: ActressDbSlot.imported,
    dbPath: '/tmp/actress.db',
    exists: true,
    sizeBytes: 1234,
  ),
  activation: const ActressDbActivation(origin: 'import'),
);

ActressDbSourceStatus unusableStatus() => ActressDbSourceStatus(
  selection: ActressDbSlot.external,
  effectiveSlot: ActressDbSlot.external,
  effectivePath: '',
  fellBack: false,
  external: const ActressDbSlotInfo(
    slot: ActressDbSlot.external,
    dbPath: '',
    exists: false,
  ),
  imported: const ActressDbSlotInfo(
    slot: ActressDbSlot.imported,
    dbPath: '/tmp/actress.db',
    exists: false,
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ActressDbPresence（注入加载器）', () {
    late ValueNotifier<int> revision;
    late ActressDbSourceStatus current;
    late int loadCalls;
    late ActressDbPresence presence;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      revision = ValueNotifier<int>(0);
      current = unusableStatus();
      loadCalls = 0;
      presence = ActressDbPresence(
        statusLoader: () async {
          loadCalls++;
          return current;
        },
        revision: revision,
      );
    });

    tearDown(() {
      presence.detach();
      revision.dispose();
      presence.hasLibrary.dispose();
    });

    test('初值 false；attach 后读到可用变 true', () async {
      current = usableStatus();
      expect(presence.hasLibrary.value, isFalse);
      presence.attach();
      // attach 内是 unawaited 的 refresh：等它落定再断言。
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(presence.hasLibrary.value, isTrue);
    });

    test('revision 一变就重读：可用变不可用', () async {
      current = usableStatus();
      presence.attach();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(presence.hasLibrary.value, isTrue);
      current = unusableStatus();
      revision.value = revision.value + 1;
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(presence.hasLibrary.value, isFalse);
    });

    test('读状态失败不翻面：保持上一次结论', () async {
      current = usableStatus();
      presence.attach();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(presence.hasLibrary.value, isTrue);
      // 加载器改抛错，再 bump revision：值仍为 true。
      final failing = ActressDbPresence(
        statusLoader: () async => throw StateError('读库失败'),
        revision: revision,
      );
      failing.hasLibrary.value = true;
      failing.attach();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(failing.hasLibrary.value, isTrue);
      failing.detach();
      failing.hasLibrary.dispose();
    });

    test('attach 只挂一次：重复 attach 不重复读初始状态', () async {
      presence.attach();
      presence.attach();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(loadCalls, 1);
    });
  });

  group('ActressDbPresence（真来源层接线）', () {
    late Directory tempDir;
    late String importedDb;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      tempDir = Directory.systemTemp.createTempSync('actress_presence_');
      importedDb = '${tempDir.path}/actress/女优库.db';
      Directory('${tempDir.path}/actress').createSync(recursive: true);
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    ActressDbSource fakeSource() => ActressDbSource(
      externalPath: () async => '',
      importedPath: () async => importedDb,
      worksCounter: (_) async => 42,
      isIOS: () => false,
    );

    test('没文件时 false；写文件＋激活后 true；删库后 false', () async {
      final source = fakeSource();
      final presence = ActressDbPresence(source: source);
      addTearDown(() {
        presence.detach();
        presence.hasLibrary.dispose();
      });
      presence.attach();
      await presence.refresh();
      expect(presence.hasLibrary.value, isFalse);

      File(importedDb).writeAsBytesSync(<int>[0x53, 0x51, 0x4c, 0x69, 0x74]);
      await source.markActivated(origin: 'import');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(presence.hasLibrary.value, isTrue);

      await source.deleteImported();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(presence.hasLibrary.value, isFalse);
    });
  });
}
