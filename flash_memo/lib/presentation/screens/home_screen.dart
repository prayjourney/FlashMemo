import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/theme_provider.dart';
import 'deck/deck_list_screen.dart';
import 'settings/settings_screen.dart';
import 'stats/stats_screen.dart';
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
    StatsScreen(),
    SettingsScreen(),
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
      icon: Icon(CupertinoIcons.chart_bar_fill),
      label: '统计',
    ),
    BottomNavigationBarItem(
      icon: Icon(CupertinoIcons.settings),
      label: '设置',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final themeNotifier = ref.read(themeProvider.notifier);
    final brightness = themeNotifier.getBrightness(context);
    final isLight = brightness == Brightness.light;

    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isLight
              ? Colors.white.withOpacity(0.8)
              : const Color(0xFF2C2C2E).withOpacity(0.8),
          border: Border(
            top: BorderSide(
              color: isLight
                  ? Colors.black.withOpacity(0.05)
                  : Colors.white.withOpacity(0.05),
              width: 0.5,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          items: _items,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedFontSize: 11,
          unselectedFontSize: 11,
        ),
      ),
    );
  }
}
