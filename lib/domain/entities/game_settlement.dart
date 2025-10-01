class GameSettlement {
  final DateTime timestampUtc;
  final int moneyChange;
  final int codeChange;

  const GameSettlement({
    required this.timestampUtc,
    required this.moneyChange,
    required this.codeChange,
  });
}
