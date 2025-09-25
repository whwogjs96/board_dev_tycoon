import 'package:flutter/material.dart';
import '../../../domain/entities/employee.dart';
import '../../../domain/repositories/employee_repository.dart';
import '../../viewmodels/game/game_state_viewmodel.dart';
import 'employee_viewmodel.dart';

class EmployeeViewModelImpl extends ChangeNotifier
    implements EmployeeViewModel {
  final EmployeeRepository repository;
  final GameStateViewModel _gameStateViewModel;

  EmployeeViewModelImpl(this.repository, this._gameStateViewModel);

  List<EmployeeInfo> _employeeList = [];

  @override
  List<EmployeeInfo> get employeeList => _employeeList;

  void load() {
    _employeeList = repository.getEmployeeList();
    notifyListeners();
  }

  @override
  void hire(DeveloperType type, DeveloperLevel level) {
    final info = _findEmployee(type, level);
    if (info != null) {
      _gameStateViewModel.subtractMoneyChange(info.salary);
      _gameStateViewModel.addCodeChange(info.codePerSec);
    }
    repository.hire(type, level);
    load();
  }

  @override
  void fire(DeveloperType type, DeveloperLevel level) {
    final info = _findEmployee(type, level);
    if (info != null && info.count > 0) {
      _gameStateViewModel.addMoneyChange(info.salary);
      _gameStateViewModel.subtractCodeChange(info.codePerSec);
    }
    repository.fire(type, level);
    load();
  }

  EmployeeInfo? _findEmployee(DeveloperType type, DeveloperLevel level) {
    try {
      return _employeeList.firstWhere(
        (employee) => employee.type == type && employee.level == level,
      );
    } catch (_) {
      return null;
    }
  }
}
