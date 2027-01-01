// FlashMemo 基础 Widget 测试

import 'package:flash_memo/presentation/widgets/app_ui.dart';
import 'package:flash_memo/presentation/widgets/empty_state_widget.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('EmptyStateWidget 展示标题、描述与操作按钮', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmptyStateWidget(
            icon: CupertinoIcons.folder,
            title: '还没有单词本',
            description: '去创建一个单词本',
            iconColor: Colors.blue,
            action: AppPrimaryButton(
              label: '创建',
              onPressed: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('还没有单词本'), findsOneWidget);
    expect(find.text('去创建一个单词本'), findsOneWidget);
    expect(find.text('创建'), findsOneWidget);
  });

  testWidgets('AppPrimaryButton 点击触发回调一次', (WidgetTester tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppPrimaryButton(
            label: '开始学习',
            onPressed: () => taps++,
          ),
        ),
      ),
    );

    await tester.tap(find.text('开始学习'));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('AppPrimaryButton 禁用时不触发回调', (WidgetTester tester) async {
    var taps = 0;
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AppPrimaryButton(
            label: '开始学习',
            onPressed: null,
          ),
        ),
      ),
    );

    await tester.tap(find.text('开始学习'));
    await tester.pump();
    expect(taps, 0);
  });
}
