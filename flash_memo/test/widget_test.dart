// FlashMemo 基础 Widget 测试

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flash_memo/app.dart';

void main() {
  testWidgets('App launches smoke test', (WidgetTester tester) async {
    // 构建应用并触发一帧
    await tester.pumpWidget(
      const ProviderScope(
        child: FlashMemoApp(),
      ),
    );

    // 验证应用标题
    expect(find.text('FlashMemo'), findsOneWidget);
  });
}
