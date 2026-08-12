String formatCompactNumber(int value) {
  final sign = value < 0 ? '-' : '';
  final absoluteValue = value.abs();
  if (absoluteValue < 1000) {
    return value.toString();
  }
  if (absoluteValue >= 1000000) {
    return '$sign${_formatUnit(absoluteValue, 1000000)}M';
  }
  return '$sign${_formatUnit(absoluteValue, 1000)}K';
}

String _formatUnit(int absoluteValue, int divisor) {
  final scaled = absoluteValue * 10 ~/ divisor;
  final whole = scaled ~/ 10;
  final decimal = scaled % 10;
  if (decimal == 0) {
    return whole.toString();
  }
  return '$whole.$decimal';
}
