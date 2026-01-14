// ignore_for_file: use_build_context_synchronously

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);
    final cartItems = cart.items.values.toList();
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return Scaffold(
        appBar: AppBar(
            title: const Text("Your Cart"),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.go('/'),
            )),
        body: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Login to see your Cart",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              TextButton(
                onPressed: () => context.go('/login'),
                child: const Text("/Login"),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Cart'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
      ),
      body: cartItems.isEmpty
          ? const Center(child: Text('Your cart is empty'))
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    itemCount: cartItems.length,
                    itemBuilder: (context, index) {
                      final item = cartItems[index];
                      return FutureBuilder<DocumentSnapshot>(
                        future: FirebaseFirestore.instance
                            .collection('products')
                            .doc(item.id)
                            .get(),
                        builder: (context, snapshot) {
                          String? imageUrl;
                          if (snapshot.hasData &&
                              snapshot.data!.data() != null) {
                            final data =
                                snapshot.data!.data() as Map<String, dynamic>;
                            imageUrl = data['image']?.toString();
                          }

                          return Card(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      height: 60,
                                      width: 60,
                                      color: Colors.grey[200],
                                      child: imageUrl != null &&
                                              imageUrl.isNotEmpty
                                          ? Image.network(imageUrl,
                                              fit: BoxFit.cover)
                                          : const Icon(Icons.image,
                                              size: 30, color: Colors.grey),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 3,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(item.name,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16)),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.remove_circle_outline),
                                              onPressed: () {
                                                if (item.quantity > 1) {
                                                  cart.decreaseItemQuantity(
                                                      item.id);
                                                } else {
                                                  cart.removeItem(item.id);
                                                }
                                              },
                                            ),
                                            Text('${item.quantity}',
                                                style: const TextStyle(
                                                    fontSize: 16)),
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.add_circle_outline),
                                              onPressed: () {
                                                cart.increaseItemQuantity(
                                                    item.id);
                                              },
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          'RS ${(item.price * item.quantity).toStringAsFixed(2)}',
                                          style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w500),
                                        ),
                                        const SizedBox(height: 4),
                                        IconButton(
                                          icon: const Icon(Icons.delete,
                                              color: Colors.red),
                                          iconSize: 20,
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                          onPressed: () {
                                            cart.removeItem(item.id);
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                  content: Text(
                                                      '${item.name} removed')),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total: RS ${cart.totalAmount.toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      ElevatedButton(
                        onPressed: () => _showCheckoutModal(context, cart),
                        child: const Text('Checkout'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  void _showCheckoutModal(BuildContext context, CartProvider cart) {
    final addressController = TextEditingController();
    final postalCodeController = TextEditingController();
    final cityController = TextEditingController();
    final phoneController = TextEditingController();
    String selectedPayment = "Cash on Delivery";

    final user = FirebaseAuth.instance.currentUser;
    final uid = user?.uid;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
          builder: (ctx, snapshot) {
            final phone = snapshot.data?.get('phone')?.toString();

            return Padding(
              padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                  top: 16,
                  left: 16,
                  right: 16),
              child: SingleChildScrollView(
                child: Column(
                  spacing: 8,
                  children: [
                    const Text('Enter Delivery Details',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 18)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: addressController,
                      decoration:
                          const InputDecoration(labelText: 'Delivery Address'),
                    ),
                    TextField(
                      controller: postalCodeController,
                      decoration:
                          const InputDecoration(labelText: 'Postal Code'),
                    ),
                    TextField(
                      controller: cityController,
                      decoration: const InputDecoration(labelText: 'City'),
                    ),
                    if (phone == null || phone.isEmpty)
                      TextField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration:
                            const InputDecoration(labelText: 'Phone Number'),
                      ),
                    DropdownButtonFormField<String>(
                      initialValue: selectedPayment,
                      decoration: const InputDecoration(
                        labelText: 'Payment Method',
                        // floatingLabelBehavior: FloatingLabelBehavior.auto
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: "Cash on Delivery",
                            child: Text("Cash on Delivery")),
                        DropdownMenuItem(
                            value: "Credit Card", child: Text("Credit Card")),
                        DropdownMenuItem(
                            value: "Easypaisa", child: Text("Easypaisa")),
                      ],
                      onChanged: (value) {
                        selectedPayment = value!;
                      },
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      child: const Text('Confirm Order'),
                      onPressed: () async {
                        if (addressController.text.isEmpty ||
                            postalCodeController.text.isEmpty ||
                            cityController.text.isEmpty ||
                            (phone == null && phoneController.text.isEmpty)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      "Please fill all required fields.")));
                          return;
                        }

                        final items = cart.items.values.map((item) {
                          return {
                            'productid': FirebaseFirestore.instance
                                .doc('products/${item.id}'),
                            'quantity': item.quantity,
                            'price': item.price,
                          };
                        }).toList();

                        await FirebaseFirestore.instance
                            .collection('orders')
                            .add({
                          'userid':
                              FirebaseFirestore.instance.doc('users/$uid'),
                          'products': items,
                          'orderedat': Timestamp.now(),
                          'status': 'Pending',
                          'totalamount': cart.totalAmount,
                          'address': addressController.text,
                          'postalcode': postalCodeController.text,
                          'city': cityController.text,
                          'phone': phone ?? phoneController.text,
                          'paymentmethod': selectedPayment,
                        });

                        cart.clear();
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Order placed successfully')),
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
