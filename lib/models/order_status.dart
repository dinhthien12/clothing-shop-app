import 'package:flutter/material.dart';

enum OrderStatus {
  confirmed,   // Đã xác nhận
  shipping,    // Đang giao
  delivered,   // Đã giao
  cancelled,   // Đã hủy
}

extension OrderStatusX on OrderStatus {
  static OrderStatus fromString(String value) {
    switch (value) {
      case "Đang giao":
        return OrderStatus.shipping;
      case "Đã giao":
        return OrderStatus.delivered;
      case "Đã hủy":
        return OrderStatus.cancelled;
      case "Đã xác nhận":
      default:
        return OrderStatus.confirmed;
    }
  }

  String get label {
    switch (this) {
      case OrderStatus.confirmed:
        return "Đã xác nhận";
      case OrderStatus.shipping:
        return "Đang giao";
      case OrderStatus.delivered:
        return "Đã giao";
      case OrderStatus.cancelled:
        return "Đã hủy";
    }
  }

  Color get color {
    switch (this) {
      case OrderStatus.confirmed:
        return Colors.blue;
      case OrderStatus.shipping:
        return Colors.orange;
      case OrderStatus.delivered:
        return Colors.green;
      case OrderStatus.cancelled:
        return Colors.red;
    }
  }

  int get stepIndex {
    switch (this) {
      case OrderStatus.confirmed:
        return 0;
      case OrderStatus.shipping:
        return 1;
      case OrderStatus.delivered:
        return 2;
      case OrderStatus.cancelled:
        return -1; // không hiện stepper khi đã hủy
    }
  }
}