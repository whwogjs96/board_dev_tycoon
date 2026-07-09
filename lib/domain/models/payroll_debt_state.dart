class PayrollDebtState {
  const PayrollDebtState({
    required this.unpaidAmount,
    this.resignationCountdownSeconds = 0,
  });

  final int unpaidAmount;
  final int resignationCountdownSeconds;

  PayrollDebtState copyWith({
    int? unpaidAmount,
    int? resignationCountdownSeconds,
  }) {
    return PayrollDebtState(
      unpaidAmount: unpaidAmount ?? this.unpaidAmount,
      resignationCountdownSeconds:
          resignationCountdownSeconds ?? this.resignationCountdownSeconds,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is PayrollDebtState &&
            other.unpaidAmount == unpaidAmount &&
            other.resignationCountdownSeconds == resignationCountdownSeconds;
  }

  @override
  int get hashCode => Object.hash(unpaidAmount, resignationCountdownSeconds);
}
