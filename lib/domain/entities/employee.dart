enum DeveloperType { android, ios, web, backend, dba }

extension DeveloperTypeExtension on DeveloperType {
  String get displayName {
    switch (this) {
      case DeveloperType.android:
        return '안드로이드';
      case DeveloperType.ios:
        return 'iOS';
      case DeveloperType.web:
        return '웹';
      case DeveloperType.backend:
        return '백엔드';
      case DeveloperType.dba:
        return 'DBA';
    }
  }
}

enum DeveloperLevel { entry, junior, senior }

extension DeveloperLevelExtension on DeveloperLevel {
  String get displayName {
    switch (this) {
      case DeveloperLevel.entry:
        return '신입';
      case DeveloperLevel.junior:
        return '주니어';
      case DeveloperLevel.senior:
        return '시니어';
    }
  }

  int get rank {
    switch (this) {
      case DeveloperLevel.entry:
        return 0;
      case DeveloperLevel.junior:
        return 1;
      case DeveloperLevel.senior:
        return 2;
    }
  }
}

class EmployeeInfo {
  final DeveloperType type;
  final DeveloperLevel level;
  final int count;
  final int salary;
  final int codePerSec;

  EmployeeInfo({
    required this.type,
    required this.level,
    required this.count,
    required this.salary,
    required this.codePerSec,
  });

  EmployeeInfo copyWith({int? count, int? salary, int? codePerSec}) {
    return EmployeeInfo(
      type: type,
      level: level,
      count: count ?? this.count,
      salary: salary ?? this.salary,
      codePerSec: codePerSec ?? this.codePerSec,
    );
  }
}
