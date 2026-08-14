import 'package:flutter/material.dart';

import '../core/themes/app_theme.dart';
import '../core/widgets/page_heading.dart';
import '../core/widgets/pill.dart';
import '../core/widgets/section_screen.dart';
import 'projects_ui_state.dart';
import 'projects_view_model.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({
    super.key,
    required this.viewModel,
    required this.onProjectStarted,
  });

  final ProjectsViewModel viewModel;
  final VoidCallback onProjectStarted;

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.loadProjects();
  }

  @override
  void didUpdateWidget(covariant ProjectsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      widget.viewModel.loadProjects();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final state = widget.viewModel.state;
        return DefaultTabController(
          length: 3,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PageHeading(
                  title: '프로젝트',
                  subtitle: '외주로 자금을 모으고 자체 서비스를 운영하세요.',
                ),
                const SizedBox(height: 18),
                const _ProjectTabBar(),
                const SizedBox(height: 12),
                Expanded(child: _buildContent(state)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildContent(ProjectsUiState state) {
    return switch (state.status) {
      ProjectsStatus.initial || ProjectsStatus.loading => const Center(
        child: CircularProgressIndicator(),
      ),
      ProjectsStatus.error => _ProjectLoadError(
        message: state.errorMessage ?? '알 수 없는 오류가 발생했습니다.',
        onRetry: widget.viewModel.retry,
      ),
      ProjectsStatus.success => TabBarView(
        children: [
          _ProjectList(
            projects: state.outsourceProjects,
            emptyTitle: '등록된 외주 프로젝트가 없습니다.',
            emptyMessage: '새 외주 데이터가 추가되면 이곳에 표시됩니다.',
            onStartProject: _startProject,
            onTerminateOperation: _terminateOperatingProject,
          ),
          _ProjectList(
            projects: state.productProjects,
            emptyTitle: '등록된 개발 프로젝트가 없습니다.',
            emptyMessage: '새 개발 프로젝트가 추가되면 이곳에 표시됩니다.',
            onStartProject: _startProject,
            onTerminateOperation: _terminateOperatingProject,
          ),
          _ProjectList(
            projects: state.operatingProjects,
            emptyTitle: '운영 중인 프로젝트가 없습니다.',
            emptyMessage: '개발 프로젝트를 완료하면 운영 개수가 이곳에 표시됩니다.',
            onStartProject: _startProject,
            onTerminateOperation: _terminateOperatingProject,
          ),
        ],
      ),
    };
  }

  Future<void> _startProject(String projectId) async {
    final started = await widget.viewModel.startProject(projectId);
    if (started) {
      widget.onProjectStarted();
    }
  }

  Future<void> _terminateOperatingProject(
    ProjectListItemUiModel project,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('운영 종료'),
        content: Text(
          '${project.name} 운영을 종료할까요?\n\n'
          '동일 프로젝트를 여러 개 운영 중이면 1개만 종료됩니다. '
          '종료한 운영 프로젝트의 수익과 유지 코드 소모는 즉시 사라집니다.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('취소'),
          ),
          FilledButton.tonalIcon(
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.power_settings_new_rounded),
            label: const Text('운영 종료'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }

    await widget.viewModel.terminateOperatingProject(project.id);
  }
}

class _ProjectTabBar extends StatelessWidget {
  const _ProjectTabBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF0F2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: TabBar(
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        indicator: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(6),
        ),
        labelColor: AppColors.textPrimary,
        unselectedLabelColor: AppColors.textSecondary,
        labelStyle: const TextStyle(fontWeight: FontWeight.w800),
        tabs: const [
          Tab(text: '외주'),
          Tab(text: '개발'),
          Tab(text: '운영'),
        ],
      ),
    );
  }
}

class _ProjectList extends StatelessWidget {
  const _ProjectList({
    required this.projects,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.onStartProject,
    required this.onTerminateOperation,
  });

  final List<ProjectListItemUiModel> projects;
  final String emptyTitle;
  final String emptyMessage;
  final ValueChanged<String> onStartProject;
  final ValueChanged<ProjectListItemUiModel> onTerminateOperation;

  @override
  Widget build(BuildContext context) {
    if (projects.isEmpty) {
      return EmptySection(
        icon: Icons.folder_open_rounded,
        title: emptyTitle,
        message: emptyMessage,
      );
    }

    return ListView.separated(
      key: PageStorageKey(projects.first.categoryLabel),
      padding: const EdgeInsets.only(bottom: 28),
      itemCount: projects.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) => _ProjectListItem(
        project: projects[index],
        onStartProject: onStartProject,
        onTerminateOperation: onTerminateOperation,
      ),
    );
  }
}

class _ProjectListItem extends StatelessWidget {
  const _ProjectListItem({
    required this.project,
    required this.onStartProject,
    required this.onTerminateOperation,
  });

  final ProjectListItemUiModel project;
  final ValueChanged<String> onStartProject;
  final ValueChanged<ProjectListItemUiModel> onTerminateOperation;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Pill(
                        label: project.badgeLabel,
                        color: AppColors.progress,
                      ),
                      Pill(
                        label: project.categoryLabel,
                        color: AppColors.money,
                      ),
                      if (project.countLabel case final label?)
                        Pill(label: label, color: AppColors.code),
                      if (project.showTerminateOperation)
                        Pill(
                          label: project.gradeLabel,
                          color: _gradeColor(project.gradeLabel),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (project.showTerminateOperation)
                  OutlinedButton.icon(
                    key: Key('terminate-operation-${project.id}'),
                    onPressed: () => onTerminateOperation(project),
                    icon: const Icon(
                      Icons.power_settings_new_rounded,
                      size: 16,
                    ),
                    label: const Text('운영 종료'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                else
                  Text(
                    project.gradeLabel,
                    style: TextStyle(
                      color: _gradeColor(project.gradeLabel),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(project.name, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(project.description),
            const SizedBox(height: 14),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                _MetricText(
                  icon: Icons.data_object_rounded,
                  label: project.requiredCodeLabel,
                ),
                _MetricText(
                  icon: Icons.paid_outlined,
                  label: project.primaryRewardLabel,
                  color: AppColors.money,
                ),
                if (project.secondaryRewardLabel case final label?)
                  _MetricText(icon: Icons.sync_rounded, label: label),
              ],
            ),
            if (project.efficiencyLabel != null ||
                project.actualRewardLabel != null ||
                project.maintenanceInputLabel != null) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  if (project.efficiencyLabel case final label?)
                    _MetricText(
                      icon: Icons.speed_rounded,
                      label: label,
                      color: AppColors.progress,
                    ),
                  if (project.actualRewardLabel case final label?)
                    _MetricText(
                      icon: Icons.account_balance_wallet_outlined,
                      label: label,
                      color: AppColors.money,
                    ),
                  if (project.maintenanceInputLabel case final label?)
                    _MetricText(
                      icon: Icons.input_rounded,
                      label: label,
                      color: AppColors.code,
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(
                color: project.requiresTeam
                    ? const Color(0xFFFFF3E8)
                    : const Color(0xFFEAF7F3),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  Icon(
                    project.requiresTeam
                        ? Icons.groups_2_outlined
                        : Icons.person_outline_rounded,
                    size: 18,
                    color: project.requiresTeam
                        ? AppColors.warning
                        : AppColors.code,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      project.requirementsLabel,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (project.showAction) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: Key('start-project-${project.id}'),
                  onPressed: project.canStart
                      ? () => onStartProject(project.id)
                      : null,
                  icon: Icon(
                    project.isActive
                        ? Icons.play_circle_outline_rounded
                        : Icons.code_rounded,
                  ),
                  label: Text(project.actionLabel),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _gradeColor(String grade) {
    return switch (grade) {
      'C' => AppColors.code,
      'B' => AppColors.progress,
      'A' => const Color(0xFF9B72CF),
      'S' => const Color(0xFFC99B2E),
      _ => AppColors.textSecondary,
    };
  }
}

class _MetricText extends StatelessWidget {
  const _MetricText({required this.icon, required this.label, this.color});

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final foreground = color ?? AppColors.textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: foreground),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: foreground,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _ProjectLoadError extends StatelessWidget {
  const _ProjectLoadError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 42,
              color: AppColors.danger,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('다시 시도'),
            ),
          ],
        ),
      ),
    );
  }
}
