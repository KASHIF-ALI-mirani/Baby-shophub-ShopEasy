import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CartItem {
  final String id;
  final String name;
  final double price;
  int quantity;

  CartItem({
    required this.id,
    required this.name,
    required this.price,
    this.quantity = 1,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'quantity': quantity,
      };

  static CartItem fromJson(Map<String, dynamic> json) => CartItem(
        id: json['id'],
        name: json['name'],
        price: (json['price'] as num).toDouble(),
        quantity: json['quantity'],
      );
}

class CartProvider with ChangeNotifier {
  final Map<String, CartItem> _items = {};

  Map<String, CartItem> get items => _items;

  double get totalAmount => _items.values.fold(
        0,
        (sum, item) => sum + item.price * item.quantity,
      );

  CartProvider() {
    _loadFromPrefs();
  }

  void addItem(String id, String name, double price) {
    if (_items.containsKey(id)) {
      _items[id]!.quantity += 1;
    } else {
      _items[id] = CartItem(id: id, name: name, price: price);
    }
    _saveToPrefs();
    notifyListeners();
  }

  void removeItem(String id) {
    _items.remove(id);
    _saveToPrefs();
    notifyListeners();
  }

  void clear() {
    _items.clear();
    _saveToPrefs();
    notifyListeners();
  }

  void increaseItemQuantity(String id) {
    if (_items.containsKey(id)) {
      _items[id]!.quantity += 1;
      _saveToPrefs();
      notifyListeners();
    }
  }

  void decreaseItemQuantity(String id) {
    if (_items.containsKey(id)) {
      if (_items[id]!.quantity > 1) {
        _items[id]!.quantity -= 1;
      } else {
        _items.remove(id);
      }
      _saveToPrefs();
      notifyListeners();
    }
  }

  /// 🔐 Local Storage - Save
  Future<void> _saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final cartJson = _items.values.map((e) => e.toJson()).toList();
    prefs.setString('cart_data', jsonEncode(cartJson));
  }

  /// 🔐 Local Storage - Load
  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final cartData = prefs.getString('cart_data');
    if (cartData == null) return;

    final List<dynamic> decoded = jsonDecode(cartData);
    for (var item in decoded) {
      final cartItem = CartItem.fromJson(item);
      _items[cartItem.id] = cartItem;
    }
    notifyListeners();
  }
}
