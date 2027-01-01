import 'package:flash_memo/core/constants/app_constants.dart';
import 'package:flash_memo/core/utils/sm2_algorithm.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SM2Algorithm.calculate', () {
    test('首次答对：间隔 1 天、状态 learning', () {
      final result = SM2Algorithm.calculate(
        interval: 0,
        repetitions: 0,
        easeFactor: 2.5,
        quality: 4,
      );

      expect(result['repetitions'], 1);
      expect(result['interval'], 1);
      expect(result['status'], 'learning');
      // quality=4 时 easeFactor 不变
      expect(result['easeFactor'], closeTo(2.5, 1e-9));
    });

    test('第二次答对：间隔固定为 6 天、状态 review', () {
      final result = SM2Algorithm.calculate(
        interval: 1,
        repetitions: 1,
        easeFactor: 2.5,
        quality: 4,
      );

      expect(result['repetitions'], 2);
      expect(result['interval'], 6);
      expect(result['status'], 'review');
    });

    test('第三次答对：间隔按当前间隔 × 新 easeFactor 计算', () {
      final result = SM2Algorithm.calculate(
        interval: 6,
        repetitions: 2,
        easeFactor: 2.5,
        quality: 4,
      );

      expect(result['repetitions'], 3);
      expect(result['interval'], 15); // (6 * 2.5).round()
      expect(result['status'], 'review');
    });

    test('完美掌握（quality=5）会提升 easeFactor', () {
      final result = SM2Algorithm.calculate(
        interval: 1,
        repetitions: 1,
        easeFactor: 2.5,
        quality: 5,
      );

      expect(result['easeFactor'], closeTo(2.6, 1e-9));
      expect(result['interval'], 6);
    });

    test('答错（quality < 3）重置进度并标记 relearn', () {
      final result = SM2Algorithm.calculate(
        interval: 20,
        repetitions: 4,
        easeFactor: 2.5,
        quality: 1,
      );

      expect(result['repetitions'], 0);
      expect(result['interval'], 1);
      expect(result['status'], 'relearn');
      // 2.5 + (0.1 - 4 * (0.08 + 4 * 0.02)) = 1.96
      expect(result['easeFactor'], closeTo(1.96, 1e-9));
    });

    test('easeFactor 不会低于最小下限', () {
      final result = SM2Algorithm.calculate(
        interval: 1,
        repetitions: 0,
        easeFactor: 1.3,
        quality: 1,
      );

      expect(result['easeFactor'], AppConstants.minEaseFactor);
      expect(result['easeFactor'], 1.3);
    });

    test('长时间答错后 easeFactor 始终被钳制在 1.3', () {
      var easeFactor = 2.5;
      for (var i = 0; i < 20; i++) {
        final result = SM2Algorithm.calculate(
          interval: 1,
          repetitions: 0,
          easeFactor: easeFactor,
          quality: 1,
        );
        easeFactor = result['easeFactor'] as double;
      }
      expect(easeFactor, AppConstants.minEaseFactor);
    });
  });

  group('SM2Algorithm.qualityFromRating', () {
    test('四档评级映射到 quality', () {
      expect(SM2Algorithm.qualityFromRating('again'), 1);
      expect(SM2Algorithm.qualityFromRating('hard'), 2);
      expect(SM2Algorithm.qualityFromRating('good'), 4);
      expect(SM2Algorithm.qualityFromRating('easy'), 5);
    });

    test('未知评级回退为 3', () {
      expect(SM2Algorithm.qualityFromRating('unknown'), 3);
    });
  });

  group('SM2Algorithm 工具方法', () {
    test('calculateNextReviewDate 按间隔天数顺延', () {
      final before = DateTime.now();
      final next = SM2Algorithm.calculateNextReviewDate(3);
      final diff = next.difference(before);
      expect(diff.inDays, 3);
    });

    test('formatDateTime 补齐两位月日时分秒', () {
      final formatted = SM2Algorithm.formatDateTime(
        DateTime(2027, 1, 2, 3, 4, 5),
      );
      expect(formatted, '2027-01-02 03:04:05');
    });
  });
}
