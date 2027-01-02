import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/utils/logger.dart';
import '../../presentation/widgets/study_report_card.dart';
import '../../../l10n/app_text.dart';

/// 学习报告分享服务
/// 负责将报告卡片渲染为图片、保存本地、调用系统分享
class ShareReportService {
  final ScreenshotController _controller = ScreenshotController();

  ScreenshotController get controller => _controller;

  /// 生成报告图片字节
  Future<List<int>> generateImageBytes({
    required BuildContext context,
    required String periodLabel,
    required int totalWords,
    required int durationSeconds,
    required int streakDays,
    required int studyDays,
    required List<int> weeklyData,
  }) async {
    final imageBytes = await _controller.captureFromWidget(
      StudyReportCard(
        periodLabel: periodLabel,
        totalWords: totalWords,
        durationSeconds: durationSeconds,
        streakDays: streakDays,
        studyDays: studyDays,
        weeklyData: weeklyData,
      ),
      context: context,
      pixelRatio: 3.0,
      delay: const Duration(milliseconds: 200),
    );
    return imageBytes;
  }

  /// 保存报告图片到本地文件，返回文件路径
  Future<String?> saveReport({
    required BuildContext context,
    required String periodLabel,
    required int totalWords,
    required int durationSeconds,
    required int streakDays,
    required int studyDays,
    required List<int> weeklyData,
  }) async {
    try {
      final imageBytes = await generateImageBytes(
        context: context,
        periodLabel: periodLabel,
        totalWords: totalWords,
        durationSeconds: durationSeconds,
        streakDays: streakDays,
        studyDays: studyDays,
        weeklyData: weeklyData,
      );

      if (!context.mounted) return null;

      if (imageBytes.isEmpty) {
        _showSnackBar(context, tr('生成图片失败'));
        return null;
      }

      final dir = await getApplicationDocumentsDirectory();
      final fileName =
          'flashmemo_report_${DateTime.now().millisecondsSinceEpoch}.png';
      final filePath = '${dir.path}/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(imageBytes);

      AppLogger.i('报告已保存: $filePath');
      return filePath;
    } catch (e, stackTrace) {
      AppLogger.e('保存报告失败', error: e, stackTrace: stackTrace);
      if (context.mounted) {
        _showSnackBar(context, tr('保存失败: {error}', {'error': '$e'}));
      }
      return null;
    }
  }

  /// 生成并分享学习报告图片
  Future<void> shareReport({
    required BuildContext context,
    required String periodLabel,
    required int totalWords,
    required int durationSeconds,
    required int streakDays,
    required int studyDays,
    required List<int> weeklyData,
  }) async {
    try {
      final imageBytes = await generateImageBytes(
        context: context,
        periodLabel: periodLabel,
        totalWords: totalWords,
        durationSeconds: durationSeconds,
        streakDays: streakDays,
        studyDays: studyDays,
        weeklyData: weeklyData,
      );

      if (!context.mounted) return;

      if (imageBytes.isEmpty) {
        _showSnackBar(context, tr('生成图片失败'));
        return;
      }

      // 保存到临时文件
      final tempDir = await getTemporaryDirectory();
      final fileName =
          'flashmemo_report_${DateTime.now().millisecondsSinceEpoch}.png';
      final filePath = '${tempDir.path}/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(imageBytes);

      if (!context.mounted) return;

      // 调用系统分享
      final result = await Share.shareXFiles(
        [XFile(filePath)],
        text: tr('{period} · 闪卡单词 FlashMemo', {'period': periodLabel}),
      );

      if (result.status == ShareResultStatus.success) {
        AppLogger.i('分享报告成功');
      }

      // 清理临时文件（延迟执行，避免分享未完成就被删）
      Future.delayed(const Duration(minutes: 5), () async {
        try {
          if (await file.exists()) {
            await file.delete();
          }
        } catch (e, stackTrace) {
          AppLogger.w('清理临时分享文件失败', error: e, stackTrace: stackTrace);
        }
      });
    } catch (e, stackTrace) {
      AppLogger.e('分享报告失败', error: e, stackTrace: stackTrace);
      if (context.mounted) {
        _showSnackBar(context, tr('分享失败: {error}', {'error': '$e'}));
      }
    }
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
