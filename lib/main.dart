import 'package:babyshophub/firebase_options.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
// import 'Admin/admin_dashboard.dart';
import 'providers/cart_provider.dart';
import 'providers/auth_provider.dart';
import 'theme/app_theme.dart';
import 'routes/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const BabyShopHubApp());
}

class BabyShopHubApp extends StatelessWidget {
  const BabyShopHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'ShopEase Solutions',
        theme: AppTheme.lightTheme,
        routerConfig: AppRouter.router,
      ),
      // child: const MaterialApp(
      //   debugShowCheckedModeBanner: false,
      //   home: AdminDashboardScreen(),
      // ),
    );
  }
}
