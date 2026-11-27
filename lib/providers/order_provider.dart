import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'cart_provider.dart';
import '../models/order_status.dart';

class OrderItem {
  final String orderId;
  final double totalAmount;
  OrderStatus status;
  final DateTime date;
  final String recipientName;
  final String phone;
  final String address;
  final String paymentMethod;
  final List<Map<String, dynamic>> items;

  OrderItem({
    required this.orderId,
    required this.totalAmount,
    this.status = OrderStatus.confirmed,
    required this.date,
    this.recipientName = '',
    this.phone = '',
    this.address = '',
    this.paymentMethod = 'COD',
    this.items = const [],
  });

  factory OrderItem.fromFirestore(Map<String, dynamic> data, String docId) {
    final timestamp = data["date"] as Timestamp?;
    return OrderItem(
      orderId: data["orderId"] as String? ?? docId,
      totalAmount: (data["totalAmount"] as num?)?.toDouble() ?? 0,
      status: OrderStatusX.fromString(data["status"] as String? ?? "Đã xác nhận"),
      date: timestamp?.toDate() ?? DateTime.now(),
      recipientName: data["recipientName"] as String? ?? '',
      phone: data["phone"] as String? ?? '',
      address: data["address"] as String? ?? '',
      paymentMethod: data["paymentMethod"] as String? ?? 'COD',
      items: (data["items"] as List<dynamic>?)
          ?.map((e) => Map<String, dynamic>.from(e as Map))
          .toList() ??
          [],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      "orderId": orderId,
      "totalAmount": totalAmount,
      "status": status.label,
      "date": FieldValue.serverTimestamp(),
      "recipientName": recipientName,
      "phone": phone,
      "address": address,
      "paymentMethod": paymentMethod,
      "items": items,
    };
  }
}

class OrderProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final List<OrderItem> _orders = [];
  List<OrderItem> get orders => List.unmodifiable(_orders);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  CollectionReference<Map<String, dynamic>> _ordersRef(String uid) =>
      _firestore.collection("users").doc(uid).collection("orders");

  Future<void> addOrder(
      double total,
      String orderId, {
        required String uid,
        String recipientName = '',
        String phone = '',
        String address = '',
        String paymentMethod = 'COD',
        List<CartItem> cartItems = const [],
      }) async {
    final itemsData = cartItems
        .map((item) => {
      "name": item.name,
      "price": item.price,
      "quantity": item.quantity,
      "color": item.color,
      "image": item.image,
    })
        .toList();

    final newOrder = OrderItem(
      orderId: orderId,
      totalAmount: total,
      date: DateTime.now(),
      status: OrderStatus.confirmed,
      recipientName: recipientName,
      phone: phone,
      address: address,
      paymentMethod: paymentMethod,
      items: itemsData,
    );

    await _ordersRef(uid).doc(orderId).set(newOrder.toFirestore());

    _orders.insert(0, newOrder);
    notifyListeners();
  }

  Future<void> loadOrders(String uid) async {
    _isLoading = true;
    notifyListeners();

    try {
      final snapshot = await _ordersRef(uid)
          .orderBy("date", descending: true)
          .get();

      _orders
        ..clear()
        ..addAll(
          snapshot.docs.map((doc) => OrderItem.fromFirestore(doc.data(), doc.id)),
        );
    } catch (_) {
      // Lỗi mạng -> giữ nguyên danh sách cũ, không xóa trắng
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Hủy đơn hàng — chỉ cho phép khi đơn còn ở trạng thái "Đã xác nhận"
  Future<void> cancelOrder(String uid, String orderId) async {
    final index = _orders.indexWhere((o) => o.orderId == orderId);
    if (index == -1) return;

    final order = _orders[index];
    if (order.status != OrderStatus.confirmed) return;

    final previousStatus = order.status;
    order.status = OrderStatus.cancelled;
    notifyListeners();

    try {
      await _ordersRef(uid).doc(orderId).update({
        "status": OrderStatus.cancelled.label,
      });
    } catch (_) {
      // Lỗi mạng -> khôi phục lại trạng thái cũ, tránh hiện sai trên UI
      order.status = previousStatus;
      notifyListeners();
      rethrow;
    }
  }

  void clearLocal() {
    _orders.clear();
    notifyListeners();
  }
}