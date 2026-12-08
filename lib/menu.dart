import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pinjem_aja_mobile/features/chat/providers/chat_provider.dart';
import 'package:pinjem_aja_mobile/features/transaction/screens/transaction_tab_screen.dart';
import 'package:pinjem_aja_mobile/features/search/screens/search_screen.dart';
import 'package:pinjem_aja_mobile/features/profile/screens/profile_screen.dart';
import 'package:pinjem_aja_mobile/features/chat/screens/chat_screen.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_home_screen.dart';

class MainNavController {
  MainNavController._();

  static final ValueNotifier<int> tabIndex = ValueNotifier<int>(0);

  static void switchToRootTab(BuildContext context, int index) {
    tabIndex.value = index;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.popUntil((route) => route.isFirst);
    }
  }
}

class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({
    super.key,
    required this.selectedIndex,
    this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int>? onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final unreadPeople =
        context.watch<ChatInboxProvider?>()?.unreadPeopleCount ?? 0;

    return NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected:
          onDestinationSelected ??
          (i) => MainNavController.switchToRootTab(context, i),
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.inventory_2_outlined),
          selectedIcon: Icon(Icons.inventory_2),
          label: 'Item',
        ),
        const NavigationDestination(
          icon: Icon(Icons.search),
          selectedIcon: Icon(Icons.search),
          label: 'Search',
        ),
        const NavigationDestination(
          icon: Icon(Icons.swap_horiz),
          selectedIcon: Icon(Icons.swap_horiz),
          label: 'Transaction',
        ),
        NavigationDestination(
          icon: Badge(
            isLabelVisible: unreadPeople > 0,
            label: Text(unreadPeople > 99 ? '99+' : '$unreadPeople'),
            child: const Icon(Icons.chat_bubble_outline),
          ),
          selectedIcon: Badge(
            isLabelVisible: unreadPeople > 0,
            label: Text(unreadPeople > 99 ? '99+' : '$unreadPeople'),
            child: const Icon(Icons.chat_bubble),
          ),
          label: 'Chat',
        ),
        const NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  late int _index;

  late final List<Widget> _pages = [
    ItemHomeScreen(onSearchTap: () => _selectTab(1)),
    const SearchScreen(title: 'Search', icon: Icons.search),
    TransactionTabScreen(onLoginTap: () => _selectTab(4)),
    const ChatScreen(title: 'Chat', icon: Icons.chat_bubble_outline),
    const ProfileScreen(title: 'Profile', icon: Icons.person_outline),
  ];

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    MainNavController.tabIndex.value = widget.initialIndex;
    MainNavController.tabIndex.addListener(_handleExternalTabChange);
  }

  @override
  void dispose() {
    MainNavController.tabIndex.removeListener(_handleExternalTabChange);
    super.dispose();
  }

  void _handleExternalTabChange() {
    final next = MainNavController.tabIndex.value;
    if (mounted && next != _index) {
      setState(() => _index = next);
    }
  }

  void _selectTab(int i) {
    MainNavController.tabIndex.value = i;
    if (_index != i) {
      setState(() => _index = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_index],
      bottomNavigationBar: AppBottomNavBar(
        selectedIndex: _index,
        onDestinationSelected: _selectTab,
      ),
    );
  }
}
