import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';

class ProductDetailScreen extends StatefulWidget {
  final String productId;

  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

// --- Add Review Form Widget ---
class AddReviewForm extends StatefulWidget {
  final DocumentReference productRef;
  const AddReviewForm({Key? key, required this.productRef}) : super(key: key);

  @override
  State<AddReviewForm> createState() => _AddReviewFormState();
}

class _AddReviewFormState extends State<AddReviewForm> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _commentController = TextEditingController();
  int _rating = 0;
  bool _submitting = false;

  Future<void> _submitReview() async {
    if (!_formKey.currentState!.validate() || _rating == 0) return;
    setState(() => _submitting = true);
    try {
      await FirebaseFirestore.instance.collection('feedbacks').add({
        'productid': widget.productRef,
        'userid': FirebaseFirestore.instance
            .collection('users')
            .doc('currentUserId'), // Replace with actual user id
        'comment': _commentController.text,
        'rating': _rating,
        'timestamp': FieldValue.serverTimestamp(),
      });
      _commentController.clear();
      setState(() => _rating = 0);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Review submitted!')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to submit review')));
    } finally {
      setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Add a Review',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: List.generate(5, (index) {
                  return IconButton(
                    icon: Icon(
                      index < _rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                    ),
                    onPressed: () {
                      setState(() {
                        _rating = index + 1;
                      });
                    },
                  );
                }),
              ),
              TextFormField(
                controller: _commentController,
                decoration: const InputDecoration(labelText: 'Comment'),
                validator: (value) => value == null || value.isEmpty
                    ? 'Please enter a comment'
                    : null,
                maxLines: 2,
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _submitting ? null : _submitReview,
                child: _submitting
                    ? const CircularProgressIndicator()
                    : const Text('Submit'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late final DocumentReference productRef;

  @override
  void initState() {
    super.initState();
    productRef =
        FirebaseFirestore.instance.collection('products').doc(widget.productId);
  }

  Future<Map<String, dynamic>> _getProduct() async {
    final doc = await productRef.get();
    return doc.data() as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> _getUser(DocumentReference userRef) async {
    try {
      final snap = await userRef.get();
      final data = snap.data() as Map<String, dynamic>;
      return {'name': data['name'] ?? 'Anonymous'};
    } catch (_) {
      return {'name': 'Unknown'};
    }
  }

  Future<List<Map<String, dynamic>>> _getFeedbacks() async {
    final snap = await FirebaseFirestore.instance
        .collection('feedbacks')
        .where('productid', isEqualTo: productRef)
        .get();

    final feedbacks = await Future.wait(snap.docs.map((doc) async {
      final data = doc.data();
      final user = await _getUser(data['userid']);
      return {
        'user': user['name'],
        'comment': data['comment'] ?? '',
        'rating': data['rating'] ?? 0,
      };
    }));

    return feedbacks;
  }

  Widget _buildRatingStars(double rating) {
    return Row(
      children: List.generate(5, (i) {
        if (rating >= i + 1) {
          return const Icon(Icons.star, color: Colors.orange, size: 20);
        } else if (rating >= i + 0.5) {
          return const Icon(Icons.star_half, color: Colors.orange, size: 20);
        } else {
          return const Icon(Icons.star_border, color: Colors.orange, size: 20);
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _getProduct(),
      builder: (context, productSnap) {
        if (!productSnap.hasData) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        final product = productSnap.data!;
        final name = product['name'] ?? 'Product';
        final description = product['description'] ?? '';
        final price = product['price'] ?? 0.0;
        final image = product['image']?.toString().trim();
        final hasValidImage = image != null &&
            image.isNotEmpty &&
            Uri.tryParse(image)?.isAbsolute == true;

        return Scaffold(
          appBar: AppBar(
            title: Text(name),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.go('/'),
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.all(16.0),
            child: ListView(
              children: [
                Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color:
                        hasValidImage ? Colors.transparent : Colors.grey[300],
                    borderRadius: BorderRadius.circular(12),
                    image: hasValidImage
                        ? DecorationImage(
                            image: NetworkImage(image),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: !hasValidImage
                      ? const Center(
                          child:
                              Icon(Icons.image, size: 100, color: Colors.grey))
                      : null,
                ),
                const SizedBox(height: 16),
                Text(name,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('RS $price', style: const TextStyle(fontSize: 18)),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: TextStyle(fontSize: 10, color: Colors.grey[800]),
                ),
                const SizedBox(height: 16),

                /// --- Average Rating Stars ---
                FutureBuilder<List<Map<String, dynamic>>>(
                  future: _getFeedbacks(),
                  builder: (context, feedbackSnap) {
                    if (!feedbackSnap.hasData) return const SizedBox();
                    final reviews = feedbackSnap.data!;
                    if (reviews.isEmpty) {
                      return const Text("No feedback yet.",
                          style: TextStyle(color: Colors.grey));
                    }

                    final average = reviews
                            .map((r) => r['rating'] as num)
                            .reduce((a, b) => a + b) /
                        reviews.length;

                    return Row(
                      children: [
                        _buildRatingStars(average.toDouble()),
                        const SizedBox(width: 8),
                        Text("(${average.toStringAsFixed(1)})",
                            style: const TextStyle(fontSize: 14)),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    Provider.of<CartProvider>(context, listen: false).addItem(
                      widget.productId,
                      name,
                      (price is int) ? price.toDouble() : price,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Added to cart')),
                    );
                  },
                  child: const Text('Add to Cart'),
                ),
                const SizedBox(height: 24),
                const Text('Reviews and Ratings',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),

                FutureBuilder<List<Map<String, dynamic>>>(
                  future: _getFeedbacks(),
                  builder: (context, feedbackSnap) {
                    if (feedbackSnap.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!feedbackSnap.hasData || feedbackSnap.data!.isEmpty) {
                      return const Text('No reviews yet.');
                    }

                    final reviews = feedbackSnap.data!;
                    final visible = reviews.take(2).toList();

                    List<Widget> reviewTiles = visible
                        .map((review) => ListTile(
                              leading:
                                  const CircleAvatar(child: Icon(Icons.person)),
                              title: Row(
                                children: [
                                  Expanded(child: Text(review['user'])),
                                  Row(
                                    children: List.generate(5, (i) {
                                      return Icon(
                                        i < review['rating']
                                            ? Icons.star
                                            : Icons.star_border,
                                        size: 18,
                                        color: Colors.amber,
                                      );
                                    }),
                                  ),
                                ],
                              ),
                              subtitle: Text(review['comment']),
                            ))
                        .toList();

                    return Column(
                      children: [
                        ...reviewTiles,
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text('All Reviews'),
                                  content: SizedBox(
                                    height: 400,
                                    width:
                                        MediaQuery.of(context).size.width * 0.9,
                                    child: ListView.builder(
                                      itemCount: reviews.length,
                                      itemBuilder: (_, index) {
                                        final r = reviews[index];
                                        return ListTile(
                                          leading: const CircleAvatar(
                                            radius: 14,
                                            child: Icon(Icons.person, size: 14),
                                          ),
                                          title: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  r['user'],
                                                  style: const TextStyle(
                                                      fontSize: 12),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              Row(
                                                children: List.generate(5, (i) {
                                                  return Icon(
                                                    i < r['rating']
                                                        ? Icons.star
                                                        : Icons.star_border,
                                                    color: Colors.amber,
                                                    size: 14,
                                                  );
                                                }),
                                              ),
                                            ],
                                          ),
                                          subtitle: Text(
                                            r['comment'],
                                            style:
                                                const TextStyle(fontSize: 12),
                                            softWrap: true,
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text("Close"),
                                    ),
                                  ],
                                ),
                              );
                            },
                            child: const Text("View all"),
                          ),
                        ),
                        const SizedBox(height: 24),
                        AddReviewForm(productRef: productRef),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
