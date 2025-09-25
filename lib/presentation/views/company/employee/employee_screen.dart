import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../domain/entities/employee.dart';
import '../../../../data/repositories/employee_repository_impl.dart';
import '../../../viewmodels/employee/employee_viewmodel_impl.dart';
import '../../../viewmodels/game/game_state_viewmodel.dart';
import '../../../widgets/employee_list_item.dart';

class EmployeeScreen extends StatelessWidget {
  const EmployeeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<EmployeeViewModelImpl>(
      create: (context) {
        final gameState = Provider.of<GameStateViewModel>(
          context,
          listen: false,
        );
        final vm = EmployeeViewModelImpl(EmployeeRepositoryImpl(), gameState);
        vm.load();
        return vm;
      },
      child: Consumer<EmployeeViewModelImpl>(
        builder: (context, viewModel, _) {
          final employeeList = viewModel.employeeList;
          return Scaffold(
            body: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: employeeList.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final data = employeeList[index];
                return EmployeeListItem(
                  data: data,
                  onHire: () => viewModel.hire(data.type, data.level),
                  onFire: data.count > 0
                      ? () => viewModel.fire(data.type, data.level)
                      : null,
                );
              },
            ),
          );
        },
      ),
    );
  }
}
