import 'package:board_dev_tycoon/domain/services/welfare_shortage_penalty.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('welfareShortagePenaltyPercent', () {
    test('복지 점수가 스트레스 이상이면 감소가 없다', () {
      expect(welfareShortagePenaltyPercent(stress: 10, welfareScore: 10), 0);
      expect(welfareShortagePenaltyPercent(stress: 0, welfareScore: 0), 0);
    });

    test('부족분 1점당 5%씩 감소한다', () {
      expect(welfareShortagePenaltyPercent(stress: 11, welfareScore: 10), 5);
      expect(welfareShortagePenaltyPercent(stress: 25, welfareScore: 22), 15);
    });

    test('감소율은 최대 50%다', () {
      expect(welfareShortagePenaltyPercent(stress: 30, welfareScore: 20), 50);
      expect(welfareShortagePenaltyPercent(stress: 100, welfareScore: 0), 50);
    });
  });
}
