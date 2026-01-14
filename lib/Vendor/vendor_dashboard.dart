// ignore_for_file: use_build_context_synchronously

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class VendorDashboardScreen extends StatefulWidget {
  const VendorDashboardScreen({super.key});

  @override
  State<VendorDashboardScreen> createState() => _VendorDashboardScreenState();
}

class _VendorDashboardScreenState extends State<VendorDashboardScreen> {
  int totalProducts = 0;
  int totalOrders = 0;
  List<Map<String, dynamic>> recentOrders = [];
  String? vendorId;

  @override
  void initState() {
    super.initState();
    vendorId = FirebaseAuth.instance.currentUser?.uid;
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    if (vendorId == null) return;

    // ✅ Count products for this vendor
    final productsSnap = await FirebaseFirestore.instance
        .collection('products')
        .where('vendorId', isEqualTo: vendorId)
        .get();

    // ✅ Fetch orders (avoid orderBy to reduce index issues)
    final ordersSnap =
        await FirebaseFirestore.instance.collection('orders').get();

    List<Map<String, dynamic>> vendorOrders = [];

    for (var doc in ordersSnap.docs) {
      final data = doc.data();
      final products = (data['products'] as List<dynamic>? ?? []);

      // Check if any product belongs to this vendor
      bool containsMyProduct = false;
      for (var p in products) {
        if (p is! Map) continue;
        final dynamic productIdOrRef = p['productid'];
        DocumentSnapshot? productDoc;
        if (productIdOrRef is DocumentReference) {
          productDoc = await productIdOrRef.get();
        } else if (productIdOrRef != null) {
          productDoc = await FirebaseFirestore.instance
              .collection('products')
              .doc(productIdOrRef.toString())
              .get();
        }
        if (productDoc != null &&
            productDoc.exists &&
            productDoc['vendorId'] == vendorId) {
          containsMyProduct = true;
          break;
        }
      }

      if (containsMyProduct) {
        data['id'] = doc.id;
        vendorOrders.add(data);
      }
    }

    setState(() {
      totalProducts = productsSnap.size;
      totalOrders = vendorOrders.length;
      recentOrders = vendorOrders.take(3).toList();
    });
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      context.go('/login');
    }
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
    final dateStr =
        ts != null ? ts.toDate().toLocal().toString().split(' ')[0] : 'Unknown';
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
                    if (pdata['vendorId'] != vendorId) {
                      return const SizedBox
                          .shrink(); // hide other vendors’ products
                    }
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
        title: const Text('Vendor Dashboard'),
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
                  _buildStatCard(
                      "My Products", totalProducts, Colors.blueAccent),
                  _buildStatCard("My Orders", totalOrders, Colors.deepPurple),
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
              ...recentOrders.map((order) => _buildOrderTile(order)),
            ],
          ),
        ),
      ),
    );
  }
}
