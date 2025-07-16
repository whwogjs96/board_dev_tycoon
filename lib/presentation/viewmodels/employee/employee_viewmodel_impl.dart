import 'package:flutter/material.dart';
import '../../../domain/entities/employee.dart';
import '../../../domain/repositories/employee_repository.dart';
import 'employee_viewmodel.dart';

class EmployeeViewModelImpl extends ChangeNotifier implements EmployeeViewModel {
  final EmployeeRepository repository;

  EmployeeViewModelImpl(this.repository);

  List<EmployeeInfo> _employeeList = [];

  @override
  List<EmployeeInfo> get employeeList => _employeeList;

  void load() {
    _employeeList = repository.getEmployeeList();
    notifyListeners();
  }

  @override
  void hire(DeveloperType type, DeveloperLevel level) {
    repository.hire(type, level);
    load();
  }

  @override
  void fire(DeveloperType type, DeveloperLevel level) {
    repository.fire(type, level);
    load();
  }
} 