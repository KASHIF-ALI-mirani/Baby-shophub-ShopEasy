import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _formKey = GlobalKey<FormState>();
  final _feedbackController = TextEditingController();

  String? selectedCategoryId;
  DocumentReference? selectedCategoryRef;

  String? selectedProductId;
  DocumentSnapshot? selectedProductDoc;

  int selectedRating = 0;
  bool _showRatingError = false;

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  Future<void> _submitFeedback() async {
    final isValid = _formKey.currentState!.validate();
    final isRatingValid = selectedRating > 0;

    setState(() {
      _showRatingError = !isRatingValid;
    });

    if (!isValid || !isRatingValid) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('You must be logged in to submit feedback.')),
      );
      return;
    }

    final feedbackData = {
      'comment': _feedbackController.text.trim(),
      'rating': selectedRating,
      'createdat': FieldValue.serverTimestamp(),
      'productid': selectedProductDoc!.reference,
      'userid': FirebaseFirestore.instance.collection('users').doc(user.uid),
    };

    await FirebaseFirestore.instance.collection('feedbacks').add(feedbackData);

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Thank You!"),
        content: const Text("Your feedback has been recorded."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );

    _feedbackController.clear();
    setState(() {
      selectedCategoryId = null;
      selectedCategoryRef = null;
      selectedProductId = null;
      selectedProductDoc = null;
      selectedRating = 0;
      _showRatingError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Feedback"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              const Text(
                'We would love to hear your thoughts!',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),

              // 1️⃣ Category Dropdown
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('categories')
                    .orderBy('name')
                    .snapshots(),
                builder: (ctx, snap) {
                  if (!snap.hasData) {
                    return const Center(
                      child: SizedBox(
                        height: 40,
                        width: 40,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      ),
                    );
                  }
                  final docs = snap.data!.docs;
                  return DropdownButtonFormField<String>(
                    initialValue: selectedCategoryId,
                    decoration: const InputDecoration(
                      labelText: 'Select Category',
                      border: OutlineInputBorder(),
                    ),
                    items: docs.map((doc) {
                      return DropdownMenuItem<String>(
                        value: doc.id,
                        child: Text(doc['name']),
                      );
                    }).toList(),
                    onChanged: (id) {
                      setState(() {
                        selectedCategoryId = id;
                        selectedCategoryRef = FirebaseFirestore.instance
                            .collection('categories')
                            .doc(id);
                        selectedProductId = null;
                        selectedProductDoc = null;
                      });
                    },
                    validator: (v) =>
                        v == null ? 'Please select a category' : null,
                  );
                },
              ),
              const SizedBox(height: 16),

              // 2️⃣ Product Dropdown
              if (selectedCategoryRef != null) ...[
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('products')
                      .where('categoryid', isEqualTo: selectedCategoryRef)
                      .snapshots(),
                  builder: (ctx, snap) {
                    if (!snap.hasData) {
                      return const Center(
                        child: SizedBox(
                          height: 40,
                          width: 40,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        ),
                      );
                    }
                    final docs = snap.data!.docs;

                    if (docs.isEmpty) {
                      return const Text('No products found for this category.');
                    }

                    return DropdownButtonFormField<String>(
                      initialValue: selectedProductId,
                      decoration: const InputDecoration(
                        labelText: 'Select Product',
                        border: OutlineInputBorder(),
                      ),
                      items: docs.map((doc) {
                        return DropdownMenuItem<String>(
                          value: doc.id,
                          child: SizedBox(
                            width: 200, // Adjust this width as needed
                            child: Text(
                              doc['name'],
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (id) {
                        setState(() {
                          selectedProductId = id;
                          selectedProductDoc =
                              docs.firstWhere((doc) => doc.id == id);
                        });
                      },
                      validator: (v) =>
                          v == null ? 'Please select a product' : null,
                    );
                  },
                ),
                const SizedBox(height: 16),
              ],

              // 3️⃣ Feedback Text
              TextFormField(
                controller: _feedbackController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Your Feedback',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.isEmpty ? 'Please enter feedback' : null,
              ),
              const SizedBox(height: 16),

              // 4️⃣ Star Rating
              Row(
                children: [
                  const Text(
                    'Your Rating:',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(width: 12),
                  ...List.generate(5, (i) {
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedRating = i + 1;
                          _showRatingError = false;
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2.0),
                        child: Icon(
                          i < selectedRating ? Icons.star : Icons.star_border,
                          color: Colors.orange,
                          size: 28,
                        ),
                      ),
                    );
                  }),
                ],
              ),
              if (_showRatingError)
                const Padding(
                  padding: EdgeInsets.only(left: 8.0),
                  child: Text(
                    'Please select a rating.',
                    style: TextStyle(color: Color.fromARGB(255, 170, 45, 45)),
                  ),
                ),
              const SizedBox(height: 24),

              // Submit Button
              ElevatedButton(
                onPressed: _submitFeedback,
                child: const Text('Submit'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
