import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../utils/formatter.dart';

import '../../models/order_status.dart';
import 'order_detail_screen.dart';
// --- Màn hình danh sách đơn hàng ---
class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadOrders());
  }

  Future<void> _loadOrders() async {
    final uid = context.read<AuthProvider>().uid;
    if (uid == null) return;
    await context.read<OrderProvider>().loadOrders(uid);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff5f5f5),
      appBar: AppBar(
        title: const Text(
          "Đơn hàng của tôi",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: RefreshIndicator(
        onRefresh: _loadOrders,
        child: Consumer<OrderProvider>(
          builder: (context, orderData, child) {
            if (orderData.isLoading && orderData.orders.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            if (orderData.orders.isEmpty) {
              return ListView(
                // Dùng ListView để RefreshIndicator vẫn kéo được khi danh sách rỗng
                children: const [
                  SizedBox(height: 200),
                  Center(
                    child: Text(
                      "Chưa có đơn hàng nào!",
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ],
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 10),
              itemCount: orderData.orders.length,
              itemBuilder: (context, index) {
                final order = orderData.orders[index];
                return Card(
                  elevation: 0.5,
                  margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => OrderDetailScreen(order: order),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Mã đơn: ${order.orderId}",
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const Icon(Icons.arrow_forward_ios, size: 14),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Ngày đặt: ${order.date.toString().substring(0, 10)}",
                            style: const TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                          const SizedBox(height: 8),
                          // Ảnh preview các sản phẩm trong đơn
                          if (order.items.isNotEmpty)
                            SizedBox(
                              height: 56,
                              child: Row(
                                children: order.items.take(4).map((item) {
                                  final image = item["image"] as String? ?? '';
                                  return Container(
                                    width: 56,
                                    height: 56,
                                    margin: const EdgeInsets.only(right: 8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEFEFEF),
                                      borderRadius: BorderRadius.circular(8),
                                      image: image.isNotEmpty
                                          ? DecorationImage(
                                        image: AssetImage(image),
                                        fit: BoxFit.cover,
                                      )
                                          : null,
                                    ),
                                    child: image.isEmpty
                                        ? const Icon(Icons.image, color: Colors.grey, size: 20)
                                        : null,
                                  );
                                }).toList(),
                              ),
                            ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Trạng thái: ${order.status.label}",
                                style: TextStyle(
                                  color: order.status.color,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                "${formatCurrency(order.totalAmount)} đ",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
