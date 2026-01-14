import 'dart:async';
import 'package:babyshophub/Vendor/vender-products.dart';
import 'package:babyshophub/Vendor/vender_orders.dart';
import 'package:babyshophub/Vendor/vender_scaffold.dart';
import 'package:babyshophub/Vendor/vendor_dashboard.dart';
import 'package:babyshophub/Vendor/vender_categories.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../screens/home_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/cart_screen.dart';
import '../screens/order_history_screen.dart';
import '../screens/product_detail_screen.dart';
import '../screens/support_screen.dart';
import '../screens/phone_login_screen.dart';
import '../screens/otp_screen.dart';
import '../screens/categories_screen.dart';
import '../screens/feedback_screen.dart';
import '../screens/products_screen.dart';

import '../main_scaffold.dart';

// ✅ Admin imports
import '../Admin/admin_scaffold.dart';
import '../Admin/admin_dashboard.dart';
import '../Admin/admin_products.dart';
import '../Admin/admin_categories.dart';
import '../Admin/admin_orders.dart';

// ✅ Vendor imports

class AppRouter {
  static final ValueNotifier<bool> authNotifier = ValueNotifier(false);
  static bool isStaticAdminLoggedIn = false;

  static Future<String?> _getRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    final data = doc.data() as Map<String, dynamic>;
    return data['role']?.toString();
  }

  static Future<bool> _isAdmin() async {
    return (await _getRole()) == 'admin';
  }

  static Future<bool> _isVendor() async {
    return (await _getRole()) == 'vendor';
  }

  static final GoRouter router = GoRouter(
    initialLocation: '/',
    refreshListenable: authNotifier,
    redirect: (context, state) async {
      // Allow static admin to access admin routes without Firebase user
      if (isStaticAdminLoggedIn) {
        if (state.matchedLocation == '/login' ||
            state.matchedLocation == '/register') {
          return '/admin/dashboard';
        }
        if (state.matchedLocation == '/') {
          return '/admin/dashboard';
        }
        // Block vendor area for static admin
        if (state.matchedLocation.startsWith('/vendor')) {
          return '/';
        }
        return null;
      }

      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        if (state.matchedLocation.startsWith('/admin') ||
            state.matchedLocation.startsWith('/vendor')) {
          return '/login';
        }
        return null;
      }

      final role = await _getRole();

      // 🔑 Prevent login/register access after login
      if (state.matchedLocation == '/login' ||
          state.matchedLocation == '/register') {
        if (role == 'admin') return '/admin/dashboard';
        if (role == 'vendor') return '/vendor/dashboard';
        return '/';
      }

      // 🛑 Prevent non-admins from accessing admin routes
      if (state.matchedLocation.startsWith('/admin') && role != 'admin') {
        return '/';
      }

      // 🛑 Prevent non-vendors from accessing vendor routes
      if (state.matchedLocation.startsWith('/vendor') && role != 'vendor') {
        return '/';
      }

      // 🔁 Redirect to correct dashboard after login
      if (state.matchedLocation == '/') {
        if (role == 'admin') return '/admin/dashboard';
        if (role == 'vendor') return '/vendor/dashboard';
      }

      return null;
    },
    routes: [
      /// 🔐 AUTH & PHONE LOGIN
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(path: '/phone', builder: (_, __) => const PhoneLoginScreen()),
      GoRoute(
        path: '/otp',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return OtpScreen(verificationId: extra['verificationId']);
        },
      ),

      /// 🧺 PRODUCT DETAILS
      GoRoute(
        path: '/p_detail/:productId',
        builder: (context, state) {
          final productId = state.pathParameters['productId']!;
          return ProductDetailScreen(productId: productId);
        },
      ),

      /// 📦 Standalone user feature screens
      GoRoute(path: '/orders', builder: (_, __) => const OrderHistoryScreen()),
      GoRoute(
          path: '/categories', builder: (_, __) => const CategoriesScreen()),
      GoRoute(path: '/feedback', builder: (_, __) => const FeedbackScreen()),
      GoRoute(
        path: '/products',
        builder: (_, state) {
          final extra = state.extra;
          String category = 'all';
          String? query;
          if (extra is String) {
            category = extra;
          } else if (extra is Map<String, dynamic>) {
            category = (extra['category'] as String?) ?? 'all';
            query = extra['query'] as String?;
          }
          return ProductsScreen(category: category, initialQuery: query);
        },
      ),

      /// 👤 USER SHELL ROUTE
      ShellRoute(
        builder: (_, __, child) => MainScaffold(child: child),
        routes: [
          GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
          GoRoute(path: '/cart', builder: (_, __) => const CartScreen()),
          GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
          GoRoute(path: '/support', builder: (_, __) => SupportScreen()),
        ],
      ),

      /// 🛠️ ADMIN SHELL ROUTE
      ShellRoute(
        builder: (_, __, child) => AdminScaffold(child: child),
        routes: [
          GoRoute(
            path: '/admin/dashboard',
            builder: (_, __) => const AdminDashboardScreen(),
          ),
          GoRoute(
            path: '/admin/products',
            builder: (_, __) => const AdminProductsScreen(),
          ),
          GoRoute(
            path: '/admin/categories',
            builder: (_, __) => const AdminCategoriesScreen(),
          ),
          GoRoute(
            path: '/admin/orders',
            builder: (_, __) => const AdminOrdersScreen(),
          ),
        ],
      ),

      /// 🛍️ VENDOR SHELL ROUTE ✅
      ShellRoute(
        builder: (_, __, child) => VendorScaffold(child: child),
        routes: [
          GoRoute(
            path: '/vendor/dashboard',
            builder: (_, __) => const VendorDashboardScreen(),
          ),
          GoRoute(
            path: '/vendor/products',
            builder: (_, __) => const VendorProductsScreen(),
          ),
          GoRoute(
            path: '/vendor/orders',
            builder: (_, __) => const VendorOrdersScreen(),
          ),
          GoRoute(
            path: '/vendor/categories',
            builder: (_, __) => const VendorCategoriesScreen(),
          ),
        ],
      ),
    ],
  );
}
