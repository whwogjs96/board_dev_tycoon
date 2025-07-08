import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../widgets/resource_display_section.dart';
import '../../viewmodels/company/company_viewmodel.dart';
import '../../viewmodels/company/company_viewmodel_impl.dart';
import 'employee/employee_screen.dart';
import 'myProject/my_project_screen.dart';

class CompanyScreen extends StatelessWidget {
  const CompanyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CompanyViewModel>(
      create: (_) => CompanyViewModelImpl(),
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: Colors.white,
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(kToolbarHeight),
            child: Consumer<CompanyViewModel>(
              builder: (context, viewModel, _) {
                return AppBar(
                  title: Text(
                    viewModel.companyName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  backgroundColor: AppColors.background,
                  elevation: 0,
                  iconTheme: const IconThemeData(color: AppColors.textPrimary),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.black),
                      onPressed: () {
                        // TODO: 다이얼로그 등으로 이름 변경 기능 구현 예정
                      },
                    ),
                  ],
                );
              },
            ),
          ),
          body: Column(
            children: [
              const ResourceDisplaySection(),
              const TabBar(
                tabs: [
                  Tab(icon: Icon(Icons.people), text: '직원'),
                  Tab(icon: Icon(Icons.folder_special), text: '프로젝트'),
                ],
                labelColor: Colors.green,
                unselectedLabelColor: Colors.black54,
                indicatorColor: Colors.green,
              ),
              const Expanded(
                child: TabBarView(
                  children: [
                    EmployeeScreen(),
                    MyProjectScreen(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
} 