import 'dart:async';

import 'package:flutter/foundation.dart';

import 'actress_db_source.dart';

/// 演员库“已导入可用数据库”状态（2026-12-10 导入数据库显示演员库批）。
///
/// 只认 [ActressDbSource.status] 的 `hasUsableLibrary`：激活记录在
/// ＋导入库文件在＋结构探针数得出作品（>0）才算有库——只认导入版，
/// 外置 .db 不算（定版口径：演员库只认导入版数据库；新装未导入
/// 数据库时只给空态／导入引导）。
///
/// 与 [ActressModuleGate]（市场演员库模块插件）脱钩：用户令是
/// “通过导入数据库显示演员库”，数据库包（市场 🔞女优库数据库／
/// 🔞女优库数据包、本地导入 .db 文件）本身就是导入动作；模块
/// 插件装没装不再决定演员库显不显示。模块门类本身保留，插件
/// 市场装载器仍照旧记账。
///
/// 变更来源：[ActressDbSource.revision]——导入成功（`markActivated`）、
/// 删除导入库（`deleteImported`）、切换选择都会＋1；本类监听到
/// 就重读一次状态。导入完成不用重启：`main.dart` 与我的页都
/// 监听 [hasLibrary]，值一变就地重画，底栏页签当场出现／消失。
class ActressDbPresence {
  ActressDbPresence({
    ActressDbSource? source,
    Future<ActressDbSourceStatus> Function()? statusLoader,
    Listenable? revision,
  }) : _loadStatusFn =
           statusLoader ?? (source ?? ActressDbSource.instance).status,
       _revision = revision ?? (source ?? ActressDbSource.instance).revision;

  static final ActressDbPresence instance = ActressDbPresence();

  final Future<ActressDbSourceStatus> Function() _loadStatusFn;
  final Listenable _revision;

  /// 当前有没有可用导入库。初值 false（未读到状态前按“没库”处理，
  /// 空态不摆假数据）。
  final ValueNotifier<bool> hasLibrary = ValueNotifier<bool>(false);

  bool _attached = false;
  bool _refreshing = false;
  bool _dirty = false;

  Future<ActressDbSourceStatus> _loadStatus() => _loadStatusFn();

  /// 开始监听：只挂一次；挂上的同时先读一次当前状态。
  void attach() {
    if (_attached) return;
    _attached = true;
    _revision.addListener(_onRevision);
    unawaited(refresh());
  }

  void detach() {
    if (!_attached) return;
    _attached = false;
    _revision.removeListener(_onRevision);
  }

  void _onRevision() => unawaited(refresh());

  /// 重读一次状态。读失败不翻面：保持上一次结论，不因一次
  /// transient 失败把已导入的页签闪掉（下次 revision 再来会重读）。
  Future<void> refresh() async {
    if (_refreshing) {
      _dirty = true;
      return;
    }
    _refreshing = true;
    try {
      final status = await _loadStatus();
      hasLibrary.value = status.hasUsableLibrary;
    } catch (_) {
      // 见方法注释：不翻面、不抛错。
    } finally {
      _refreshing = false;
      if (_dirty) {
        _dirty = false;
        unawaited(refresh());
      }
    }
  }
}
