import 'package:babyshophub/Vendor/vender-products.dart';
import 'package:babyshophub/Vendor/vender_categories.dart';
import 'package:babyshophub/Vendor/vender_orders.dart';
import 'package:babyshophub/Vendor/vendor_dashboard.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class VendorScaffold extends StatefulWidget {
  final Widget child;
  const VendorScaffold({super.key, required this.child});

  @override
  State<VendorScaffold> createState() => _VendorScaffoldState();
}

class _VendorScaffoldState extends State<VendorScaffold> {
  late PageController _pageController;
  int _currentIndex = 0;

  final List<String> _routes = [
    '/vendor/dashboard',
    '/vendor/products',
    '/vendor/orders',
    '/vendor/categories',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _currentIndex = _getIndexFromLocation(GoRouter.of(context).location);
    _pageController =
        PageController(initialPage: _currentIndex, keepPage: true);
  }

  @override
  void didUpdateWidget(covariant VendorScaffold oldWidget) {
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
        physics: const BouncingScrollPhysics(),
        onPageChanged: (index) {
          if (_currentIndex != index) {
            setState(() => _currentIndex = index);
            context.go(_routes[index]);
          }
        },
        children: const [
          VendorDashboardScreen(),
          VendorProductsScreen(),
          VendorOrdersScreen(),
          VendorCategoriesScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTap,
        selectedItemColor: Colors.teal,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.dashboard), label: 'Dashboard'),
          BottomNavigationBarItem(
              icon: Icon(Icons.inventory), label: 'My Products'),
          BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long), label: 'Orders'),
          BottomNavigationBarItem(
              icon: Icon(Icons.category), label: 'Categories'),
        ],
      ),
    );
  }
}
