import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_provider.dart';
import 'deck/deck_list_screen.dart';
import 'deck/dictionary_search_screen.dart';
import 'profile/profile_screen.dart';
import 'study/study_setup_screen.dart';

/// 主页
/// 底部导航栏包含四个 Tab：学习、单词本、统计、设置
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    StudySetupScreen(),
    DeckListScreen(),
    DictionarySearchScreen(),
    ProfileScreen(),
  ];

  final List<BottomNavigationBarItem> _items = const [
    BottomNavigationBarItem(
      icon: Icon(CupertinoIcons.book_fill),
      label: '学习',
    ),
    BottomNavigationBarItem(
      icon: Icon(CupertinoIcons.folder_fill),
      label: '单词本',
    ),
    BottomNavigationBarItem(
      icon: Icon(CupertinoIcons.search),
      label: '查词',
    ),
    BottomNavigationBarItem(
      icon: Icon(CupertinoIcons.person_fill),
      label: '我的',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeNotifier = ref.read(themeProvider.notifier);
    final brightness = themeNotifier.getBrightness(context);
    final isLight = brightness == Brightness.light;
    final isMinimal = ref.watch(themeProvider).themeMode == AppThemeMode.minimal;

    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              color: isLight
                  ? AppTheme.lightSurface.withOpacity(0.75)
                  : AppTheme.darkSurface.withOpacity(0.75),
              border: Border(
                top: BorderSide(
                  color: isLight
                      ? Colors.black.withOpacity(0.06)
                      : Colors.white.withOpacity(0.06),
                  width: 0.5,
                ),
              ),
            ),
            child: SafeArea(
              child: SizedBox(
                height: 56,
                child: Row(
                  children: List.generate(_items.length, (index) {
                    final isSelected = _currentIndex == index;
                    final item = _items[index];
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _currentIndex = index),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              (item.icon as Icon).icon,
                              size: isSelected ? 22 : 20,
                              color: isSelected
                                  ? (isMinimal
                                      ? theme.colorScheme.primary.withOpacity(0.7)
                                      : theme.colorScheme.primary)
                                  : (isLight
                                      ? AppTheme.lightTextSecondary
                                      : AppTheme.darkTextSecondary),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.label!,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isSelected
                                    ? (isMinimal
                                        ? theme.colorScheme.primary.withOpacity(0.7)
                                        : theme.colorScheme.primary)
                                    : (isLight
                                        ? AppTheme.lightTextSecondary
                                        : AppTheme.darkTextSecondary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
