import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/formatter.dart';

class ProductVariant {
  final String color;
  final String image;

  ProductVariant({
    required this.color,
    required this.image,
  });

  factory ProductVariant.fromMap(Map<String, dynamic> map) {
    return ProductVariant(
      color: map['color'] ?? '',
      image: map['image'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'color': color,
      'image': image,
    };
  }
}

class Product {
  final String id; // Firestore Document ID
  final String name;
  final double price;
  final String image;
  final String description;

  final List<ProductVariant> variants;

  final List<String> colors;
  final List<String> sizes; // <-- THÊM

  final String categoryId;
  final String gender;
  final String sport;

  final double rating;
  final int soldCount;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.image,
    required this.description,
    this.variants = const [],
    this.colors = const [],
    this.sizes = const [], // <-- THÊM
    this.categoryId = '',
    this.gender = '',
    this.sport = '',
    this.rating = 0.0,
    this.soldCount = 0,
  });

  String get formattedPrice => formatCurrency(price);

  /// Đọc dữ liệu từ Firestore
  factory Product.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Product(
      id: doc.id,
      name: data['name'] ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0,
      image: data['image'] ?? '',
      description: data['description'] ?? '',
      categoryId: data['categoryId'] ?? '',
      gender: data['gender'] ?? '',
      sport: data['sport'] ?? '',
      rating: (data['rating'] as num?)?.toDouble() ?? 0,
      soldCount: data['soldCount'] ?? 0,
      colors: List<String>.from(data['colors'] ?? []),
      sizes: List<String>.from(data['sizes'] ?? []), // <-- THÊM
      variants: (data['variants'] as List<dynamic>? ?? [])
          .map((e) => ProductVariant.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  /// Ghi dữ liệu lên Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'price': price,
      'image': image,
      'description': description,
      'categoryId': categoryId,
      'gender': gender,
      'sport': sport,
      'rating': rating,
      'soldCount': soldCount,
      'colors': colors,
      'sizes': sizes, // <-- THÊM
      'variants': variants.map((e) => e.toMap()).toList(),
    };
  }
}