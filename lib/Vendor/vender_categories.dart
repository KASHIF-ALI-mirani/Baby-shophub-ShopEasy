import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class VendorCategoriesScreen extends StatefulWidget {
  final String? targetVendorId; // Optional: view categories for this vendor UID
  final String? targetVendorEmail; // Optional: resolve email to UID and view
  const VendorCategoriesScreen(
      {super.key, this.targetVendorId, this.targetVendorEmail});

  @override
  State<VendorCategoriesScreen> createState() => _VendorCategoriesScreenState();
}

class _VendorCategoriesScreenState extends State<VendorCategoriesScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? currentUser = FirebaseAuth.instance.currentUser;
  String? _effectiveVendorId; // Resolved vendor uid to target
  String? _effectiveVendorLabel; // For UI context (email or uid)

  @override
  void initState() {
    super.initState();
    _resolveTargetVendor();
  }

  Future<void> _resolveTargetVendor() async {
    // Priority: explicit vendorId -> email -> current user
    if (widget.targetVendorId != null && widget.targetVendorId!.isNotEmpty) {
      setState(() {
        _effectiveVendorId = widget.targetVendorId;
        _effectiveVendorLabel = widget.targetVendorId;
      });
      return;
    }
    if (widget.targetVendorEmail != null &&
        widget.targetVendorEmail!.isNotEmpty) {
      final snap = await _firestore
          .collection('users')
          .where('email', isEqualTo: widget.targetVendorEmail)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) {
        setState(() {
          _effectiveVendorId = snap.docs.first.id;
          _effectiveVendorLabel = widget.targetVendorEmail;
        });
        return;
      }
      setState(() {
        _effectiveVendorId = null;
        _effectiveVendorLabel = widget.targetVendorEmail;
      });
      return;
    }
    setState(() {
      _effectiveVendorId = currentUser?.uid;
      _effectiveVendorLabel = currentUser?.email ?? currentUser?.uid;
    });
  }

  /// ✅ Add new category for this vendor only
  void _showAddCategoryModal() {
    final formKey = GlobalKey<FormState>();
    String newCategoryName = '';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add Category"),
        content: Form(
          key: formKey,
          child: TextFormField(
            decoration: const InputDecoration(labelText: "Category Name"),
            validator: (value) =>
                value == null || value.isEmpty ? "Enter a name" : null,
            onChanged: (value) => newCategoryName = value,
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                await _firestore.collection('categories').add({
                  'name': newCategoryName,
                  'vendorId': currentUser?.uid, // ✅ Save vendor ID
                  'createdAt': FieldValue.serverTimestamp(),
                });
                Navigator.pop(context);
              }
            },
            child: const Text("Add"),
          ),
        ],
      ),
    );
  }

  /// ✅ Edit category name
  void _showEditCategoryModal(DocumentSnapshot doc) {
    final formKey = GlobalKey<FormState>();
    String updatedName = doc['name'];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Category"),
        content: Form(
          key: formKey,
          child: TextFormField(
            initialValue: updatedName,
            decoration: const InputDecoration(labelText: "Category Name"),
            validator: (value) =>
                value == null || value.isEmpty ? "Enter a name" : null,
            onChanged: (value) => updatedName = value,
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                await _firestore.collection('categories').doc(doc.id).update({
                  'name': updatedName,
                });
                Navigator.pop(context);
              }
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteCategory(String id) async {
    await _firestore.collection('categories').doc(id).delete();
  }

  /// Fetch all products from Laptop category across all vendors
  Future<void> _fetchAllLaptopProducts() async {
    try {
      // Step 1: Find all 'Laptop' categories from all vendors
      final laptopCategories = await _firestore
          .collection('categories')
          .where('name', isEqualTo: 'Laptop')
          .get();

      print('Found ${laptopCategories.docs.length} Laptop categories');

      if (laptopCategories.docs.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No Laptop categories found')),
          );
        }
        return;
      }

      // Step 2: Get all category references
      final categoryRefs =
          laptopCategories.docs.map((doc) => doc.reference).toList();

      // Step 3: Fetch all products that belong to any of these Laptop categories
      final List<QueryDocumentSnapshot> allLaptopProducts = [];

      for (final categoryRef in categoryRefs) {
        final productsSnapshot = await _firestore
            .collection('products')
            .where('categoryid', isEqualTo: categoryRef)
            .get();

        allLaptopProducts.addAll(productsSnapshot.docs);
      }

      print(
          'Found ${allLaptopProducts.length} laptop products across all vendors');

      // Step 4: Display the results
      if (mounted) {
        _showLaptopProductsDialog(allLaptopProducts);
      }
    } catch (e) {
      print('Error fetching laptop products: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  /// Show laptop products in a dialog
  void _showLaptopProductsDialog(List<QueryDocumentSnapshot> products) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Laptop Products (${products.length})'),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: ListView.builder(
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              final data = product.data() as Map<String, dynamic>;

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  leading: data['image'] != null &&
                          data['image'].toString().isNotEmpty
                      ? CircleAvatar(
                          backgroundImage: NetworkImage(data['image']),
                          radius: 20,
                        )
                      : const CircleAvatar(
                          radius: 20,
                          child: Icon(Icons.laptop),
                        ),
                  title: Text(data['name'] ?? 'Unknown Product'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Price: RS ${data['price'] ?? 'N/A'}'),
                      Text('Vendor: ${data['vendorId'] ?? 'Unknown'}'),
                      if (data['description'] != null)
                        Text(
                          data['description'],
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                  trailing: Text('Stock: ${data['stock'] ?? 'N/A'}'),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  /// Temporary function to delete and re-add Laptop category
  Future<void> _deleteAndReaddLaptopCategory() async {
    try {
      // Step 1: Find and delete all 'Laptop' categories
      final laptopCategories = await _firestore
          .collection('categories')
          .where('name', isEqualTo: 'Laptop')
          .get();

      print('Found ${laptopCategories.docs.length} Laptop categories');

      // Delete each Laptop category
      for (final doc in laptopCategories.docs) {
        print('Deleting Laptop category: ${doc.id}');
        await _firestore.collection('categories').doc(doc.id).delete();
      }

      print('All Laptop categories deleted successfully');

      // Step 2: Add a new 'Laptop' category
      print('Adding new Laptop category...');
      await _firestore.collection('categories').add({
        'name': 'Laptop',
        'vendorId': currentUser?.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('New Laptop category added successfully');

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
                  Text('Laptop category deleted and re-added successfully!')),
        );
      }
    } catch (e) {
      print('Error occurred: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isOwnView =
        _effectiveVendorId != null && currentUser?.uid == _effectiveVendorId;
    return Scaffold(
      appBar: AppBar(
          title: Text(isOwnView ? "My Categories" : "Vendor Categories")),
      body: StreamBuilder<QuerySnapshot>(
        // ✅ Fetch only this vendor's categories (client-side sort to avoid composite index requirement)
        stream: _effectiveVendorId == null
            ? const Stream.empty()
            : _firestore
                .collection('categories')
                .where('vendorId', isEqualTo: _effectiveVendorId)
                .snapshots(),
        builder: (context, snapshot) {
          if (_effectiveVendorId == null) {
            return Center(
              child: Text(
                (widget.targetVendorId != null ||
                        widget.targetVendorEmail != null)
                    ? "Vendor not found: ${_effectiveVendorLabel ?? ''}"
                    : "Please login as vendor to view categories.",
              ),
            );
          }
          if (snapshot.hasError) {
            return const Center(child: Text("Something went wrong"));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = [...snapshot.data!.docs];
          // Strong client-side guard: show only categories strictly owned by this vendor
          final vendorDocs = docs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            final owner = data['vendorId'];
            return owner != null && owner.toString() == _effectiveVendorId;
          }).toList();
          // Sort by createdAt desc if present, otherwise by name
          vendorDocs.sort((a, b) {
            final aData = a.data() as Map<String, dynamic>;
            final bData = b.data() as Map<String, dynamic>;
            final aTs = aData['createdAt'];
            final bTs = bData['createdAt'];
            if (aTs is Timestamp && bTs is Timestamp) {
              return bTs.compareTo(aTs);
            }
            final aName = (aData['name'] ?? '').toString();
            final bName = (bData['name'] ?? '').toString();
            return aName.toLowerCase().compareTo(bName.toLowerCase());
          });

          if (vendorDocs.isEmpty) {
            return const Center(
              child: Text("No categories found.\nTap + to add new.",
                  textAlign: TextAlign.center),
            );
          }

          return ListView.builder(
            itemCount: vendorDocs.length,
            itemBuilder: (context, index) {
              final doc = vendorDocs[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  title: Text((doc['name'] ?? '').toString()),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isOwnView)
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.teal),
                          onPressed: () => _showEditCategoryModal(doc),
                        ),
                      if (isOwnView)
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteCategory(doc.id),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: isOwnView
          ? Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                FloatingActionButton(
                  heroTag: "fetch_laptop_products",
                  onPressed: _fetchAllLaptopProducts,
                  backgroundColor: Colors.blue,
                  child: const Icon(Icons.laptop),
                ),
                const SizedBox(height: 16),
                FloatingActionButton(
                  heroTag: "delete_readd_laptop",
                  onPressed: _deleteAndReaddLaptopCategory,
                  backgroundColor: Colors.orange,
                  child: const Icon(Icons.refresh),
                ),
                const SizedBox(height: 16),
                FloatingActionButton(
                  heroTag: "add_category",
                  onPressed: _showAddCategoryModal,
                  child: const Icon(Icons.add),
                ),
              ],
            )
          : null,
    );
  }
}
