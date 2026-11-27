/// Format số tiền theo kiểu Việt Nam: 150000 -> "150.000đ"
String formatCurrency(num value) {
  final intValue = value.round();
  final isNegative = intValue < 0;
  final digits = intValue.abs().toString();

  final buffer = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    final posFromRight = digits.length - i;
    buffer.write(digits[i]);
    if (posFromRight > 1 && posFromRight % 3 == 1) {
      buffer.write('.');
    }
  }

  return '${isNegative ? '-' : ''}${buffer.toString()}đ';
}