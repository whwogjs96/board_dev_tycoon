import '../models/project.dart';

abstract interface class ProjectRepository {
  Future<List<Project>> getProjects({bool forceRefresh = false});

  Future<Project?> getProjectById(String id);

  Future<List<OutsourceProject>> getOutsourceProjects();

  Future<List<ProductProject>> getProductProjects();
}
