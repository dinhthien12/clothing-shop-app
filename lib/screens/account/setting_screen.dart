import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../utils/validators.dart';

class SettingScreen extends StatelessWidget {
  const SettingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Cài đặt"),
        centerTitle: true,
      ),
      body: ListView(
        children: [
          const SizedBox(height: 10),

          _buildItem(
            context,
            icon: Icons.lock_outline,
            title: "Đổi mật khẩu",
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ChangePasswordScreen(),
                ),
              );
            },
          ),

          _buildItem(
            context,
            icon: Icons.description_outlined,
            title: "Điều khoản sử dụng",
            onTap: () {
              _showDialog(
                context,
                "Điều khoản sử dụng",
                "Ứng dụng KTK Shop được xây dựng phục vụ mục đích học tập. "
                    "Người dùng cần tuân thủ các quy định khi sử dụng ứng dụng.",
              );
            },
          ),

          _buildItem(
            context,
            icon: Icons.privacy_tip_outlined,
            title: "Chính sách bảo mật",
            onTap: () {
              _showDialog(
                context,
                "Chính sách bảo mật",
                "Thông tin người dùng chỉ được sử dụng cho việc đăng nhập "
                    "và quản lý tài khoản. Không chia sẻ cho bên thứ ba.",
              );
            },
          ),

          const Divider(height: 30),

          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text("Phiên bản ứng dụng"),
            trailing: Text(
              "1.0.0",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItem(
      BuildContext context, {
        required IconData icon,
        required String title,
        required VoidCallback onTap,
      }) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  void _showDialog(BuildContext context, String title, String content) {
    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: Text(title),
          content: Text(content),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Đóng"),
            ),
          ],
        );
      },
    );
  }
}

///================ ĐỔI MẬT KHẨU ===================

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  final oldController = TextEditingController();
  final newController = TextEditingController();
  final confirmController = TextEditingController();

  bool _isLoading = false;
  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    oldController.dispose();
    newController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    // Ép form validate lại toàn bộ, kể cả field chưa được người dùng chạm tới
    if (!_formKey.currentState!.validate()) return;

    final oldPassword = oldController.text.trim();
    final newPassword = newController.text.trim();

    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.email == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Không tìm thấy tài khoản đăng nhập")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: oldPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Đổi mật khẩu thành công"),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case "wrong-password":
        case "invalid-credential":
          message = "Mật khẩu cũ không đúng";
          break;
        case "weak-password":
          message = "Mật khẩu mới quá yếu, vui lòng chọn mật khẩu khác";
          break;
        case "requires-recent-login":
          message = "Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại rồi thử lại";
          break;
        case "too-many-requests":
          message = "Bạn thử quá nhiều lần, vui lòng thử lại sau";
          break;
        case "network-request-failed":
          message = "Không có kết nối Internet";
          break;
        default:
          message = "Đổi mật khẩu thất bại: ${e.message ?? 'Lỗi không xác định'}";
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Có lỗi xảy ra, vui lòng thử lại"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _buildDecoration({
    required String label,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
      errorMaxLines: 2,
      errorBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Colors.red.shade400, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Colors.red.shade700, width: 2),
      ),
      suffixIcon: IconButton(
        icon: Icon(obscure ? Icons.visibility_off : Icons.visibility),
        onPressed: onToggle,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Đổi mật khẩu"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          // Validate ngay khi người dùng gõ/chỉnh sửa, không cần đợi bấm Lưu
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            children: [
              TextFormField(
                controller: oldController,
                obscureText: _obscureOld,
                decoration: _buildDecoration(
                  label: "Mật khẩu cũ",
                  obscure: _obscureOld,
                  onToggle: () => setState(() => _obscureOld = !_obscureOld),
                ),
                // Mật khẩu cũ
                validator: (value) => Validators.requiredText(value, message: "Vui lòng nhập mật khẩu cũ"),
              ),

              const SizedBox(height: 20),

              TextFormField(
                controller: newController,
                obscureText: _obscureNew,
                decoration: _buildDecoration(
                  label: "Mật khẩu mới",
                  obscure: _obscureNew,
                  onToggle: () => setState(() => _obscureNew = !_obscureNew),
                ).copyWith(
                  helperText: "Tối thiểu 8 ký tự, gồm cả chữ và số",
                  helperMaxLines: 2,
                ),
                // Mật khẩu mới
                validator: (value) {
                  final strongCheck = Validators.passwordStrong(value);
                  if (strongCheck != null) return strongCheck;
                  if (value!.trim() == oldController.text.trim()) {
                    return "Mật khẩu mới phải khác mật khẩu cũ";
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              TextFormField(
                controller: confirmController,
                obscureText: _obscureConfirm,
                decoration: _buildDecoration(
                  label: "Xác nhận mật khẩu",
                  obscure: _obscureConfirm,
                  onToggle: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                ),
                // Xác nhận mật khẩu
                validator: (value) => Validators.confirmPassword(value, newController.text),
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _changePassword,
                  child: _isLoading
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text(
                    "Lưu thay đổi",
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}