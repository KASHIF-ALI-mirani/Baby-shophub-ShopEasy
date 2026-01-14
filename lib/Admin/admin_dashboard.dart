import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import '../routes/app_router.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int totalUsers = 0;
  int totalOrders = 0;
  List<Map<String, dynamic>> recentOrders = [];

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    final usersSnap =
        await FirebaseFirestore.instance.collection('users').get();
    final ordersSnap = await FirebaseFirestore.instance
        .collection('orders')
        .orderBy('orderedat', descending: true)
        .limit(10)
        .get();

    List<Map<String, dynamic>> filteredOrders = [];

    for (var doc in ordersSnap.docs) {
      final data = doc.data();
      final status = data['status'] ?? '';
      if (status == 'Pending' || status == 'Shipping') {
        data['id'] = doc.id;
        filteredOrders.add(data);
      }
    }

    setState(() {
      totalUsers = usersSnap.size;
      totalOrders = ordersSnap.size;
      recentOrders = filteredOrders.take(3).toList();
    });
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    // Clear static admin session if active and refresh router
    AppRouter.isStaticAdminLoggedIn = false;
    AppRouter.authNotifier.value = !AppRouter.authNotifier.value;
    if (mounted) context.go('/login');
  }

  Widget _buildStatCard(String title, int count, Color color) {
    return Card(
      color: color,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        padding: const EdgeInsets.all(20),
        width: MediaQuery.of(context).size.width / 2 - 24,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text('$count',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderTile(Map<String, dynamic> order) {
    final ts = order['orderedat'] as Timestamp?;
    final dateStr = ts != null
        ? ts.toDate().toLocal().toString().split(' ')[0]
        : 'Unknown date';
    final status = order['status'] ?? 'Pending';
    final address = order['address'] ?? '';
    final products = order['products'] as List<dynamic>? ?? [];

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      child: ExpansionTile(
        title: Text("Order: ${order['id']}"),
        subtitle: Text("Status: $status\nDate: $dateStr"),
        children: [
          ListTile(
            title: Text("Shipping Address: $address"),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: products.map((p) {
                return FutureBuilder<DocumentSnapshot>(
                  future: (p['productid'] as DocumentReference).get(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Text('Loading...');
                    final pdata =
                        snapshot.data!.data() as Map<String, dynamic>? ?? {};
                    return Text(
                        "${pdata['name'] ?? 'Unnamed'} × ${p['quantity']}");
                  },
                );
              }).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
            child: DropdownButtonFormField<String>(
              initialValue: status,
              decoration: const InputDecoration(labelText: 'Update Status'),
              items: ['Pending', 'Shipping', 'Delivered', 'Cancelled']
                  .map((status) =>
                      DropdownMenuItem(value: status, child: Text(status)))
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  FirebaseFirestore.instance
                      .collection('orders')
                      .doc(order['id'])
                      .update({'status': val});
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Order status updated to $val")));
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _logout,
          )
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  _buildStatCard("Total Users", totalUsers, Colors.blueAccent),
                  _buildStatCard(
                      "Total Orders", totalOrders, Colors.deepPurple),
                ],
              ),
              const SizedBox(height: 24),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text("Recent Orders",
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 8),
              // ignore: unnecessary_to_list_in_spreads
              ...recentOrders.map((order) => _buildOrderTile(order)).toList(),
            ],
          ),
        ),
      ),
    );
  }
}
