import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';

class ProductsScreen extends StatefulWidget {
  final String category;
  final String? initialQuery;

  const ProductsScreen({super.key, required this.category, this.initialQuery});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  String _searchQuery = '';
  Map<String, String> _categoryNames = {};
  Map<String, int> _soldCountMap = {};

  @override
  void initState() {
    super.initState();
    _loadCategoryNames();
    _calculateDynamicSoldCounts();
    _searchQuery = (widget.initialQuery ?? '').trim().toLowerCase();
  }

  Future<void> _loadCategoryNames() async {
    final snapshot =
        await FirebaseFirestore.instance.collection('categories').get();
    setState(() {
      _categoryNames = {
        for (var doc in snapshot.docs)
          doc.id: (doc.data()['name'] ?? '').toString().toLowerCase()
      };
    });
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

  Future<List<QueryDocumentSnapshot>> _fetchProducts() async {
    Query<Map<String, dynamic>> query =
        FirebaseFirestore.instance.collection('products');

    if (widget.category != 'all') {
      // Special handling for laptop category
      if (widget.category == 'laptop') {
        return await _fetchLaptopProductsFromAllVendors();
      } else {
        query = query.where(
          'categoryid',
          isEqualTo:
              FirebaseFirestore.instance.doc('categories/${widget.category}'),
        );
      }
    }

    return (await query.get()).docs;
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
      }

      return allLaptopProducts;
    } catch (e) {
      print('Error fetching laptop products: $e');
      return [];
    }
  }

  Future<String> _getCategoryTitle() async {
    if (widget.category == 'all') return 'All Products';
    if (widget.category == 'laptop') return 'Laptop Products';
    final doc = await FirebaseFirestore.instance
        .collection('categories')
        .doc(widget.category)
        .get();
    return doc.data()?['name']?.toString() ?? 'Category';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _getCategoryTitle(),
      builder: (ctx, titleSnap) {
        final title = titleSnap.data ?? 'Products';

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                title: Text(title),
                floating: true,
                snap: true,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => context.go('/categories'),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.shopping_cart_outlined),
                    onPressed: () => context.go('/cart'),
                  ),
                ],
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _SearchBarHeader(
                  initialText: widget.initialQuery ?? '',
                  onQueryChanged: (q) {
                    setState(() => _searchQuery = q.trim().toLowerCase());
                  },
                ),
              ),
              FutureBuilder<List<QueryDocumentSnapshot>>(
                future: _fetchProducts(),
                builder: (ctx, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: 6,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.72,
                          ),
                          itemBuilder: (ctx, i) => const _ShimmerCard(),
                        ),
                      ),
                    );
                  }

                  final allProducts = snap.data ?? [];
                  final filtered = allProducts.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final prodName =
                        (data['name'] as String? ?? '').toLowerCase();
                    final catRef = (data['categoryid'] as DocumentReference).id;
                    final catName = _categoryNames[catRef] ?? '';
                    return prodName.contains(_searchQuery) ||
                        catName.contains(_searchQuery);
                  }).toList();

                  if (filtered.isEmpty) {
                    return const SliverToBoxAdapter(
                      child: SizedBox(
                        height: 200,
                        child: Center(child: Text("No products found.")),
                      ),
                    );
                  }

                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: LayoutBuilder(
                        builder: (ctx, cons) {
                          int cols = cons.maxWidth > 1000
                              ? 4
                              : cons.maxWidth > 700
                                  ? 3
                                  : 2;
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: filtered.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: cols,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio:
                                  0.75, // Optimized for better proportions
                            ),
                            itemBuilder: (ctx, i) => _ProductCard(
                              data: filtered[i],
                              dynamicSold: _soldCountMap[filtered[i].id] ?? 0,
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProductCard extends StatelessWidget {
  final QueryDocumentSnapshot data;
  final int dynamicSold;

  const _ProductCard({required this.data, required this.dynamicSold});

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> d = data.data() as Map<String, dynamic>;
    final name = d['name']?.toString() ?? 'Unnamed';
    final price = _toDouble(d['price']);
    final orig = _toDouble(d['originalprice']);
    final rating = _toDouble(d['rating']);
    final img = d['image']?.toString().trim();
    final hasImage =
        img != null && img.isNotEmpty && Uri.tryParse(img)?.isAbsolute == true;

    return GestureDetector(
      onTap: () => context.go('/p_detail/${data.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
        ),
        child: Column(
          children: [
            Container(
              height: 140, // Increased for better image display
              decoration: BoxDecoration(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12)),
                image: hasImage
                    ? DecorationImage(
                        image: NetworkImage(img), fit: BoxFit.cover)
                    : null,
                color: hasImage ? null : Colors.grey[200],
              ),
              child: !hasImage
                  ? const Center(
                      child: Icon(Icons.image, size: 50, color: Colors.grey))
                  : null,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8), // Increased padding
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 11), // Slightly larger text
                        maxLines: 2, // Allow 2 lines for longer names
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4), // Increased spacing
                    Row(
                      children: [
                        Text("RS $price", style: const TextStyle(fontSize: 11)),
                        if (orig > 0.0) ...[
                          const SizedBox(width: 4),
                          Text("RS $orig",
                              style: const TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                  fontSize: 10,
                                  color: Colors.grey)),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        for (int i = 0; i < 5; i++)
                          i < rating
                              ? const Icon(Icons.star,
                                  size: 12, color: Colors.orange)
                              : i < rating + 0.5
                                  ? const Icon(Icons.star_half,
                                      size: 12, color: Colors.orange)
                                  : const Icon(Icons.star_border,
                                      size: 12, color: Colors.orange),
                        const SizedBox(width: 4),
                        Text(rating.toStringAsFixed(1),
                            style: const TextStyle(
                                fontSize: 10, fontWeight: FontWeight.w500)),
                        const SizedBox(width: 4),
                        Text("(${_getReviewCount(data.id)})",
                            style: const TextStyle(
                                fontSize: 9, color: Colors.grey)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text("$dynamicSold sold",
                        style:
                            const TextStyle(fontSize: 10, color: Colors.grey)),
                    const Spacer(),
                    // Add to Cart Button
                    SizedBox(
                      width: double.infinity,
                      height: 32, // Increased button height
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              Theme.of(context).colorScheme.primary,
                          foregroundColor:
                              Theme.of(context).colorScheme.onPrimary,
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () {
                          final cart = context.read<CartProvider>();
                          cart.addItem(data.id, name, price);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('$name added to cart'),
                              backgroundColor:
                                  Theme.of(context).colorScheme.secondary,
                            ),
                          );
                        },
                        child: const Text('Add to Cart',
                            style: TextStyle(fontSize: 10)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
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

  int _getReviewCount(String productId) {
    // This would ideally fetch from Firestore, but for now return a placeholder
    // In a real implementation, you'd want to cache this data
    final Map<String, dynamic> d = data.data() as Map<String, dynamic>;
    final rating = _toDouble(d['rating']);
    return (rating * 10).round(); // Placeholder based on rating
  }
}

class _ShimmerCard extends StatelessWidget {
  const _ShimmerCard();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Container(
              height: 130,
              width: double.infinity,
              color: Colors.grey[300],
            ),
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 12, width: 60),
                  SizedBox(height: 8),
                  SizedBox(height: 12, width: 100),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchBarHeader extends SliverPersistentHeaderDelegate {
  final ValueChanged<String> onQueryChanged;
  final String initialText;
  final TextEditingController controller;

  _SearchBarHeader({required this.onQueryChanged, this.initialText = ''})
      : controller = TextEditingController(text: initialText);

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.grey.shade200,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white,
          hintText: 'Search ',
          suffixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        onChanged: (q) {
          onQueryChanged(q);
        },
      ),
    );
  }

  @override
  double get maxExtent => 50;
  @override
  double get minExtent => 50;
  @override
  bool shouldRebuild(covariant _SearchBarHeader old) =>
      old.onQueryChanged != onQueryChanged || old.initialText != initialText;
}
