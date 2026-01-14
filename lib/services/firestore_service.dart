import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Fetch categories
  Future<List<Map<String, dynamic>>> getCategories() async {
    final snapshot = await _db.collection('categories').orderBy('name').get();
    return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
  }

  // Fetch products for a specific categoryId
  Future<List<Map<String, dynamic>>> getProductsByCategory(String categoryId) async {
    final snapshot = await _db
        .collection('products')
        .where('categoryid', isEqualTo: _db.doc('categories/$categoryId'))
        .get();

    return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
  }
}
