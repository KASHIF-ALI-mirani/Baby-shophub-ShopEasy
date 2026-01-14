import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'feedback_screen.dart';

class AppDrawer extends StatefulWidget {
  final String? selectedCategory;
  final Function(String)? onCategorySelected;

  const AppDrawer({super.key, this.selectedCategory, this.onCategorySelected});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> with TickerProviderStateMixin {
  final user = FirebaseAuth.instance.currentUser;
  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: MediaQuery.of(context).size.width * 0.68,
      backgroundColor: Colors.white,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          FutureBuilder(
            future: () async {
              final u = FirebaseAuth.instance.currentUser;
              if (u == null) return null;
              final doc = await FirebaseFirestore.instance
                  .collection('users')
                  .doc(u.uid)
                  .get();
              return {'auth': u, 'profile': doc.data()};
            }(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                    height: 120,
                    child: Center(child: CircularProgressIndicator()));
              }

              final data = snap.data as Map<String, dynamic>?;
              final userAuth = data?['auth'] as User?;
              final profile = data?['profile'] as Map<String, dynamic>?;

              if (userAuth == null) {
                return DrawerHeader(
                  decoration: BoxDecoration(color: Colors.grey[50]),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Welcome',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () => context.go('/login'),
                        child: const Text('Sign in'),
                      ),
                    ],
                  ),
                );
              }

              final displayName =
                  profile?['name'] ?? userAuth.displayName ?? 'User';
              final email = userAuth.email ?? profile?['email'] ?? '';
              final photoUrl = profile?['image'] ?? userAuth.photoURL;

              return UserAccountsDrawerHeader(
                accountName: Text(displayName,
                    style: const TextStyle(color: Colors.black87)),
                accountEmail:
                    Text(email, style: const TextStyle(color: Colors.black54)),
                currentAccountPicture: CircleAvatar(
                  backgroundImage:
                      (photoUrl != null && photoUrl.toString().isNotEmpty)
                          ? NetworkImage(photoUrl.toString())
                          : null,
                  child: (photoUrl == null || photoUrl.toString().isEmpty)
                      ? const Icon(Icons.person,
                          size: 36, color: Colors.black54)
                      : null,
                ),
                decoration: BoxDecoration(color: Colors.grey[50]),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.home),
            title: const Text('Home'),
            onTap: () => context.go('/'),
          ),
          ListTile(
            leading: const Icon(Icons.category),
            title: const Text('Categories'),
            onTap: () => context.go('/categories'),
          ),
          ListTile(
            leading: const Icon(Icons.shopping_cart),
            title: const Text('Cart'),
            onTap: () => context.go('/cart'),
          ),
          ListTile(
            leading: const Icon(Icons.feedback),
            title: const Text('Feedback'),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FeedbackScreen()),
              );
            },
          ),
          if (user == null)
            ListTile(
              leading: const Icon(Icons.login),
              title: const Text('Login'),
              onTap: () => context.go('/login'),
            ),
          const Divider(),
        ],
      ),
    );
  }
}
