import 'package:flutter/material.dart';

import 'actress_db_manage_page.dart';

/// 演员库未导入数据库时的空态＋导入引导（2026-12-10 导入数据库显示
/// 演员库批）。
///
/// 只在“没有可用导入库”时出现：不摆任何女优／作品／数字，不编造。
/// “导入数据库”进数据库管理页——在线导入（插件仓库的女优库数据
/// 库）与本地导入（.db／.sql 文件）都在那一页，进度与校验走
/// 既有导入链，本空态不另起一套导入口。
class ActressDbEmptyState extends StatelessWidget {
  const ActressDbEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          key: const ValueKey('actress-db-empty'),
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.people_outline, size: 48),
            const SizedBox(height: 16),
            const Text(
              '演员库还没有导入数据库',
              key: ValueKey('actress-db-empty-title'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            const Text(
              '导入女优库数据库后，这里显示女优和作品。\n支持在线导入（插件仓库的女优库数据库）或本地选择 .db / .sql 文件导入。',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const ValueKey('actress-db-empty-import'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ActressDbManagePage(),
                ),
              ),
              child: const Text('导入数据库'),
            ),
          ],
        ),
      ),
    );
  }
}

/// 空态整页（我的页“演员库”入口用）：与底栏页签内的空态同一份内容。
class ActressDbEmptyStatePage extends StatelessWidget {
  const ActressDbEmptyStatePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('演员库')),
      body: const ActressDbEmptyState(),
    );
  }
}
