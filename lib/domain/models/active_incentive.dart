class ActiveIncentive {
  ActiveIncentive({required this.id, required this.remainingSeconds}) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', '인센티브 ID는 비어 있을 수 없습니다.');
    }
    if (remainingSeconds <= 0) {
      throw ArgumentError.value(
        remainingSeconds,
        'remainingSeconds',
        '남은 시간은 0보다 커야 합니다.',
      );
    }
  }

  final String id;
  final int remainingSeconds;

  ActiveIncentive copyWith({int? remainingSeconds}) {
    return ActiveIncentive(
      id: id,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
    );
  }
}
