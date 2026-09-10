import 'package:board_dev_tycoon/ui/core/formatters/average_rate_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('average rate formatter', () {
    test('정수로 나누어 떨어지지 않는 초당 평균을 소수 첫째 자리로 표시한다', () {
      expect(formatAveragePerSecond(100, periodSeconds: 60), '1.7/s');
      expect(formatAveragePerSecond(6800, periodSeconds: 60), '113.3/s');
    });

    test('부호와 큰 단위를 함께 표시한다', () {
      expect(formatSignedAveragePerSecond(-100, periodSeconds: 60), '-1.7/s');
      expect(formatSignedAveragePerSecond(75000, periodSeconds: 60), '+1.3K/s');
    });
  });
}
