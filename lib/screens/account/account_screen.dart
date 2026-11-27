import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../login/login_screen.dart';
import 'address_screen.dart';
import '../order/my_order_screen.dart';
import 'setting_screen.dart';
import 'profile_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _handleLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Đăng xuất"),
        content: const Text("Bạn có chắc muốn đăng xuất?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Hủy"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Đăng xuất", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    // Chỉ gỡ giỏ hàng khỏi bộ nhớ cục bộ, KHÔNG xóa dữ liệu trên Firestore
    // (để lần sau đăng nhập lại, giỏ hàng vẫn còn)
    context.read<CartProvider>().detachUser();
    await context.read<AuthProvider>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    final menuItems = [
      {
        "icon": Icons.person_outline,
        "label": "Thông tin cá nhân",
        "onTap": (BuildContext ctx) {
          Navigator.push(
            ctx,
            MaterialPageRoute(builder: (_) => const ProfileScreen()),
          );
        },
      },
      {
        "icon": Icons.receipt_long_outlined,
        "label": "Đơn hàng của tôi",
        "onTap": (BuildContext ctx) {
          Navigator.push(
            ctx,
            MaterialPageRoute(builder: (_) => const MyOrdersScreen()),
          );
        },
      },
      {
        "icon": Icons.location_on_outlined,
        "label": "Địa chỉ giao hàng",
        "onTap": (BuildContext ctx) {
          Navigator.push(
            ctx,
            MaterialPageRoute(builder: (_) => const AddressScreen()),
          );
        },
      },
      {
        "icon": Icons.payment_outlined,
        "label": "Phương thức thanh toán",
        "onTap": (BuildContext ctx) {
          // TODO: chưa có màn hình quản lý phương thức thanh toán
        },
      },
      {
        "icon": Icons.notifications_outlined,
        "label": "Thông báo",
        "onTap": (BuildContext ctx) {
          // TODO: chưa có màn hình thông báo
        },
      },
      {
        "icon": Icons.settings_outlined,
        "label": "Cài đặt",
        "onTap": (BuildContext ctx) {
          Navigator.push(
            ctx,
            MaterialPageRoute(builder: (_) => const SettingScreen()),
          );
        },
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text("Tài khoản"),
        centerTitle: true,
      ),
      body: ListView(
        children: [
          InkWell(
            onTap: authProvider.isLoggedIn
                ? () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            }
                : null,
            child: Container(
              padding: const EdgeInsets.all(20),
              color: Colors.white,
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 32,
                    backgroundColor: Colors.blue,
                    child: Icon(Icons.person, color: Colors.white, size: 32),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          authProvider.isLoggedIn
                              ? (authProvider.userName ?? "Khách hàng")
                              : "Chưa đăng nhập",
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (authProvider.isLoggedIn &&
                            authProvider.userEmail != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            authProvider.userEmail!,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        if (!authProvider.isLoggedIn)
                          TextButton(
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              alignment: Alignment.centerLeft,
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const LoginScreen(),
                                ),
                              );
                            },
                            child: const Text("Đăng nhập ngay"),
                          ),
                      ],
                    ),
                  ),
                  if (authProvider.isLoggedIn)
                    const Icon(Icons.chevron_right, color: Colors.grey),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          ...menuItems.map(
                (item) => Column(
              children: [
                ListTile(
                  leading: Icon(item["icon"] as IconData),
                  title: Text(item["label"] as String),
                  trailing: const Icon(Icons.chevron_right),
                  tileColor: Colors.white,
                  onTap: () {
                    if (!authProvider.isLoggedIn) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      );
                      return;
                    }
                    final onTap = item["onTap"] as void Function(BuildContext);
                    onTap(context);
                  },
                ),
                const Divider(height: 1),
              ],
            ),
          ),
          if (authProvider.isLoggedIn)
            Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: const Text(
                    "Đăng xuất",
                    style: TextStyle(color: Colors.red),
                  ),
                  tileColor: Colors.white,
                  onTap: () => _handleLogout(context),
                ),
                const Divider(height: 1),
              ],
            ),
        ],
      ),
    );
  }
}