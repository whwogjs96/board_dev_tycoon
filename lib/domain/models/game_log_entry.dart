enum GameLogCategory {
  project,
  developer,
  company,
  payroll,
  welfare,
  equipment,
  incentive,
  system,
}

class GameLogEntry {
  GameLogEntry({
    required this.id,
    required this.category,
    required this.title,
    required this.message,
    required this.createdAt,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', '로그 ID는 비어 있을 수 없습니다.');
    }
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', '로그 제목은 비어 있을 수 없습니다.');
    }
    if (message.trim().isEmpty) {
      throw ArgumentError.value(message, 'message', '로그 메시지는 비어 있을 수 없습니다.');
    }
  }

  final String id;
  final GameLogCategory category;
  final String title;
  final String message;
  final DateTime createdAt;
}
