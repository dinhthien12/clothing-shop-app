class Validators {
  static final _emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
  static final _phoneRegex = RegExp(r'^[0-9]{9,11}$');
  static final _hasLetter = RegExp(r'[a-zA-Z]');
  static final _hasNumber = RegExp(r'[0-9]');

  /// Dùng cho ô Email ở mọi màn hình (Đăng nhập, Đăng ký, Quên mật khẩu)
  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return "Vui lòng nhập email";
    if (!_emailRegex.hasMatch(v)) return "Email không hợp lệ";
    return null;
  }

  /// Dùng khi ĐĂNG NHẬP: chỉ kiểm tra không rỗng, không lộ rule mật khẩu
  static String? passwordRequired(String? value) {
    if (value == null || value.isEmpty) return "Vui lòng nhập mật khẩu";
    return null;
  }

  /// Dùng khi TẠO/ĐỔI mật khẩu: bắt buộc mạnh, đồng bộ toàn app
  static String? passwordStrong(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return "Vui lòng nhập mật khẩu";
    if (v.length < 8) return "Mật khẩu phải có ít nhất 8 ký tự";
    if (!_hasLetter.hasMatch(v) || !_hasNumber.hasMatch(v)) {
      return "Mật khẩu cần có cả chữ và số";
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return "Vui lòng xác nhận mật khẩu";
    if (v != original.trim()) return "Mật khẩu không khớp";
    return null;
  }

  static String? requiredText(String? value, {String message = "Không được để trống"}) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  static String? phone(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return "Vui lòng nhập số điện thoại";
    if (!_phoneRegex.hasMatch(v)) return "Số điện thoại không hợp lệ";
    return null;
  }
}