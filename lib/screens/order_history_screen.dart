import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({super.key});

  Future<List<Map<String, dynamic>>> _fetchUserOrders() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return [];

    final snapshot = await FirebaseFirestore.instance
        .collection('orders')
        .where('userid', isEqualTo: FirebaseFirestore.instance.doc('users/${user.uid}'))
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return data;
    }).toList();
  }

  Future<Map<String, dynamic>> _fetchProductDetails(DocumentReference productRef) async {
    final doc = await productRef.get();
    return doc.exists ? doc.data()! as Map<String, dynamic> : {};
  }

  Future<void> _cancelOrder(String orderId) async {
    await FirebaseFirestore.instance
        .collection('orders')
        .doc(orderId)
        .update({'status': 'Cancelled'});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Order History'),
      leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/profile'),
        ),),
      
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _fetchUserOrders(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final orders = snap.data ?? [];
          if (orders.isEmpty) {
            return const Center(child: Text("No orders found."));
          }

          return ListView.builder(
            itemCount: orders.length,
            itemBuilder: (ctx, i) {
              final order = orders[i];
              final orderId = order['id'];
              final ts = order['orderedat'] as Timestamp?;
              final status = order['status'] ?? 'Pending';
              final total = order['totalamount'] ?? 0;
              final products = order['products'] as List? ?? [];

              final dateStr = ts != null
                  ? ts.toDate().toLocal().toString().split(' ')[0]
                  : 'Unknown date';

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                child: ExpansionTile(
                  leading: const Icon(Icons.receipt_long),
                  title: Text('Order #$orderId'),
                  subtitle: Text('Status: $status\nDate: $dateStr'),
                  children: [
                    FutureBuilder<List<Widget>>(
                      future: _buildProductList(products),
                      builder: (context, psnap) {
                        if (psnap.connectionState == ConnectionState.waiting) {
                          return const Padding(
                            padding: EdgeInsets.all(12.0),
                            child: CircularProgressIndicator(),
                          );
                        }
                        return Column(children: psnap.data ?? []);
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Total: Rs. $total",
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          if (status != 'Cancelled' && status != 'Delivered')
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                              onPressed: () async {
                                await _cancelOrder(orderId);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text("Order cancelled")),
                                  );
                                }
                              },
                              child: const Text("Cancel Order"),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<List<Widget>> _buildProductList(List products) async {
    final List<Widget> widgets = [];
    for (var item in products) {
      final productRef = item['productid'] as DocumentReference;
      final product = await _fetchProductDetails(productRef);
      final name = product['name'] ?? 'Unnamed';
      final price = product['price'] ?? 0;
      final qty = item['quantity'] ?? 0;

      widgets.add(
        ListTile(
          leading: const Icon(Icons.shopping_bag),
          title: Text(name),
          subtitle: Text("Price: Rs. $price × $qty"),
        ),
      );
    }
    return widgets;
  }
}
