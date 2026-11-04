import 'package:flutter/foundation.dart';
import 'products_api.dart';

class CartItem {
  final Product product;
  int qty;
  CartItem(this.product, this.qty);
}

class Cart extends ChangeNotifier {
  final Map<int, CartItem> _items = {};

  List<CartItem> get items => _items.values.toList();
  int get count => _items.values.fold(0, (s, i) => s + i.qty);
  int get total => _items.values.fold(0, (s, i) => s + i.qty * i.product.price);
  int qtyOf(int id) => _items[id]?.qty ?? 0;

  /// Adds [qty] of a product, never beyond its stock.
  /// Returns false when nothing more can be added.
  bool add(Product p, {int qty = 1}) {
    final current = qtyOf(p.id);
    if (current >= p.stock) return false;
    final next = current + qty > p.stock ? p.stock : current + qty;
    _items[p.id] = CartItem(p, next);
    notifyListeners();
    return true;
  }

  void setQty(int id, int qty) {
    final item = _items[id];
    if (item == null) return;
    if (qty <= 0) {
      _items.remove(id);
    } else {
      item.qty = qty > item.product.stock ? item.product.stock : qty;
    }
    notifyListeners();
  }

  void remove(int id) {
    _items.remove(id);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}
