import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/utils/logger.dart';
import '../../presentation/widgets/study_report_card.dart';

/// 学习报告分享服务
/// 负责将报告卡片渲染为图片并调用系统分享
class ShareReportService {
  final ScreenshotController _controller = ScreenshotController();

  ScreenshotController get controller => _controller;

  /// 生成并分享学习报告图片
  ///
  /// [context] 用于显示 SnackBar 提示
  /// [periodLabel] 报告周期标签，如 "本周学习报告"
  /// [totalWords] 学习单词总数
  /// [durationSeconds] 学习时长（秒）
  /// [streakDays] 连续打卡天数
  /// [studyDays] 学习天数
  /// [weeklyData] 近7天每日学习单词数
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
      // 捕获卡片为 PNG 图片，使用高 pixelRatio 保证清晰度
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
        pixelRatio: 3.0, // 3x 保证高清输出
        delay: const Duration(milliseconds: 200),
      );

      if (!context.mounted) return;

      if (imageBytes.isEmpty) {
        _showSnackBar(context, '生成图片失败');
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
        text: '$periodLabel · FlashMemo',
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
        } catch (_) {}
      });
    } catch (e, stackTrace) {
      AppLogger.e('分享报告失败', error: e, stackTrace: stackTrace);
      if (context.mounted) {
        _showSnackBar(context, '分享失败: $e');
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
