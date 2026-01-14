// ignore_for_file: use_build_context_synchronously

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class VendorOrdersScreen extends StatefulWidget {
  const VendorOrdersScreen({super.key});

  @override
  State<VendorOrdersScreen> createState() => _VendorOrdersScreenState();
}

class _VendorOrdersScreenState extends State<VendorOrdersScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String vendorId =
      FirebaseAuth.instance.currentUser!.uid; // ✅ Current vendor

  // ✅ Fetch product details by DocumentReference or string id
  Future<Map<String, dynamic>> _fetchProductDetails(
      dynamic productRefOrId) async {
    DocumentSnapshot? doc;
    if (productRefOrId is DocumentReference) {
      doc = await productRefOrId.get();
    } else {
      final String id = productRefOrId is String
          ? productRefOrId
          : productRefOrId?.toString() ?? '';
      if (id.isEmpty) return {};
      doc = await _firestore.collection('products').doc(id).get();
    }
    return (doc.exists ? (doc.data() as Map<String, dynamic>?) : null) ?? {};
  }

  // ✅ Build list of products that belong to this vendor
  Future<List<Widget>> _buildVendorProductList(List products) async {
    final List<Widget> widgets = [];

    for (var item in products) {
      final dynamic productRefOrId = item['productid'];
      final product = await _fetchProductDetails(productRefOrId);

      // Only show products that belong to this vendor
      if (product['vendorId'] == vendorId) {
        final name = product['name'] ?? 'Unnamed';
        final price = item['price'] ?? product['price'] ?? 0;
        final qty = item['quantity'] ?? 0;

        widgets.add(
          ListTile(
            leading: const Icon(Icons.shopping_bag),
            title: Text(name),
            subtitle: Text("Price: Rs. $price × $qty"),
          ),
        );
      }
    }
    return widgets;
  }

  // ✅ Update order status
  Future<void> _updateStatus(String orderId, String newStatus) async {
    await _firestore
        .collection('orders')
        .doc(orderId)
        .update({'status': newStatus});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My Orders")),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection('orders').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text("Error loading orders"));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final allOrders = snapshot.data!.docs;
          // Be permissive at this stage: include orders that either already tag vendorId in items
          // or have any product reference/id; we'll filter per-item below
          final vendorOrders = allOrders.where((order) {
            final data = order.data() as Map<String, dynamic>;
            final products = (data['products'] as List<dynamic>?) ?? [];
            final hasTagged =
                products.any((p) => p is Map && p['vendorId'] == vendorId);
            final hasProductPointer =
                products.any((p) => p is Map && (p['productid'] != null));
            return hasTagged || hasProductPointer;
          }).toList();

          if (vendorOrders.isEmpty) {
            return const Center(child: Text("No orders for your products."));
          }

          return ListView.builder(
            itemCount: vendorOrders.length,
            itemBuilder: (context, index) {
              final order = vendorOrders[index];
              final orderId = order.id;
              final data = order.data() as Map<String, dynamic>;

              final ts = (data['orderedat'] ?? data['orderedAt']) as Timestamp?;
              final dateStr = ts != null
                  ? ts.toDate().toLocal().toString().split(' ')[0]
                  : 'Unknown Date';

              final address =
                  "${data['address'] ?? ''}, ${data['city'] ?? ''}, ${data['postalcode'] ?? ''}";
              final phone = data['phone'] ?? 'N/A';
              final total = data['totalamount'] ?? data['totalAmount'] ?? 0;
              final status = data['status'] ?? 'Pending';
              final products = data['products'] ?? [];

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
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
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 4),
                      child: Text("Address: $address"),
                    ),
                    FutureBuilder<List<Widget>>(
                      future: _buildVendorProductList(products),
                      builder: (context, psnap) {
                        if (psnap.connectionState == ConnectionState.waiting) {
                          return const Padding(
                            padding: EdgeInsets.all(12.0),
                            child: CircularProgressIndicator(),
                          );
                        }
                        final vendorProducts = psnap.data ?? [];

                        if (vendorProducts.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.all(12.0),
                            child: Text("No products of yours in this order."),
                          );
                        }

                        return Column(children: vendorProducts);
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Total: Rs. $total",
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          DropdownButton<String>(
                            value: status,
                            items: const [
                              DropdownMenuItem(
                                  value: 'Pending', child: Text('Pending')),
                              DropdownMenuItem(
                                  value: 'Shipping', child: Text('Shipping')),
                              DropdownMenuItem(
                                  value: 'Delivered', child: Text('Delivered')),
                              DropdownMenuItem(
                                  value: 'Cancelled', child: Text('Cancelled')),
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
