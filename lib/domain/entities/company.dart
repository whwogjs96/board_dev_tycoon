enum CompanyLevel {
  startup,      // 스타트업
  small,        // 중소기업
  medium,       // 중견기업
  large,        // 대기업
  global,       // 글로벌 기업
}

class Company {
  final String name;
  final CompanyLevel level;
  final int maxEmployees;
  final double money;
  
  const Company({
    required this.name,
    required this.level,
    required this.maxEmployees,
    required this.money,
  });
  
  Company copyWith({
    String? name,
    CompanyLevel? level,
    int? maxEmployees,
    double? money,
  }) {
    return Company(
      name: name ?? this.name,
      level: level ?? this.level,
      maxEmployees: maxEmployees ?? this.maxEmployees,
      money: money ?? this.money,
    );
  }
} 