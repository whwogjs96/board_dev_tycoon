import 'package:flutter/material.dart';
import '../../../domain/entities/employee.dart';
import '../../../domain/repositories/employee_repository.dart';
import '../../viewmodels/game/game_state_viewmodel.dart';
import 'employee_viewmodel.dart';

class EmployeeViewModelImpl extends ChangeNotifier
    implements EmployeeViewModel {
  final EmployeeRepository repository;
  final GameStateViewModel _gameStateViewModel;
  late final EmployeeChangeListener _changeListener;
  bool _isDisposed = false;

  EmployeeViewModelImpl(this.repository, this._gameStateViewModel) {
    _changeListener = (totalSalary, totalCode) {
      Future.microtask(() {
        if (_isDisposed) {
          return;
        }
        _gameStateViewModel.updateMoneyChange(-totalSalary);
        _gameStateViewModel.updateCodeChange(totalCode);
      });
    };
    repository.addChangeListener(_changeListener);
    _gameStateViewModel.addListener(_handleGameStateChange);
  }

  List<EmployeeInfo> _employeeList = [];

  @override
  List<EmployeeInfo> get employeeList => _employeeList;

  @override
  int get totalSalaryUsage => _employeeList.fold(
        0,
        (previousValue, employee) =>
            previousValue + (employee.salary * employee.count),
      );

  @override
  int get totalCodeProduction => _employeeList.fold(
        0,
        (previousValue, employee) =>
            previousValue + (employee.codePerSec * employee.count),
      );

  void load() {
    _employeeList = repository.getEmployeeList();
    notifyListeners();
  }

  @override
  void hire(DeveloperType type, DeveloperLevel level) {
    final info = _findEmployee(type, level);
    if (info == null) {
      return;
    }
    if (_gameStateViewModel.money < info.salary) {
      return;
    }
    repository.hire(type, level);
    load();
  }

  @override
  void fire(DeveloperType type, DeveloperLevel level) {
    repository.fire(type, level);
    load();
  }

  void _handleGameStateChange() {
    if (_gameStateViewModel.money > 0) {
      return;
    }
    final hasEmployees = _employeeList.any((employee) => employee.count > 0);
    if (!hasEmployees) {
      return;
    }

    repository.fireAll();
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

  @override
  void dispose() {
    _isDisposed = true;
    repository.removeChangeListener(_changeListener);
    _gameStateViewModel.removeListener(_handleGameStateChange);
    super.dispose();
  }
}
