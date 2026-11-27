import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/order_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/order_status.dart';
import '../../utils/formatter.dart';

class OrderDetailScreen extends StatefulWidget {
  final OrderItem order;

  const OrderDetailScreen({super.key, required this.order});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  bool _isCancelling = false;

  Future<void> _handleCancelOrder() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Hủy đơn hàng"),
        content: const Text("Bạn có chắc muốn hủy đơn hàng này không?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Không"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Hủy đơn", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final uid = context.read<AuthProvider>().uid;
    if (uid == null) return;

    setState(() => _isCancelling = true);

    try {
      await context.read<OrderProvider>().cancelOrder(uid, widget.order.orderId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Đã hủy đơn hàng")),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Hủy đơn thất bại, vui lòng thử lại"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.grey),
        const SizedBox(width: 10),
        Expanded(child: Text(text.isEmpty ? '—' : text)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final canCancel = order.status == OrderStatus.confirmed;

    return Scaffold(
      appBar: AppBar(
        title: Text("Chi tiết đơn: ${order.orderId}"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Mã đơn: ${order.orderId}",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            Text(
              "Ngày đặt: ${order.date.toString().substring(0, 16)}",
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 10),

            Text(
              "Tổng tiền: ${formatCurrency(order.totalAmount)}",
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.redAccent,
              ),
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                const Text("Trạng thái: "),
                Chip(
                  label: Text(
                    order.status.label,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                  backgroundColor: order.status.color,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
              ],
            ),

            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 10),

            const Text(
              "Thông tin người nhận",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            _buildInfoRow(Icons.person_outline, order.recipientName),
            const SizedBox(height: 6),
            _buildInfoRow(Icons.phone_outlined, order.phone),
            const SizedBox(height: 6),
            _buildInfoRow(Icons.location_on_outlined, order.address),
            const SizedBox(height: 6),
            _buildInfoRow(
              Icons.payment_outlined,
              order.paymentMethod == 'QR'
                  ? 'Thanh toán qua mã QR'
                  : 'Thanh toán khi nhận hàng (COD)',
            ),

            if (order.items.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 10),
              const Text(
                "Sản phẩm đã đặt",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              ...order.items.map((item) {
                final name = item["name"] as String? ?? '';
                final color = item["color"] as String? ?? '';
                final quantity = item["quantity"] as int? ?? 1;
                final price = item["price"] as int? ?? 0;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFEFEF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.image, color: Colors.grey, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: const TextStyle(fontWeight: FontWeight.w500)),
                            if (color.isNotEmpty)
                              Text(
                                "Màu: $color",
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                          ],
                        ),
                      ),
                      Text("x$quantity  ${formatCurrency(price * quantity)}"),
                    ],
                  ),
                );
              }),
            ],

            const SizedBox(height: 30),
          ],
        ),
      ),
      bottomNavigationBar: canCancel
          ? SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              onPressed: _isCancelling ? null : _handleCancelOrder,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
              ),
              child: _isCancelling
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Text("Hủy đơn hàng"),
            ),
          ),
        ),
      )
          : null,
    );
  }
}