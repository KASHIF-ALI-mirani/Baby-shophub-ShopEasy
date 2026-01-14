// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  int selectedIndex = 0;
  List<QueryDocumentSnapshot> categoryDocs = [];
  Map<String, int> _soldCountMap = {};

  @override
  void initState() {
    super.initState();
    FirebaseFirestore.instance
        .collection('categories')
        .orderBy('name')
        .snapshots()
        .listen((snapshot) {
      print('Categories fetched: ${snapshot.docs.length}');
      for (final doc in snapshot.docs) {
        print('Category: ${doc['name']} (ID: ${doc.id})');
      }
      setState(() {
        categoryDocs = snapshot.docs;
      });
    });

    _calculateDynamicSoldCounts();
  }

  Future<void> _calculateDynamicSoldCounts() async {
    final ordersSnapshot =
        await FirebaseFirestore.instance.collection('orders').get();
    final Map<String, int> soldMap = {};

    for (var orderDoc in ordersSnapshot.docs) {
      final order = orderDoc.data();
      final products = order['products'] as List<dynamic>? ?? [];

      for (var item in products) {
        final productRef = item['productid'] as DocumentReference;
        final id = productRef.id;

        final rawQty = item['quantity'];
        final int quantity =
            rawQty is int ? rawQty : int.tryParse(rawQty.toString()) ?? 1;

        soldMap[id] = (soldMap[id] ?? 0) + quantity;
      }
    }

    setState(() {
      _soldCountMap = soldMap;
    });
  }

  /// Debug function to check all products in database
  Future<void> _debugProducts() async {
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('products').get();

      print('=== DEBUG: All Products in Database ===');
      print('Total products: ${snapshot.docs.length}');

      // Check for laptop products specifically
      int laptopProductCount = 0;

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final categoryRef = data['categoryid'];
        print(
            'Product: "${data['name']}" (ID: ${doc.id}, Category: $categoryRef)');

        // Check if this product belongs to a laptop category
        if (categoryRef != null) {
          try {
            final categoryDoc = await categoryRef.get();
            if (categoryDoc.exists && categoryDoc['name'] == 'Laptop') {
              laptopProductCount++;
              print('  -> This is a LAPTOP product!');
            }
          } catch (e) {
            print('  -> Error checking category: $e');
          }
        }
      }

      print('=== SUMMARY ===');
      print('Total products: ${snapshot.docs.length}');
      print('Laptop products: $laptopProductCount');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Found ${snapshot.docs.length} products, $laptopProductCount laptop products'),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      print('Error debugging products: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  /// Debug function to check all categories in database
  Future<void> _debugCategories() async {
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('categories').get();

      print('=== DEBUG: All Categories in Database ===');
      print('Total categories: ${snapshot.docs.length}');

      for (final doc in snapshot.docs) {
        final data = doc.data();
        print(
            'Category: "${data['name']}" (ID: ${doc.id}, Vendor: ${data['vendorId']})');
      }

      // Check specifically for laptop categories
      final laptopCategories = snapshot.docs
          .where((doc) => doc['name']?.toString().toLowerCase() == 'laptop')
          .toList();

      print('Laptop categories found: ${laptopCategories.length}');
      for (final doc in laptopCategories) {
        final data = doc.data();
        print(
            'Laptop category: "${data['name']}" (ID: ${doc.id}, Vendor: ${data['vendorId']})');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Found ${snapshot.docs.length} categories, ${laptopCategories.length} laptop categories'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      print('Error debugging categories: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Deduplicate categories by name - keep only unique category names
    final uniqueCategories = <String, Map<String, dynamic>>{};
    print('Processing ${categoryDocs.length} categories for deduplication');

    for (final doc in categoryDocs) {
      final categoryName = doc['name']?.toString() ?? '';
      print('Processing category: "$categoryName"');

      if (categoryName.isNotEmpty &&
          !uniqueCategories.containsKey(categoryName)) {
        uniqueCategories[categoryName] = {
          'name': categoryName,
          'reference': doc.reference,
          'id': doc.id,
        };
        print('Added unique category: "$categoryName"');
      } else if (uniqueCategories.containsKey(categoryName)) {
        print('Skipped duplicate category: "$categoryName"');
      }
    }

    print('Final unique categories: ${uniqueCategories.keys.toList()}');

    final fullList = [
      {
        'name': 'All Products',
        'reference': null,
        'id': 'all',
      },
      ...uniqueCategories.values.map((category) {
        // For laptop category, use a special identifier
        if (category['name'] == 'Laptop') {
          return {
            'name': category['name'],
            'reference': category['reference'],
            'id': 'laptop', // Special ID for laptop category
          };
        }
        return category;
      }),
    ];

    final selectedItem = fullList[selectedIndex];
    final selectedCategoryRef = selectedItem['reference'] as DocumentReference?;
    final selectedCategoryId = selectedItem['id'] as String;

    print('=== Category Selection ===');
    print('Selected index: $selectedIndex');
    print('Selected item: $selectedItem');
    print('Selected category ID: $selectedCategoryId');
    print('Selected category ref: $selectedCategoryRef');

    return Scaffold(
      appBar: AppBar(
        title: const Text("Categories"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.inventory),
            onPressed: _debugProducts,
            tooltip: 'Debug Products',
          ),
          IconButton(
            icon: const Icon(Icons.bug_report),
            onPressed: _debugCategories,
            tooltip: 'Debug Categories',
          ),
        ],
      ),
      body: Row(
        children: [
          Expanded(
            flex: 2,
            child: ListView.builder(
              itemCount: fullList.length,
              itemBuilder: (context, index) {
                final name = fullList[index]['name'] ?? '';
                final isSelected = index == selectedIndex;
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Theme.of(context)
                              .colorScheme
                              .primary
                              .withOpacity(0.1)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      title: Text(
                        name,
                        style: TextStyle(
                          fontSize: 14,
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      onTap: () => setState(() => selectedIndex = index),
                    ),
                  ),
                );
              },
            ),
          ),
          Expanded(
            flex: 3,
            child: _ProductList(
              categoryRef: selectedCategoryRef,
              categoryId: selectedCategoryId,
              soldCountMap: _soldCountMap,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductList extends StatelessWidget {
  final DocumentReference? categoryRef;
  final String categoryId;
  final Map<String, int> soldCountMap;

  const _ProductList({
    required this.categoryRef,
    required this.categoryId,
    required this.soldCountMap,
  });

  Future<List<QueryDocumentSnapshot>> fetchTopProducts() async {
    print('=== fetchTopProducts called ===');
    print('categoryId: $categoryId');
    print('categoryRef: $categoryRef');

    Query query = FirebaseFirestore.instance.collection('products');

    if (categoryRef != null) {
      // For laptop category, fetch products from ALL laptop categories
      if (categoryId == 'laptop' ||
          (categoryRef?.path.contains('Laptop') ?? false)) {
        print('Detected laptop category, fetching from all vendors...');
        return await _fetchLaptopProductsFromAllVendors();
      } else {
        print('Regular category, using single category reference');
        query = query.where('categoryid', isEqualTo: categoryRef);
      }
    } else {
      print('No category reference, fetching all products');
    }

    final snapshot = await query.get();
    print('Regular query returned ${snapshot.docs.length} products');
    return snapshot.docs;
  }

  /// Fetch products from all laptop categories across all vendors
  Future<List<QueryDocumentSnapshot>>
      _fetchLaptopProductsFromAllVendors() async {
    try {
      // Step 1: Find all 'Laptop' categories from all vendors
      final laptopCategories = await FirebaseFirestore.instance
          .collection('categories')
          .where('name', isEqualTo: 'Laptop')
          .get();

      print(
          'Found ${laptopCategories.docs.length} Laptop categories for product fetching');

      if (laptopCategories.docs.isEmpty) {
        return [];
      }

      // Step 2: Get all category references
      final categoryRefs =
          laptopCategories.docs.map((doc) => doc.reference).toList();

      // Step 3: Fetch all products that belong to any of these Laptop categories
      final List<QueryDocumentSnapshot> allLaptopProducts = [];

      for (final categoryRef in categoryRefs) {
        final productsSnapshot = await FirebaseFirestore.instance
            .collection('products')
            .where('categoryid', isEqualTo: categoryRef)
            .get();

        allLaptopProducts.addAll(productsSnapshot.docs);
        print(
            'Found ${productsSnapshot.docs.length} products for category ${categoryRef.id}');
      }

      print('Total laptop products found: ${allLaptopProducts.length}');
      return allLaptopProducts;
    } catch (e) {
      print('Error fetching laptop products: $e');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<QueryDocumentSnapshot>>(
      future: fetchTopProducts(),
      builder: (context, productSnap) {
        if (productSnap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!productSnap.hasData || productSnap.data!.isEmpty) {
          return const Center(
              child: Text("No products found for this category."));
        }

        final products = productSnap.data!;
        final sorted = [...products]..sort((a, b) {
            final soldA = soldCountMap[a.id] ?? 0;
            final soldB = soldCountMap[b.id] ?? 0;
            return soldB.compareTo(soldA);
          });

        final topTwo = sorted.take(2).toList();

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: topTwo.length + 1,
          itemBuilder: (context, i) {
            if (i < topTwo.length) {
              return _ProductCard(
                data: topTwo[i],
                dynamicSold: soldCountMap[topTwo[i].id] ?? 0,
              );
            } else {
              return Center(
                child: TextButton(
                  onPressed: () => context.push('/products', extra: categoryId),
                  child: const Text("See All"),
                ),
              );
            }
          },
        );
      },
    );
  }
}

class _ProductCard extends StatelessWidget {
  final QueryDocumentSnapshot data;
  final int dynamicSold;

  const _ProductCard({
    required this.data,
    required this.dynamicSold,
  });

  Future<double> _fetchAverageRating(DocumentReference productRef) async {
    final snap = await FirebaseFirestore.instance
        .collection('feedbacks')
        .where('productid', isEqualTo: productRef)
        .get();

    if (snap.docs.isEmpty) return 0.0;

    final ratings = snap.docs.map((d) => (d['rating'] ?? 0) as num).toList();
    final avg = ratings.reduce((a, b) => a + b) / ratings.length;
    return avg.toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final product = data.data()! as Map<String, dynamic>;
    final imageUrl = product['image'] as String? ?? '';
    final productRef = data.reference;

    return GestureDetector(
      onTap: () => context.go('/p_detail/${data.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 140,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12)),
                image: imageUrl.isNotEmpty
                    ? DecorationImage(
                        image: NetworkImage(imageUrl), fit: BoxFit.cover)
                    : null,
              ),
              child: imageUrl.isEmpty
                  ? const Center(child: Icon(Icons.image, size: 50))
                  : null,
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product['name'] ?? '',
                    style: const TextStyle(
                        fontWeight: FontWeight.w400, fontSize: 11),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text("RS ${product['price']}",
                          style: const TextStyle(color: Colors.black)),
                      if (product['originalprice'] != null &&
                          _toDouble(product['originalprice']) > 0 &&
                          _toDouble(product['originalprice']) >
                              _toDouble(product['price'])) ...[
                        const SizedBox(width: 6),
                        Text(
                          "RS ${product['originalprice']}",
                          style: const TextStyle(
                            decoration: TextDecoration.lineThrough,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  FutureBuilder<double>(
                    future: _fetchAverageRating(productRef),
                    builder: (context, snapshot) {
                      final rating = snapshot.data ?? 0.0;
                      return Row(
                        children: [
                          ...List.generate(5, (index) {
                            if (rating >= index + 1) {
                              return const Icon(Icons.star,
                                  size: 14, color: Colors.orange);
                            } else if (rating >= index + 0.5) {
                              return const Icon(Icons.star_half,
                                  size: 14, color: Colors.orange);
                            } else {
                              return const Icon(Icons.star_border,
                                  size: 14, color: Colors.orange);
                            }
                          }),
                          const SizedBox(width: 4),
                          Text(rating.toStringAsFixed(1),
                              style: const TextStyle(fontSize: 12)),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                "Sold: $dynamicSold",
                style: const TextStyle(fontSize: 12, color: Colors.red),
              ),
            ),
            const SizedBox(height: 8),
            // Add to Cart Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: SizedBox(
                width: double.infinity,
                height: 32,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    final cart = context.read<CartProvider>();
                    final productName =
                        product['name']?.toString() ?? 'Product';
                    final productPrice = _toDouble(product['price']);
                    cart.addItem(data.id, productName, productPrice);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('$productName added to cart'),
                        backgroundColor:
                            Theme.of(context).colorScheme.secondary,
                      ),
                    );
                  },
                  child:
                      const Text('Add to Cart', style: TextStyle(fontSize: 12)),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  double _toDouble(dynamic v) {
    if (v is int) return v.toDouble();
    if (v is double) return v;
    if (v is String) return double.tryParse(v) ?? 0.0;
    return 0.0;
  }
}
