import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'admin_dashboard.dart';
import 'admin_products.dart';
import 'admin_categories.dart';
import 'admin_orders.dart';

class AdminScaffold extends StatefulWidget {
  final Widget child;
  const AdminScaffold({super.key, required this.child});

  @override
  State<AdminScaffold> createState() => _AdminScaffoldState();
}

class _AdminScaffoldState extends State<AdminScaffold> {
  late PageController _pageController;
  int _currentIndex = 0;

  final List<String> _routes = [
    '/admin/dashboard',
    '/admin/products',
    '/admin/categories',
    '/admin/orders',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _currentIndex = _getIndexFromLocation(GoRouter.of(context).location);
    _pageController = PageController(initialPage: _currentIndex, keepPage: true);
  }

  @override
  void didUpdateWidget(covariant AdminScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newIndex = _getIndexFromLocation(GoRouter.of(context).location);
    if (_currentIndex != newIndex) {
      _currentIndex = newIndex;
      _pageController.jumpToPage(newIndex);
    }
  }

  int _getIndexFromLocation(String location) {
    for (int i = 0; i < _routes.length; i++) {
      if (location.startsWith(_routes[i])) return i;
    }
    return 0;
  }

  void _onTap(int index) {
    if (_currentIndex == index) return;

    setState(() => _currentIndex = index);
    _pageController.jumpToPage(index);
    context.go(_routes[index]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _pageController,
        // ✅ Enable swiping
        physics: const BouncingScrollPhysics(),
        onPageChanged: (index) {
          if (_currentIndex != index) {
            setState(() => _currentIndex = index);
            context.go(_routes[index]);
          }
        },
        children: const [
          AdminDashboardScreen(),
          AdminProductsScreen(),
          AdminCategoriesScreen(),
          AdminOrdersScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTap,
        selectedItemColor: Colors.teal,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.inventory), label: 'Products'),
          BottomNavigationBarItem(icon: Icon(Icons.category), label: 'Categories'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'Orders'),
        ],
      ),
    );
  }
}
