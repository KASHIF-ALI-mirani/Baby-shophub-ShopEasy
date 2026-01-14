// ignore_for_file: use_build_context_synchronously

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class VendorProductsScreen extends StatefulWidget {
  const VendorProductsScreen({super.key});

  @override
  State<VendorProductsScreen> createState() => _VendorProductsScreenState();
}

class _VendorProductsScreenState extends State<VendorProductsScreen> {
  String _searchQuery = '';
  final String vendorId =
      FirebaseAuth.instance.currentUser!.uid; // ✅ Current vendor ID

  Future<List<QueryDocumentSnapshot>> _fetchProducts() async {
    return (await FirebaseFirestore.instance
            .collection('products')
            .where('vendorId',
                isEqualTo: vendorId) // ✅ Only current vendor products
            .get())
        .docs;
  }

  void _showProductForm({DocumentSnapshot? product}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          top: 16,
          left: 16,
          right: 16,
        ),
        child: _ProductForm(
          product: product,
          vendorId: vendorId,
          onSave: () => setState(() {}),
        ),
      ),
    );
  }

  void _deleteProduct(String productId) async {
    await FirebaseFirestore.instance
        .collection('products')
        .doc(productId)
        .delete();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Products'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showProductForm(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search products...',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (val) {
                setState(() => _searchQuery = val.trim().toLowerCase());
              },
            ),
          ),
          Expanded(
            child: FutureBuilder<List<QueryDocumentSnapshot>>(
              future: _fetchProducts(),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final products = snap.data ?? [];
                final filtered = products.where((doc) {
                  final name = (doc['name'] ?? '').toString().toLowerCase();
                  return name.contains(_searchQuery);
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(child: Text('No products found.'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: filtered.length,
                  itemBuilder: (ctx, i) {
                    final prod = filtered[i];
                    final data = prod.data() as Map<String, dynamic>;
                    final imageUrl = data['image'] ?? '';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundImage:
                              imageUrl != '' ? NetworkImage(imageUrl) : null,
                          child:
                              imageUrl == '' ? const Icon(Icons.image) : null,
                        ),
                        title: Text(data['name'] ?? 'Unnamed'),
                        subtitle: Text('Rs. ${data['price']}'),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') {
                              _showProductForm(product: prod);
                            } else if (value == 'delete') {
                              _deleteProduct(prod.id);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                                value: 'delete', child: Text('Delete')),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductForm extends StatefulWidget {
  final DocumentSnapshot? product;
  final VoidCallback onSave;
  final String vendorId;

  const _ProductForm(
      {this.product, required this.onSave, required this.vendorId});

  @override
  State<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<_ProductForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _originalPriceController;
  late TextEditingController _descriptionController;
  late TextEditingController _imageController;

  DocumentReference? _selectedCategory;
  List<DocumentSnapshot> _categories = [];
  bool _isLoadingCategories = true;

  @override
  void initState() {
    super.initState();
    final data = widget.product?.data() as Map<String, dynamic>? ?? {};
    _nameController = TextEditingController(text: data['name']);
    _priceController = TextEditingController(text: data['price']?.toString());
    _originalPriceController =
        TextEditingController(text: data['originalprice']?.toString());
    _descriptionController =
        TextEditingController(text: data['description'] ?? '');
    _imageController = TextEditingController(text: data['image']);

    _loadCategories().then((_) {
      final categoryRef = data['categoryid'] as DocumentReference?;
      if (categoryRef != null) {
        setState(() {
          _selectedCategory = _categories
              .firstWhere(
                (cat) => cat.reference.id == categoryRef.id,
                orElse: () => _categories.first,
              )
              .reference;
        });
      }
    });
  }

  Future<void> _loadCategories() async {
    final snap = await FirebaseFirestore.instance
        .collection('categories')
        .where('vendorId',
            isEqualTo: widget.vendorId) // ✅ Only this vendor's categories
        .get();
    final docs = [...snap.docs];
    // Client-side sort by name to avoid composite index requirements
    docs.sort((a, b) {
      final aName =
          ((a.data())['name'] ?? '').toString();
      final bName =
          ((b.data())['name'] ?? '').toString();
      return aName.toLowerCase().compareTo(bName.toLowerCase());
    });
    setState(() {
      _categories = docs;
      _isLoadingCategories = false;
      if (_selectedCategory == null && _categories.isNotEmpty) {
        _selectedCategory = _categories.first.reference;
      }
    });
  }

  void _submit() async {
    if (!_formKey.currentState!.validate() || _selectedCategory == null) return;

    final productData = {
      'name': _nameController.text.trim(),
      'price': double.tryParse(_priceController.text.trim()) ?? 0.0,
      'originalprice':
          double.tryParse(_originalPriceController.text.trim()) ?? 0.0,
      'description': _descriptionController.text.trim(),
      'image': _imageController.text.trim(),
      'categoryid': _selectedCategory,
      'vendorId': widget.vendorId, // ✅ Vendor ownership
      'createdAt': FieldValue.serverTimestamp(),
    };

    final ref = FirebaseFirestore.instance.collection('products');
    if (widget.product != null) {
      await ref.doc(widget.product!.id).update(productData);
    } else {
      await ref.add(productData);
    }

    widget.onSave();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.product != null;

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          children: [
            Text(
              isEditing ? 'Edit Product' : 'Add Product',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Product Name'),
              validator: (val) =>
                  val == null || val.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _priceController,
              decoration: const InputDecoration(labelText: 'Price'),
              keyboardType: TextInputType.number,
              validator: (val) => val == null || double.tryParse(val) == null
                  ? 'Enter valid price'
                  : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _originalPriceController,
              decoration: const InputDecoration(labelText: 'Original Price'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 3,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _imageController,
              decoration: const InputDecoration(labelText: 'Image URL'),
            ),
            const SizedBox(height: 12),
            _isLoadingCategories
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : DropdownButtonFormField<DocumentReference>(
                    initialValue: _selectedCategory,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: _categories.map((doc) {
                      return DropdownMenuItem(
                        value: doc.reference,
                        child: Text(doc['name'] ?? 'Unnamed'),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() => _selectedCategory = val);
                    },
                    validator: (val) =>
                        val == null ? 'Please select a category' : null,
                  ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isLoadingCategories ? null : _submit,
              child: Text(isEditing ? 'Update' : 'Add'),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
