class GameSettlement {
  final DateTime timestampUtc;
  final int moneyChange;
  final int codeChange;
  final int currentMoney;
  final int currentCode;

  const GameSettlement({
    required this.timestampUtc,
    required this.moneyChange,
    required this.codeChange,
    required this.currentMoney,
    required this.currentCode,
  });
}
