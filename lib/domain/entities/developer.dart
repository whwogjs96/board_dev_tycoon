enum DeveloperType {
  frontend,     // 프론트엔드 개발자
  backend,      // 백엔드 개발자
  android,      // 안드로이드 개발자
  ios,          // iOS 개발자
}

class Developer {
  final String name;
  final DeveloperType type;
  final int level;
  final double salary;
  final double productivity;
  
  const Developer({
    required this.name,
    required this.type,
    required this.level,
    required this.salary,
    required this.productivity,
  });
  
  Developer copyWith({
    String? name,
    DeveloperType? type,
    int? level,
    double? salary,
    double? productivity,
  }) {
    return Developer(
      name: name ?? this.name,
      type: type ?? this.type,
      level: level ?? this.level,
      salary: salary ?? this.salary,
      productivity: productivity ?? this.productivity,
    );
  }
} 