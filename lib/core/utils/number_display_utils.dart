class NumberDisplayUtils {
  // 숫자를 k, M, B 등으로 축약하는 함수
  static String formatNumber(int number) {
    if (number.abs() >= 1000000000) {
      return '${(number / 1000000000).toStringAsFixed(1)}B';
    }
    if (number.abs() >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    }
    if (number.abs() >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}k';
    }
    return number.toString();
  }

  // 변화량을 +, -와 함께 표시하는 함수
  static String formatChange(int change) {
    if (change > 0) {
      return '+${formatNumber(change)}';
    }
    return formatNumber(change);
  }
} 