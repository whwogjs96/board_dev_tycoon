import '../../../domain/entities/employee.dart';

abstract class EmployeeViewModel {
  List<EmployeeInfo> get employeeList;
  void hire(DeveloperType type, DeveloperLevel level);
  void fire(DeveloperType type, DeveloperLevel level);
} 