import 'package:cloud_firestore/cloud_firestore.dart';

/// Model duy nhất cho 1 sản phẩm trong giỏ hàng.
/// Đây là class CartItem CHUẨN của toàn app — không được định nghĩa lại
/// ở bất kỳ file nào khác (kể cả trong CartProvider).
class CartItem {
  final String productId; // ID thật của sản phẩm, lấy từ Product.id (Firestore doc id)
  final String name;
  final int price;
  final String image;
  final String color;
  final String size;
  int quantity;
  bool selected;

  CartItem({
    required this.productId,
    required this.name,
    required this.price,
    this.image = '',
    this.color = '',
    this.size = '',
    this.quantity = 1,
    this.selected = true,
  });

  int get totalPrice => price * quantity;

  /// ID document trên Firestore: ghép productId + color + size.
  /// Dùng productId thật (không phải tên sản phẩm) để tránh trùng lặp
  /// khi 2 sản phẩm khác nhau vô tình có tên giống nhau.
  String get docId {
    final parts = [productId, if (color.isNotEmpty) color, if (size.isNotEmpty) size];
    return parts.join('_').replaceAll(RegExp(r'[^\w]'), '_');
  }

  factory CartItem.fromFirestore(Map<String, dynamic> data, String docId) {
    return CartItem(
      // Fallback về docId cũ nếu dữ liệu cũ chưa có field productId
      // (tương thích ngược với dữ liệu đã lưu trước khi sửa model này)
      productId: data['productId'] as String? ?? docId,
      name: data['name'] as String? ?? '',
      price: (data['price'] as num?)?.toInt() ?? 0,
      image: data['image'] as String? ?? '',
      color: data['color'] as String? ?? '',
      size: data['size'] as String? ?? '',
      quantity: (data['quantity'] as num?)?.toInt() ?? 1,
      selected: data['selected'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      "productId": productId,
      "name": name,
      "price": price,
      "image": image,
      "color": color,
      "size": size,
      "quantity": quantity,
      "selected": selected,
    };
  }

  CartItem copyWith({
    int? quantity,
    bool? selected,
  }) {
    return CartItem(
      productId: productId,
      name: name,
      price: price,
      image: image,
      color: color,
      size: size,
      quantity: quantity ?? this.quantity,
      selected: selected ?? this.selected,
    );
  }
}