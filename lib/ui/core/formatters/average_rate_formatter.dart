String formatAveragePerSecond(int amount, {required int periodSeconds}) {
  if (periodSeconds <= 0) {
    throw ArgumentError.value(
      periodSeconds,
      'periodSeconds',
      '평균 계산 시간은 0보다 커야 합니다.',
    );
  }

  final absoluteAmount = amount.abs();
  final tenths = (absoluteAmount * 10 + periodSeconds ~/ 2) ~/ periodSeconds;
  final sign = amount < 0 ? '-' : '';
  return '$sign${_formatCompactTenths(tenths)}/s';
}

String formatSignedAveragePerSecond(int amount, {required int periodSeconds}) {
  final sign = amount >= 0 ? '+' : '-';
  return '$sign${formatAveragePerSecond(amount.abs(), periodSeconds: periodSeconds)}';
}

String _formatCompactTenths(int tenths) {
  if (tenths >= 10000000) {
    return '${_formatUnitTenths(tenths, 1000000)}M';
  }
  if (tenths >= 10000) {
    return '${_formatUnitTenths(tenths, 1000)}K';
  }
  return _formatTenths(tenths);
}

String _formatUnitTenths(int tenths, int divisor) {
  final scaledTenths = (tenths + divisor ~/ 2) ~/ divisor;
  return _formatTenths(scaledTenths);
}

String _formatTenths(int tenths) {
  final whole = tenths ~/ 10;
  final decimal = tenths % 10;
  if (decimal == 0) {
    return whole.toString();
  }
  return '$whole.$decimal';
}
