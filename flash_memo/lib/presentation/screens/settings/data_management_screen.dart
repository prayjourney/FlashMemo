import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../domain/services/data_transfer_service.dart';
import '../../widgets/app_ui.dart';
import '../../../../l10n/app_text.dart';

/// 数据管理页面：CSV 导入导出与全量备份恢复
class DataManagementScreen extends ConsumerStatefulWidget {
  const DataManagementScreen({super.key});

  @override
  ConsumerState<DataManagementScreen> createState() =>
      _DataManagementScreenState();
}

class _DataManagementScreenState extends ConsumerState<DataManagementScreen> {
  final DataTransferService _service = DataTransferService.instance;

  DataStats? _stats;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final stats = await _service.getDataStats();
    if (mounted) setState(() => _stats = stats);
  }

  String _stamp() {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}';
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.red : AppTheme.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _exportCsv() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final content = await _service.exportWordsCsv();
      final bytes = utf8.encode(content);
      final path = await FileSaver.instance.saveAs(
        name: 'FlashMemo_单词_${_stamp()}',
        bytes: bytes,
        ext: '.csv',
        mimeType: MimeType.csv,
      );
      if (path == null) {
        _showMessage(tr('已取消导出'), isError: true);
      } else {
        // file_saver 的 Windows 实现只返回路径，需自行落盘
        await File(path).writeAsBytes(bytes);
        AppLogger.i('CSV 已保存到: $path');
        _showMessage(tr('单词 CSV 已导出'));
      }
    } catch (e, stackTrace) {
      AppLogger.e('导出 CSV 失败', error: e, stackTrace: stackTrace);
      _showMessage(tr('导出失败：{error}', {'error': '$e'}), isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _exportBackup() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final content = await _service.exportBackupJson();
      final bytes = utf8.encode(content);
      final path = await FileSaver.instance.saveAs(
        name: 'FlashMemo_备份_${_stamp()}',
        bytes: bytes,
        ext: '.json',
        mimeType: MimeType.json,
      );
      if (path == null) {
        _showMessage(tr('已取消导出'), isError: true);
      } else {
        // file_saver 的 Windows 实现只返回路径，需自行落盘
        await File(path).writeAsBytes(bytes);
        AppLogger.i('备份已保存到: $path');
        _showMessage(tr('全量备份已导出'));
      }
    } catch (e, stackTrace) {
      AppLogger.e('导出备份失败', error: e, stackTrace: stackTrace);
      _showMessage(tr('导出失败：{error}', {'error': '$e'}), isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _importCsv() async {
    if (_isBusy) return;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
      withData: false,
    );
    if (result == null || result.files.single.path == null) return;

    setState(() => _isBusy = true);
    try {
      final content = await File(result.files.single.path!).readAsString();
      final importResult = await _service.importWordsCsv(content);
      await _loadStats();
      if (importResult.imported > 0) {
        _showMessage(
          importResult.skipped > 0
              ? tr('导入 {count} 个单词，跳过重复 {skipped} 个', {
                  'count': '${importResult.imported}',
                  'skipped': '${importResult.skipped}',
                })
              : tr('导入 {count} 个单词', {
                  'count': '${importResult.imported}',
                }),
        );
      } else {
        _showMessage(
          tr('没有新增单词（重复 {skipped}，无效 {invalid}）', {
            'skipped': '${importResult.skipped}',
            'invalid': '${importResult.invalid}',
          }),
          isError: true,
        );
      }
    } catch (e, stackTrace) {
      AppLogger.e('导入 CSV 失败', error: e, stackTrace: stackTrace);
      _showMessage(tr('导入失败：{error}', {'error': '$e'}), isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<bool> _confirmRestore() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          title: Text(tr('恢复全量备份')),
          content: Text(
            tr('恢复将清空当前所有单词本、单词、复习进度与设置，并用备份文件覆盖。此操作不可撤销，建议先导出一份当前备份。'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(tr('取消')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              child: Text(tr('确认恢复')),
            ),
          ],
        );
      },
    );
    return confirmed == true;
  }

  Future<void> _restoreBackup() async {
    if (_isBusy) return;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: false,
    );
    if (result == null || result.files.single.path == null) return;
    if (!mounted || !await _confirmRestore()) return;

    setState(() => _isBusy = true);
    try {
      final content = await File(result.files.single.path!).readAsString();
      final restoreResult = await _service.restoreBackupJson(content);
      await _loadStats();
      _showMessage(tr('恢复成功，共 {count} 条记录', {'count': '${restoreResult.restoredRows}'}));
    } catch (e, stackTrace) {
      AppLogger.e('恢复备份失败', error: e, stackTrace: stackTrace);
      _showMessage(tr('恢复失败：{error}', {'error': '$e'}), isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppSubPageScaffold(
      title: tr('数据管理'),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSectionHeader(
                  tr('数据概览'),
                  padding: EdgeInsets.fromLTRB(4, 4, 4, 8),
                ),
                _buildOverviewCard(),
                AppSectionHeader(tr('导出')),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      AppListRow(
                        leading: const AppIconBadge(
                          icon: CupertinoIcons.square_arrow_down,
                          color: AppTheme.blue,
                        ),
                        title: tr('导出单词 CSV'),
                        subtitle: tr('含释义、音标、例句与笔记，可用 Excel 打开或再次导入'),
                        onTap: _isBusy ? null : _exportCsv,
                      ),
                      AppListRow(
                        showDivider: false,
                        leading: const AppIconBadge(
                          icon: CupertinoIcons.archivebox_fill,
                          color: AppTheme.green,
                        ),
                        title: tr('导出全量备份'),
                        subtitle: tr('包含单词本、复习进度、学习记录与设置'),
                        onTap: _isBusy ? null : _exportBackup,
                      ),
                    ],
                  ),
                ),
                AppSectionHeader(tr('导入与恢复')),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      AppListRow(
                        leading: const AppIconBadge(
                          icon: CupertinoIcons.square_arrow_up,
                          color: AppTheme.orange,
                        ),
                        title: tr('导入单词 CSV'),
                        subtitle: tr('支持 term,phonetic,definition,example 格式，自动去重'),
                        onTap: _isBusy ? null : _importCsv,
                      ),
                      AppListRow(
                        showDivider: false,
                        leading: const AppIconBadge(
                          icon: CupertinoIcons.refresh,
                          color: AppTheme.red,
                        ),
                        title: tr('从备份恢复'),
                        subtitle: tr('用 JSON 备份覆盖当前数据，恢复前需确认'),
                        onTap: _isBusy ? null : _restoreBackup,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: Text(
                    tr('当前数据库版本：v{version}', {'version': '${AppConstants.databaseVersion}'}),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppTheme.textSecondary(context),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          if (_isBusy)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.25),
                child: const Center(child: CupertinoActivityIndicator()),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOverviewCard() {
    final theme = Theme.of(context);
    final stats = _stats;
    final items = <(String, String)>[
      (tr('单词本'), '${stats?.decks ?? '-'}'),
      (tr('单词'), '${stats?.words ?? '-'}'),
      (tr('复习记录'), '${stats?.reviews ?? '-'}'),
      (tr('学习日志'), '${stats?.studyLogs ?? '-'}'),
    ];
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
      child: Column(
        children: [
          Row(
            children: items.take(2).map((item) => Expanded(child: _statItem(theme, item))).toList(),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: AppHairline(),
          ),
          Row(
            children: items.skip(2).map((item) => Expanded(child: _statItem(theme, item))).toList(),
          ),
        ],
      ),
    );
  }

  Widget _statItem(ThemeData theme, (String, String) item) {
    return Column(
      children: [
        Text(
          item.$2,
          style: theme.textTheme.titleLarge?.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          item.$1,
          style: theme.textTheme.labelSmall?.copyWith(
            color: AppTheme.textSecondary(context),
          ),
        ),
      ],
    );
  }
}
