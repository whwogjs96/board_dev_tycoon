import 'package:board_dev_tycoon/ui/core/formatters/compact_number_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatCompactNumber', () {
    test('1,000 미만은 정수로 표시한다', () {
      expect(formatCompactNumber(0), '0');
      expect(formatCompactNumber(999), '999');
      expect(formatCompactNumber(-999), '-999');
    });

    test('1,000 이상은 K 단위로 표시한다', () {
      expect(formatCompactNumber(1000), '1K');
      expect(formatCompactNumber(1200), '1.2K');
      expect(formatCompactNumber(12500), '12.5K');
      expect(formatCompactNumber(-1200), '-1.2K');
    });

    test('1,000,000 이상은 M 단위로 표시한다', () {
      expect(formatCompactNumber(1000000), '1M');
      expect(formatCompactNumber(1250000), '1.2M');
      expect(formatCompactNumber(-1250000), '-1.2M');
    });
  });
}
