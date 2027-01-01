import 'package:flash_memo/core/utils/error_handler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppErrorHandler.formatEntry', () {
    test('包含时间戳、来源、错误信息与堆栈', () {
      final stack = StackTrace.fromString('#0      test (file.dart:1:1)');
      final entry = AppErrorHandler.formatEntry(
        Exception('boom'),
        stack,
        source: 'Zone',
      );

      expect(
        entry,
        matches(RegExp(r'^\[\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\]\[Zone\] Exception: boom')),
      );
      expect(entry, contains('#0      test (file.dart:1:1)'));
    });

    test('无堆栈时只输出一行错误信息', () {
      final entry = AppErrorHandler.formatEntry('plain error', null);
      expect(entry.trim().split('\n').length, 1);
      expect(entry, contains('[unknown] plain error'));
    });
  });

  group('AppErrorHandler.record', () {
    test('无宿主环境时静默降级不抛出异常', () {
      expect(
        () => AppErrorHandler.record(
          StateError('test error'),
          StackTrace.current,
          source: 'test',
        ),
        returnsNormally,
      );
    });
  });
}
