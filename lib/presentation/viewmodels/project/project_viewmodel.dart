import 'package:flutter/material.dart';
import 'project_list_ui_state.dart';

abstract class ProjectViewModel with ChangeNotifier {
  List<ProjectListUiState> get projects;
  
  void loadProjects();
  void addProject(ProjectListUiState project);
  void removeProject(String projectName);
} 