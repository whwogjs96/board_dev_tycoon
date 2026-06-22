import '../../domain/models/project.dart';
import '../models/project_dto.dart';
import '../services/json_asset_service.dart';

abstract interface class ProjectRepository {
  Future<List<Project>> getProjects({bool forceRefresh = false});

  Future<Project?> getProjectById(String id);

  Future<List<OutsourceProject>> getOutsourceProjects();

  Future<List<ProductProject>> getProductProjects();
}

final class AssetProjectRepository implements ProjectRepository {
  AssetProjectRepository(
    this._jsonAssetService, {
    this.assetPath = 'assets/data/projects.json',
  });

  final JsonAssetService _jsonAssetService;
  final String assetPath;

  List<Project>? _cachedProjects;

  @override
  Future<List<Project>> getProjects({bool forceRefresh = false}) async {
    final cached = _cachedProjects;
    if (!forceRefresh && cached != null) {
      return cached;
    }

    final jsonList = await _jsonAssetService.loadObjectList(assetPath);
    final projects = jsonList
        .map(ProjectDto.fromJson)
        .map((dto) => dto.toDomain())
        .toList(growable: false);

    _validateUniqueIds(projects);
    return _cachedProjects = List.unmodifiable(projects);
  }

  @override
  Future<Project?> getProjectById(String id) async {
    final projects = await getProjects();
    for (final project in projects) {
      if (project.id == id) {
        return project;
      }
    }
    return null;
  }

  @override
  Future<List<OutsourceProject>> getOutsourceProjects() async {
    final projects = await getProjects();
    return List.unmodifiable(projects.whereType<OutsourceProject>());
  }

  @override
  Future<List<ProductProject>> getProductProjects() async {
    final projects = await getProjects();
    return List.unmodifiable(projects.whereType<ProductProject>());
  }

  void _validateUniqueIds(List<Project> projects) {
    final ids = <String>{};
    for (final project in projects) {
      if (!ids.add(project.id)) {
        throw FormatException('중복된 프로젝트 ID가 있습니다: ${project.id}');
      }
    }
  }
}
