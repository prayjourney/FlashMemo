import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/home_tab_provider.dart';
import '../widgets/app_ui.dart';
import 'deck/deck_list_screen.dart';
import 'deck/dictionary_search_screen.dart';
import 'profile/profile_screen.dart';
import 'study/study_setup_screen.dart';
import '../../../l10n/app_text.dart';

/// 主页
/// 底部导航栏包含四个 Tab：学习、单词本、查词、我的
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final List<Widget> _screens = const [
    StudySetupScreen(),
    DeckListScreen(),
    DictionarySearchScreen(),
    ProfileScreen(),
  ];

  List<AppNavItem> get _items => [
    AppNavItem(
      icon: CupertinoIcons.book,
      activeIcon: CupertinoIcons.book_fill,
      label: tr('学习'),
    ),
    AppNavItem(
      icon: CupertinoIcons.folder,
      activeIcon: CupertinoIcons.folder_fill,
      label: tr('单词本'),
    ),
    AppNavItem(
      icon: CupertinoIcons.search,
      activeIcon: CupertinoIcons.search,
      label: tr('查词'),
    ),
    AppNavItem(
      icon: CupertinoIcons.person,
      activeIcon: CupertinoIcons.person_fill,
      label: tr('我的'),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(homeTabProvider);

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: KeyedSubtree(
          key: ValueKey(currentIndex),
          child: _screens[currentIndex],
        ),
      ),
      bottomNavigationBar: AppNavBar(
        items: _items,
        currentIndex: currentIndex,
        onTap: (index) => ref.read(homeTabProvider.notifier).state = index,
      ),
    );
  }
}
