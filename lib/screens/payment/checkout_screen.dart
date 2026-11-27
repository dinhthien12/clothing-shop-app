import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/order_provider.dart';
import '../order/my_order_screen.dart';
import 'payment_screen.dart';
import '../../utils/formatter.dart';
import '../../utils/validators.dart';

class CheckoutScreen extends StatefulWidget {
  final double totalAmount;
  final String orderId;
  final List<CartItem>? directItems; // null = lấy từ giỏ hàng, khác null = "Mua ngay"

  const CheckoutScreen({
    super.key,
    required this.totalAmount,
    required this.orderId,
    this.directItems,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();

  String _selectedPaymentMethod = 'QR';
  bool _isLoading = false;
  bool _isLoadingAddress = true;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadDefaultAddress();
  }

  Future<void> _loadDefaultAddress() async {
    final auth = context.read<AuthProvider>();
    final uid = auth.uid;

    if (uid == null) {
      setState(() => _isLoadingAddress = false);
      return;
    }

    try {
      // Lấy địa chỉ được thêm gần nhất làm mặc định
      final snapshot = await FirebaseFirestore.instance
          .collection("users")
          .doc(uid)
          .collection("addresses")
          .orderBy("createdAt", descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        final data = snapshot.docs.first.data();
        _nameController.text = data["name"] ?? "";
        _phoneController.text = data["phone"] ?? "";
        _addressController.text = data["address"] ?? "";
      } else {
        _nameController.text = auth.userName ?? "";
      }
    } catch (_) {
      // Lỗi mạng khi tải địa chỉ -> để trống, không chặn checkout
    } finally {
      if (mounted) setState(() => _isLoadingAddress = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Thanh toán đơn hàng',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoadingAddress
          ? const Center(child: CircularProgressIndicator())
          : Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.location_on,
                                color: Colors.redAccent,
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Địa chỉ nhận hàng',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              labelText: 'Họ và tên',
                              isDense: true,
                            ),
                            // Họ và tên
                            validator: (value) => Validators.requiredText(value, message: "Vui lòng nhập họ tên"),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Số điện thoại',
                              isDense: true,
                            ),

                            // Số điện thoại
                            validator: Validators.phone,
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _addressController,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Địa chỉ chi tiết',
                              isDense: true,
                            ),
                            // Địa chỉ chi tiết
                            validator: (value) => Validators.requiredText(value, message: "Vui lòng nhập địa chỉ"),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.payment,
                                color: Colors.black87,
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Phương thức thanh toán',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          RadioListTile<String>(
                            title: const Text('Thanh toán qua mã QR (VietQR)'),
                            value: 'QR',
                            groupValue: _selectedPaymentMethod,
                            activeColor: Colors.black,
                            onChanged: (value) => setState(
                                    () => _selectedPaymentMethod = value!),
                          ),
                          RadioListTile<String>(
                            title: const Text('Thanh toán khi nhận hàng (COD)'),
                            value: 'COD',
                            groupValue: _selectedPaymentMethod,
                            activeColor: Colors.black,
                            onChanged: (value) => setState(
                                    () => _selectedPaymentMethod = value!),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _buildPriceRow(
                            'Tổng tiền hàng',
                            formatCurrency(widget.totalAmount),
                          ),
                          const SizedBox(height: 12),
                          _buildPriceRow('Phí vận chuyển', 'Miễn phí'),
                          const Divider(height: 24),
                          _buildPriceRow(
                            'Tổng thanh toán',
                            formatCurrency(widget.totalAmount),
                            isTotal: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: SafeArea(
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleCheckout,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                        : const Text(
                      'ĐẶT HÀNG',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  Future<void> _handleCheckout() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final uid = auth.uid;

    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng đăng nhập để đặt hàng')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final cartProvider = context.read<CartProvider>();
    // Nếu là "Mua ngay" thì dùng đúng sản phẩm được truyền vào,
    // ngược lại (đi từ giỏ hàng) mới lấy các sản phẩm đã tick chọn trong giỏ
    final orderItems = widget.directItems ?? cartProvider.selectedItems;

    try {
      await context.read<OrderProvider>().addOrder(
        widget.totalAmount,
        widget.orderId,
        uid: uid,
        recipientName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        paymentMethod: _selectedPaymentMethod,
        cartItems: orderItems,
      );

      if (!mounted) return;

      if (_selectedPaymentMethod == 'QR') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PaymentScreen(
              totalAmount: widget.totalAmount,
              orderId: widget.orderId,
              // chỉ xóa khỏi giỏ hàng nếu đơn này thực sự đến từ giỏ hàng
              clearFromCart: widget.directItems == null,
            ),
          ),
        );
      } else {
        // Chỉ xóa sản phẩm khỏi giỏ nếu đơn hàng lấy từ giỏ hàng (không phải "Mua ngay")
        if (widget.directItems == null) {
          cartProvider.removeSelectedItems();
        }

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đặt hàng thành công!')),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MyOrdersScreen()),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đặt hàng thất bại, vui lòng thử lại'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildPriceRow(String label, String value, {bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 16 : 14,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isTotal ? 18 : 14,
            fontWeight: FontWeight.bold,
            color: isTotal ? Colors.redAccent : Colors.black,
          ),
        ),
      ],
    );
  }
}