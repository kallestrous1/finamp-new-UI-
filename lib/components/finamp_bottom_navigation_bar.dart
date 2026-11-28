import 'package:flutter/material.dart';

class FinampBottomNavigationBar extends StatelessWidget {
  const FinampBottomNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: selectedIndex,
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.radio), label: 'Radio'),
        NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
        NavigationDestination(icon: Icon(Icons.library_music_outlined), label: 'Library'),
        NavigationDestination(icon: Icon(Icons.account_circle_outlined), label: 'Account'),
      ],
      onDestinationSelected: onDestinationSelected,
    );
  }
}
