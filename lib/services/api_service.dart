
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';

class ApiService {
  static Future<List<Product>> getProducts() async {
    try {
      QuerySnapshot snapshot =
      await FirebaseFirestore.instance.collection('products').get();

      return snapshot.docs
          .map((doc) => Product.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception("Không thể tải sản phẩm: $e");
    }
  }
}