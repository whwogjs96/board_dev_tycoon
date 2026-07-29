import '../../domain/models/game_log_entry.dart';

class GameLogUiModel {
  const GameLogUiModel({
    required this.id,
    required this.category,
    required this.title,
    required this.message,
    required this.timeLabel,
  });

  final String id;
  final GameLogCategory category;
  final String title;
  final String message;
  final String timeLabel;
}
