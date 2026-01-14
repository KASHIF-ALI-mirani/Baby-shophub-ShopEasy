import 'package:babyshophub/screens/drawer.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static Future<Map<String, int>> _calculateDynamicSoldCounts() async {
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

    return soldMap;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            title: const Text('ShopEasy Soluction'),
            floating: true,
            snap: true,
            leading: Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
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
            delegate: _SearchBarHeader(),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              child: SizedBox(
                height: 80,
                child: FutureBuilder<QuerySnapshot>(
                  future: FirebaseFirestore.instance
                      .collection('categories')
                      .limit(5)
                      .get(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = snapshot.data?.docs ?? [];

                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final category =
                            docs[index].data() as Map<String, dynamic>;
                        final label = category['name'] ?? 'Unknown';
                        final id = docs[index].id;

////// blow search bar icons for categories
                        ///
                        final iconList = [
                          Icons.local_grocery_store,
                          Icons.shopping_cart,
                          Icons.watch,
                          Icons.laptop,
                          Icons.hiking,
                        ];

                        return GestureDetector(
                          onTap: () => context.go('/products', extra: id),
                          child: _CategoryIcon(
                            label: label,
                            icon: iconList[index % iconList.length],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _BestSellerCarousel(),
          ),
          const SliverToBoxAdapter(
            child: SizedBox(height: 16),
          ),
          const _SliverHorizontalProductListWithHeader("On Sale Today"),
          SliverToBoxAdapter(
            child: _sectionTitle(
              context,
              "Clothing",
              () => context.go('/categories'),
            ),
          ),
          _SliverHorizontalProductListForClothing(),
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
              height: 80,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(
                child: Text(
                  "BLACK FRIDAY SALE",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _sectionTitle(
              context,
              "All products",
              () => context.go('/categories'),
            ),
          ),
          _SliverHorizontalProductList(),
          SliverToBoxAdapter(
            child: _sectionTitle(
              context,
              "New Collections",
              () => context.go('/categories'),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.of(context).size.width * 0.75,
              child: FutureBuilder<QuerySnapshot>(
                future: FirebaseFirestore.instance
                    .collection('products')
                    .orderBy('createdAt', descending: true)
                    .limit(
                        12) // fetch extra to ensure we can show 6 with images
                    .get(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError || snap.data == null) {
                    return const Center(child: Text('No collections found'));
                  }

                  final docs = snap.data!.docs;
                  // pick up to 6 recent products that have valid image urls
                  final recentWithImages = docs
                      .map((d) => d.data() as Map<String, dynamic>)
                      .where((data) {
                        final img = data['image']?.toString().trim() ?? '';
                        return img.isNotEmpty &&
                            Uri.tryParse(img)?.isAbsolute == true;
                      })
                      .take(6)
                      .toList();

                  final images = List<String>.generate(6, (i) {
                    if (i < recentWithImages.length)
                      return recentWithImages[i]['image'] as String;
                    return '';
                  });

                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    itemCount: 2,
                    separatorBuilder: (_, __) => const SizedBox(width: 16),
                    itemBuilder: (context, index) {
                      return AspectRatio(
                        aspectRatio: 4 / 3,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final colWidth = constraints.maxWidth / 4;
                            final rowHeight = constraints.maxHeight / 3;

                            List<Widget> tiles = [
                              _gridTile(
                                  0, 0, 2, 1, colWidth, rowHeight, images[0]),
                              _gridTile(
                                  2, 0, 1, 1, colWidth, rowHeight, images[1]),
                              _gridTile(
                                  0, 1, 3, 2, colWidth, rowHeight, images[2]),
                              _gridTile(
                                  0, 3, 1, 1, colWidth, rowHeight, images[3]),
                              _gridTile(
                                  1, 3, 1, 1, colWidth, rowHeight, images[4]),
                              _gridTile(
                                  2, 3, 1, 1, colWidth, rowHeight, images[5]),
                            ];

                            return Stack(children: tiles);
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],
      ),
    );
  }

  static Widget _sectionTitle(
      BuildContext context, String title, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          GestureDetector(
            onTap: onTap,
            child: const Text("See All", style: TextStyle(color: Colors.teal)),
          )
        ],
      ),
    );
  }
}

//all products fetch in home
class _SliverHorizontalProductList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: SizedBox(
        height: 260,
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('products')
              .orderBy('name', descending: false)
              .limit(20)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return const Center(
                child: Text(
                  "Error loading products",
                  style: TextStyle(color: Colors.red),
                ),
              );
            }
            final docs = snapshot.data?.docs ?? const [];
            if (docs.isEmpty) {
              return const Center(child: Text("No products found"));
            }

            return ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: docs.length,
              itemBuilder: (context, index) {
                final doc = docs[index];
                return ProductCard(
                  doc: doc,
                  dynamicSold: 0,
                );
              },
            );
          },
        ),
      ),
    );
  }
}

//////fetch clouths only
class _SliverHorizontalProductListForClothing extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: SizedBox(
        height: 260,
        child: FutureBuilder(
          future: Future.wait([
            FirebaseFirestore.instance
                .collection('products')
                .where(
                  'categoryid',
                  isEqualTo: FirebaseFirestore.instance
                      .doc('categories/BtO2KW3iwoE9zx2xW8i8'),
                )
                .limit(10)
                .get(),
            HomeScreen._calculateDynamicSoldCounts(),
          ]),
          builder: (context, AsyncSnapshot<List<dynamic>> snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return const Center(child: Text("Error loading products"));
            }
            if (!snapshot.hasData) {
              return const Center(child: Text("No products found"));
            }

            if (snapshot.hasData) {
              final docs = snapshot.data![0].docs;
              final soldCounts = snapshot.data![1] as Map<String, int>;

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  return ProductCard(
                    doc: doc,
                    dynamicSold: soldCounts[doc.id] ?? 0,
                  );
                },
              );
            }
            return const Center(
              child: CircularProgressIndicator(),
            );
          },
        ),
      ),
    );
  }
}

class _SliverHorizontalProductListWithHeader extends StatelessWidget {
  final String title;

  const _SliverHorizontalProductListWithHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        height: 280,
        color: Colors.teal.shade50,
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                title,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w400),
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned(
                    left: 16,
                    top: 50,
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: "LIMITED\n ",
                            style: TextStyle(
                              fontSize: 30,
                              color: Colors.teal.withOpacity(0.2),
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                          TextSpan(
                            text: "TIME\n ",
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w500,
                              color: Colors.teal.withOpacity(0.2),
                            ),
                          ),
                          TextSpan(
                            text: "OFFERS",
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                              color: Colors.teal.withOpacity(0.2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  FutureBuilder(
                    future: Future.wait([
                      FirebaseFirestore.instance.collection('products').get(),
                      HomeScreen._calculateDynamicSoldCounts(),
                    ]),
                    builder: (context, AsyncSnapshot<List<dynamic>> snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      } else if (snapshot.hasError) {
                        return const Center(
                            child: Text("Error loading products"));
                      } else if (!snapshot.hasData ||
                          snapshot.data![0].docs.isEmpty) {
                        return const Center(child: Text("No products found"));
                      }

                      final filteredDocs = snapshot.data![0].docs.where((doc) {
                        if (doc.data() is! Map<String, dynamic>) return false;
                        final data = doc.data() as Map<String, dynamic>;
                        double toDouble(dynamic v) {
                          if (v is num) return v.toDouble();
                          return double.tryParse(v?.toString() ?? '') ?? 0.0;
                        }

                        final orig = toDouble(data['originalprice']);
                        final price = toDouble(data['price']);
                        return orig > 0 && orig > price;
                      }).toList();

                      final soldCounts = snapshot.data![1] as Map<String, int>;

                      if (filteredDocs.isEmpty) {
                        return const Center(child: Text("No products on sale"));
                      }

                      return ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.only(left: 140, right: 16),
                        itemCount: filteredDocs.length,
                        itemBuilder: (context, index) {
                          final doc = filteredDocs[index];
                          return Container(
                            width:
                                150, // Increased width for better proportions
                            margin: const EdgeInsets.only(right: 8),
                            child: SmallProductCard(
                              doc: doc,
                              dynamicSold: soldCounts[doc.id] ?? 0,
                            ),
                          );
                        },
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
  }
}

Widget _gridTile(int row, int col, int rowSpan, int colSpan, double colWidth,
    double rowHeight, String imageUrl) {
  return Positioned(
    left: col * colWidth,
    top: row * rowHeight,
    width: colSpan * colWidth,
    height: rowSpan * rowHeight,
    child: Container(
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        image: DecorationImage(
          image: NetworkImage(imageUrl),
          fit: BoxFit.cover,
        ),
      ),
    ),
  );
}

class _SearchBarHeader extends SliverPersistentHeaderDelegate {
  final TextEditingController controller = TextEditingController();

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    void goToSearch(String q) {
      final query = q.trim();
      if (query.isEmpty) return;
      context.go('/products', extra: {
        'category': 'all',
        'query': query,
      });
    }

    return Container(
      color: Colors.grey.shade200,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
      alignment: Alignment.center,
      child: TextField(
        controller: controller,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          contentPadding:
              const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
          filled: true,
          fillColor: Colors.white,
          hintText: 'Search for products',
          suffixIcon: IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => goToSearch(controller.text),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        onSubmitted: goToSearch,
      ),
    );
  }

  @override
  double get maxExtent => 40;

  @override
  double get minExtent => 40;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) =>
      false;
}

class _CategoryIcon extends StatelessWidget {
  final String label;
  final IconData icon;

  const _CategoryIcon({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.teal.shade50,
            child: Icon(icon, color: Colors.teal),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  final DocumentSnapshot doc;
  final int dynamicSold;

  const ProductCard({
    super.key,
    required this.doc,
    required this.dynamicSold,
  });

  @override
  Widget build(BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    final name = data['name']?.toString() ?? 'Unnamed';
    final price = _toDouble(data['price']);
    final orig = _toDouble(data['originalprice']);
    final img = data['image']?.toString().trim();
    final hasImage =
        img != null && img.isNotEmpty && Uri.tryParse(img)?.isAbsolute == true;

    return GestureDetector(
      onTap: () => context.go('/p_detail/${doc.id}'),
      child: Container(
        width: 170,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(12)),
                ),
                child: hasImage
                    ? ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(12)),
                        child: Image.network(
                          img,
                          fit: BoxFit.cover,
                          width: double.infinity,
                        ),
                      )
                    : const Center(child: Icon(Icons.image, size: 50)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w600),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        "RS $price",
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                      if (orig > 0.0) ...[
                        const SizedBox(width: 4),
                        Text(
                          "RS $orig",
                          style: const TextStyle(
                            decoration: TextDecoration.lineThrough,
                            fontSize: 9,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Text(
                "Sold: $dynamicSold",
                style: const TextStyle(fontSize: 12, color: Colors.red),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: SizedBox(
                width: double.infinity,
                height: 32,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    final cart = context.read<CartProvider>();
                    cart.addItem(doc.id, name, price);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Added to cart')),
                    );
                  },
                  child: const Text('Add to Cart'),
                ),
              ),
            ),
            const SizedBox(height: 6),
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

class SmallProductCard extends StatelessWidget {
  final DocumentSnapshot doc;
  final int dynamicSold;

  const SmallProductCard({
    super.key,
    required this.doc,
    required this.dynamicSold,
  });

  @override
  Widget build(BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    final name = data['name']?.toString() ?? 'Unnamed';
    final price = _toDouble(data['price']);
    final orig = _toDouble(data['originalprice']);
    final img = data['image']?.toString().trim();
    final hasImage =
        img != null && img.isNotEmpty && Uri.tryParse(img)?.isAbsolute == true;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: GestureDetector(
        onTap: () => context.go('/p_detail/${doc.id}'),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(12)),
                  ),
                  child: hasImage
                      ? ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(12)),
                          child: Image.network(
                            img,
                            fit: BoxFit.cover,
                            width: double.infinity,
                          ),
                        )
                      : const Center(child: Icon(Icons.image, size: 40)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w500, fontSize: 11),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(
                          "RS $price",
                          style: const TextStyle(
                              color: Colors.black, fontSize: 10),
                        ),
                        if (orig > 0.0) ...[
                          const SizedBox(width: 4),
                          Text(
                            "RS $orig",
                            style: const TextStyle(
                              decoration: TextDecoration.lineThrough,
                              color: Colors.grey,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Text(
                  "Sold: $dynamicSold",
                  style: const TextStyle(fontSize: 12, color: Colors.red),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: SizedBox(
                  width: double.infinity,
                  height: 30,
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
                      cart.addItem(doc.id, name, price);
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
              ),
              const SizedBox(height: 8),
            ],
          ),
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

class _BestSellerCarousel extends StatefulWidget {
  @override
  State<_BestSellerCarousel> createState() => _BestSellerCarouselState();
}

class _BestSellerCarouselState extends State<_BestSellerCarousel> {
  final PageController _controller = PageController();
  int _currentPage = 0;

  final List<Map<String, String>> items = [
    {
      "title": "BEST SELLER",
      "subtitle": "Vintage washed toddler T-Shirt",
      "image": "https://shop.waterbabies.co.uk/cdn/shop/products/OTKTS1.jpg",
    },
    {
      "title": "FEATURED",
      "subtitle": "Top trending baby gear of the month",
      "image":
          "https://m.media-amazon.com/images/I/41dCKM+TKzL._SR290,290_.jpg",
    },
    {
      "title": "RECOMMENDED",
      "subtitle": "Specially picked for your baby",
      "image":
          "https://static-01.daraz.pk/p/584c4eb6d34a7d6a3c219391a4314d38.jpg",
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 140,
          child: PageView.builder(
            controller: _controller,
            itemCount: items.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
            },
            itemBuilder: (context, index) {
              final item = items[index];

              return GestureDetector(
                onTap: () => context.go('/categories'),
                child: Container(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(color: Colors.black12, blurRadius: 4)
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              item['title']!,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.teal,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item['subtitle']!,
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(40),
                        child: Image.network(
                          item['image']!,
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(items.length, (index) {
            final isActive = index == _currentPage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              height: 6,
              width: isActive ? 18 : 6,
              decoration: BoxDecoration(
                color: isActive ? Colors.teal : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    );
  }
}
