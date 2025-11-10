import '../../../domain/entities/employee.dart';

abstract class EmployeeViewModel {
  List<EmployeeInfo> get employeeList;
  int get totalSalaryUsage;
  int get totalCodeProduction;
  void hire(DeveloperType type, DeveloperLevel level);
  void fire(DeveloperType type, DeveloperLevel level);
}
