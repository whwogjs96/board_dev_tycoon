import '../../domain/entities/employee.dart';
import '../../domain/repositories/employee_repository.dart';

class EmployeeRepositoryImpl implements EmployeeRepository {
  final List<EmployeeInfo> _employeeList = [
    for (final type in DeveloperType.values)
      for (final level in DeveloperLevel.values)
        EmployeeInfo(
          type: type,
          level: level,
          count: _getSavedCount(type, level),
          salary: _getSalary(type, level),
          codePerSec: _getCodePerSec(type, level),
        ),
  ];

  // TODO: 직원 수를 로컬(SharedPreferences 등)에서 불러오도록 구현 예정
  static int _getSavedCount(DeveloperType type, DeveloperLevel level) {
    // 예시: return SharedPreferences.getInt('employee_  type_  level') ?? 0;
    return 0;
  }

  static int _getSalary(DeveloperType type, DeveloperLevel level) {
    // 타입별, 레벨별 기본 월급 (예시)
    int base;
    switch (type) {
      case DeveloperType.android:
        base = 4;
        break;
      case DeveloperType.ios:
        base = 4;
        break;
      case DeveloperType.web:
        base = 3;
        break;
      case DeveloperType.backend:
        base = 4;
        break;
      case DeveloperType.dba:
        base = 6;
        break;
    }
    switch (level) {
      case DeveloperLevel.entry:
        return base;
      case DeveloperLevel.junior:
        return (base * 1.5).toInt();
      case DeveloperLevel.senior:
        return base * 3;
    }
  }

  static int _getCodePerSec(DeveloperType type, DeveloperLevel level) {
    // 타입별, 레벨별 기본 코드 생산량 (예시)
    int base;
    switch (type) {
      case DeveloperType.android:
        base = 4;
        break;
      case DeveloperType.ios:
        base = 4;
        break;
      case DeveloperType.web:
        base = 3;
        break;
      case DeveloperType.backend:
        base = 4;
        break;
      case DeveloperType.dba:
        base = 6;
        break;
    }
    switch (level) {
      case DeveloperLevel.entry:
        return base;
      case DeveloperLevel.junior:
        return base * 2;
      case DeveloperLevel.senior:
        return base * 4;
    }
  }

  @override
  List<EmployeeInfo> getEmployeeList() {
    return List.unmodifiable(_employeeList);
  }

  @override
  void hire(DeveloperType type, DeveloperLevel level) {
    final idx = _employeeList.indexWhere(
      (e) => e.type == type && e.level == level,
    );
    if (idx != -1) {
      final e = _employeeList[idx];
      _employeeList[idx] = e.copyWith(count: e.count + 1);
    }
  }

  @override
  void fire(DeveloperType type, DeveloperLevel level) {
    final idx = _employeeList.indexWhere(
      (e) => e.type == type && e.level == level,
    );
    if (idx != -1) {
      final e = _employeeList[idx];
      if (e.count > 0) {
        _employeeList[idx] = e.copyWith(count: e.count - 1);
      }
    }
  }
}
