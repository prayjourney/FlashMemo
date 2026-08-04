import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

/// 关于页面
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String _version = '1.0.0';

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final accentColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 68, 16, 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.of(context).size.height - 68 - 32,
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // 图标
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: accentColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            CupertinoIcons.layers_fill,
                            size: 36,
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(height: 16),
                        // 名称
                        Text(
                          'FlashMemo',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: isLight
                                ? AppTheme.lightTextPrimary
                                : AppTheme.darkTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        // 版本号
                        Text(
                          '版本 $_version',
                          style: TextStyle(
                            fontSize: 14,
                            color: isLight
                                ? AppTheme.lightTextSecondary
                                : AppTheme.darkTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 32),
                        // 介绍
                        Text(
                          'FlashMemo 是一款基于先进的重复记忆算法的单词闪卡学习应用，帮助你高效记忆英语单词。',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.6,
                            color: isLight
                                ? AppTheme.lightTextSecondary
                                : AppTheme.darkTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 24),
                        // 数据来源致谢
                        Text(
                          '例句数据来源于 Tatoeba（CC BY 2.0）',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            color: isLight
                                ? AppTheme.lightTextSecondary.withOpacity(0.7)
                                : AppTheme.darkTextSecondary.withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // 固定导航栏
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: isLight ? AppTheme.lightBackground : AppTheme.darkBackground,
                  border: Border(
                    bottom: BorderSide(
                      color: isLight ? const Color(0xFFD1D1D6) : const Color(0xFF48484A),
                      width: 1,
                    ),
                  ),
                ),
                child: SizedBox(
                  height: 40,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        '关于',
                        style: TextStyle(
                          fontSize: 15,
                          color: isLight
                              ? AppTheme.lightTextSecondary
                              : AppTheme.darkTextSecondary,
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: isLight
                                ? accentColor.withOpacity(0.08)
                                : Colors.white.withOpacity(0.08),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: Icon(
                              CupertinoIcons.back,
                              size: 18,
                              color: isLight
                                  ? accentColor
                                  : Colors.white,
                            ),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
