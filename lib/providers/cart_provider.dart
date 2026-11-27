import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/cart_item.dart';

class CartProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final List<CartItem> _items = [];
  String? _uid;

  List<CartItem> get items => List.unmodifiable(_items);

  bool get isEmpty => _items.isEmpty;

  int get totalQuantity =>
      _items.fold(0, (sum, item) => sum + item.quantity);

  int get totalPrice =>
      _items.fold(0, (sum, item) => sum + item.totalPrice);

  List<CartItem> get selectedItems =>
      _items.where((item) => item.selected).toList();

  int get selectedTotal => _items
      .where((item) => item.selected)
      .fold(0, (sum, item) => sum + item.totalPrice);

  int get selectedCount => _items.where((item) => item.selected).length;

  bool get isAllSelected =>
      _items.isNotEmpty && _items.every((item) => item.selected);

  CollectionReference<Map<String, dynamic>> get _cartRef {
    if (_uid == null) {
      throw Exception("Chưa đăng nhập, không thể truy cập giỏ hàng");
    }
    return _firestore.collection("users").doc(_uid).collection("cart");
  }

  int _indexOf(String productId, String color, String size) => _items.indexWhere(
        (item) =>
    item.productId == productId &&
        item.color == color &&
        item.size == size,
  );

  /// Gọi khi user đăng nhập, để tải giỏ hàng đã lưu từ Firestore
  Future<void> loadCart(String uid) async {
    _uid = uid;

    try {
      final snapshot = await _cartRef.get();
      _items
        ..clear()
        ..addAll(
          snapshot.docs.map((doc) => CartItem.fromFirestore(doc.data(), doc.id)),
        );
      notifyListeners();
    } catch (_) {
      // Lỗi mạng -> giữ nguyên giỏ hàng hiện tại, không xóa trắng
    }
  }

  /// Gọi khi user đăng xuất, để xóa dữ liệu giỏ hàng khỏi bộ nhớ (không xóa trên Firestore)
  void detachUser() {
    _uid = null;
    _items.clear();
    notifyListeners();
  }

  Future<void> _saveItem(CartItem item) async {
    if (_uid == null) return;
    try {
      await _cartRef.doc(item.docId).set(item.toFirestore());
    } catch (_) {
      // Lỗi mạng -> dữ liệu vẫn đúng ở local, sẽ đồng bộ lại lần sau loadCart
    }
  }

  Future<void> _deleteItem(String productId, String color, String size) async {
    if (_uid == null) return;
    final docId = CartItem(productId: productId, name: '', price: 0, color: color, size: size).docId;
    try {
      await _cartRef.doc(docId).delete();
    } catch (_) {}
  }

  /// Thêm sản phẩm vào giỏ. Phân biệt theo productId, Màu sắc VÀ Size.
  Future<void> addItem(
      String productId,
      String name,
      int price, {
        String image = '',
        int quantity = 1,
        String color = '',
        String size = '',
      }) async {
    final index = _indexOf(productId, color, size);

    CartItem updatedItem;
    if (index >= 0) {
      _items[index].quantity += quantity;
      updatedItem = _items[index];
    } else {
      updatedItem = CartItem(
        productId: productId,
        name: name,
        price: price,
        image: image,
        quantity: quantity,
        color: color,
        size: size,
      );
      _items.add(updatedItem);
    }
    notifyListeners();
    await _saveItem(updatedItem);
  }

  Future<void> removeItem(String productId, String color, String size) async {
    _items.removeWhere(
          (item) =>
      item.productId == productId &&
          item.color == color &&
          item.size == size,
    );
    notifyListeners();
    await _deleteItem(productId, color, size);
  }

  Future<void> increaseQuantity(String productId, String color, String size) async {
    final index = _indexOf(productId, color, size);
    if (index >= 0) {
      _items[index].quantity++;
      notifyListeners();
      await _saveItem(_items[index]);
    }
  }

  Future<void> decreaseQuantity(String productId, String color, String size) async {
    final index = _indexOf(productId, color, size);
    if (index >= 0) {
      if (_items[index].quantity > 1) {
        _items[index].quantity--;
        notifyListeners();
        await _saveItem(_items[index]);
      } else {
        _items.removeAt(index);
        notifyListeners();
        await _deleteItem(productId, color, size);
      }
    }
  }

  Future<void> toggleSelect(String productId, String color, String size) async {
    final index = _indexOf(productId, color, size);
    if (index >= 0) {
      _items[index].selected = !_items[index].selected;
      notifyListeners();
      await _saveItem(_items[index]);
    }
  }

  Future<void> selectAll(bool value) async {
    for (var item in _items) {
      item.selected = value;
    }
    notifyListeners();
    for (var item in _items) {
      await _saveItem(item);
    }
  }

  /// Xóa các sản phẩm đã chọn khỏi giỏ (dùng sau khi đặt hàng thành công)
  Future<void> removeSelectedItems() async {
    final toRemove = _items.where((item) => item.selected).toList();
    _items.removeWhere((item) => item.selected);
    notifyListeners();

    for (var item in toRemove) {
      await _deleteItem(item.productId, item.color, item.size);
    }
  }

  Future<void> clear() async {
    final allItems = List<CartItem>.from(_items);
    _items.clear();
    notifyListeners();

    for (var item in allItems) {
      await _deleteItem(item.productId, item.color, item.size);
    }
  }
}