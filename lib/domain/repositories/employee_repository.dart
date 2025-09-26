import '../entities/employee.dart';

typedef EmployeeChangeListener = void Function(int totalSalary, int totalCode);

abstract class EmployeeRepository {
  List<EmployeeInfo> getEmployeeList();
  void hire(DeveloperType type, DeveloperLevel level);
  void fire(DeveloperType type, DeveloperLevel level);
  void fireAll();
  void addChangeListener(EmployeeChangeListener listener);
  void removeChangeListener(EmployeeChangeListener listener);
}
