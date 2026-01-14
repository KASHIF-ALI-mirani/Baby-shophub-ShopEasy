import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:babyshophub/screens/support_screen.dart';
import 'package:babyshophub/screens/cart_screen.dart';
import 'package:babyshophub/screens/home_screen.dart';
import 'package:babyshophub/screens/profile_screen.dart';

class MainScaffold extends StatefulWidget {
  final Widget child;
  const MainScaffold({super.key, required this.child});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  late PageController _pageController;
  int _currentIndex = 0;

  final List<String> _routes = ['/', '/cart', '/profile', '/support'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _currentIndex = _getIndexFromLocation(GoRouter.of(context).location);
    _pageController =
        PageController(initialPage: _currentIndex, keepPage: true);
  }

  @override
  void didUpdateWidget(covariant MainScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newIndex = _getIndexFromLocation(GoRouter.of(context).location);
    if (_currentIndex != newIndex) {
      _currentIndex = newIndex;
      _pageController.jumpToPage(newIndex);
    }
  }

  int _getIndexFromLocation(String location) {
    for (int i = 0; i < _routes.length; i++) {
      if (location == _routes[i]) return i;
    }
    return 0;
  }

  void _onTap(int index) {
    if (_currentIndex == index) return;

    setState(() {
      _currentIndex = index;
    });

    _pageController.jumpToPage(index);
    context.go(_routes[index]);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: PageView(
        controller: _pageController,
        physics: const PageScrollPhysics(),
        onPageChanged: (index) {
          if (_currentIndex != index) {
            setState(() => _currentIndex = index);
            context.go(_routes[index]);
          }
        },
        children: [
          const HomeScreen(),
          const CartScreen(),
          const ProfileScreen(),
          SupportScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _onTap,
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.secondaryContainer,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.shopping_cart_outlined),
              selectedIcon: Icon(Icons.shopping_cart),
              label: 'Cart'),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile'),
          NavigationDestination(
              icon: Icon(Icons.help_outline),
              selectedIcon: Icon(Icons.help),
              label: 'Support'),
        ],
      ),
    );
  }
}
