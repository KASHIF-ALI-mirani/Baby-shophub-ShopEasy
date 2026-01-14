import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<Map<String, dynamic>> _fetchProductDetails(DocumentReference productRef) async {
    final doc = await productRef.get();
    return doc.exists ? doc.data()! as Map<String, dynamic> : {};
  }

  Future<List<Widget>> _buildProductList(List products) async {
    final List<Widget> widgets = [];
    for (var item in products) {
      final productRef = item['productid'] as DocumentReference;
      final product = await _fetchProductDetails(productRef);
      final name = product['name'] ?? 'Unnamed';
      final price = item['price'] ?? 0;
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

  Future<void> _updateStatus(String orderId, String newStatus) async {
    await _firestore.collection('orders').doc(orderId).update({'status': newStatus});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("All Orders")),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection('orders').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("Error loading orders"));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final orders = snapshot.data!.docs;

          if (orders.isEmpty) {
            return const Center(child: Text("No orders found."));
          }

          return ListView.builder(
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];
              final orderId = order.id;
              final data = order.data() as Map<String, dynamic>;
              final ts = data['orderedat'] as Timestamp?;
              final dateStr = ts != null
                  ? ts.toDate().toLocal().toString().split(' ')[0]
                  : 'Unknown Date';

              final address = "${data['address'] ?? ''}, ${data['city'] ?? ''}, ${data['postalcode'] ?? ''}";
              final phone = data['phone'] ?? 'N/A';
              final total = data['totalamount'] ?? 0;
              final status = data['status'] ?? 'Pending';
              final products = data['products'] ?? [];

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                child: ExpansionTile(
                  leading: const Icon(Icons.receipt_long),
                  title: Text('Order #$orderId'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Status: $status"),
                      Text("Date: $dateStr"),
                      Text("Phone: $phone"),
                    ],
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4),
                      child: Text("Address: $address"),
                    ),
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
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Total: Rs. $total",
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          DropdownButton<String>(
                            value: status,
                            items: const [
                              DropdownMenuItem(value: 'Pending', child: Text('Pending')),
                              DropdownMenuItem(value: 'Shipping', child: Text('Shipping')),
                              DropdownMenuItem(value: 'Delivered', child: Text('Delivered')),
                              DropdownMenuItem(value: 'Cancelled', child: Text('Cancelled')),
                            ],
                            onChanged: (newVal) {
                              if (newVal != null) {
                                _updateStatus(orderId, newVal);
                              }
                            },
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
}
