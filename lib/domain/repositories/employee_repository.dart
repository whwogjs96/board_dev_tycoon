import '../entities/employee.dart';

abstract class EmployeeRepository {
  List<EmployeeInfo> getEmployeeList();
  void hire(DeveloperType type, DeveloperLevel level);
  void fire(DeveloperType type, DeveloperLevel level);
} 