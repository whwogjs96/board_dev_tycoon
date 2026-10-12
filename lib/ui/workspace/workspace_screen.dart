import 'package:flutter/material.dart';

import '../core/themes/app_theme.dart';
import '../core/widgets/page_heading.dart';
import '../core/widgets/pill.dart';
import 'workspace_ui_state.dart';
import 'workspace_view_model.dart';

class WorkspaceScreen extends StatelessWidget {
  const WorkspaceScreen({
    super.key,
    required this.viewModel,
    required this.onChooseProject,
  });

  final WorkspaceViewModel viewModel;
  final VoidCallback onChooseProject;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final state = viewModel.state;
        return CustomScrollView(
          key: const PageStorageKey('workspace'),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
              sliver: SliverList.list(
                children: [
                  const PageHeading(
                    title: '오늘도 코드를 밀어 넣어볼까요?',
                    subtitle: '초급 외주는 혼자서도 바로 시작할 수 있어요.',
                  ),
                  const SizedBox(height: 18),
                  if (state.noticeMessage case final message?) ...[
                    _CompletionNotice(
                      message: message,
                      onDismiss: viewModel.dismissNotice,
                    ),
                    const SizedBox(height: 12),
                  ],
                  AnimatedSize(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    alignment: Alignment.topCenter,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: switch (state.pendingEvent) {
                        final event? => Padding(
                          key: ValueKey(event.id),
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _ActiveEventCard(
                            event: event,
                            onAccept: viewModel.acceptActiveEvent,
                            onDismiss: viewModel.dismissActiveEvent,
                          ),
                        ),
                        null => const SizedBox(
                          key: ValueKey('no-pending-event'),
                          width: double.infinity,
                        ),
                      },
                    ),
                  ),
                  if (state.activeEventLabels.isNotEmpty) ...[
                    _ActiveEventBuffRow(labels: state.activeEventLabels),
                    const SizedBox(height: 12),
                  ],
                  _CodeFlowPanel(codeFlow: state.codeFlow),
                  const SizedBox(height: 12),
                  _WorkspaceBody(
                    state: state,
                    onChooseProject: onChooseProject,
                    onWriteCode: viewModel.writeCode,
                  ),
                  const SizedBox(height: 16),
                  const _OperationSummary(),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ActiveEventCard extends StatelessWidget {
  const _ActiveEventCard({
    required this.event,
    required this.onAccept,
    required this.onDismiss,
  });

  final ActiveEventUiModel event;
  final VoidCallback onAccept;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFFFFBED),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.bolt_rounded,
                  color: AppColors.warning,
                  size: 21,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    event.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                Pill(label: event.remainingLabel, color: AppColors.warning),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              event.description,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            Text(
              event.effectLabel,
              style: const TextStyle(
                color: AppColors.code,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onDismiss,
                    icon: const Icon(Icons.close_rounded),
                    label: const Text('넘기기'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onAccept,
                    icon: const Icon(Icons.flash_on_rounded),
                    label: const Text('수락'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveEventBuffRow extends StatelessWidget {
  const _ActiveEventBuffRow({required this.labels});

  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: labels
          .map((label) => Pill(label: label, color: AppColors.code))
          .toList(growable: false),
    );
  }
}

class _WorkspaceBody extends StatelessWidget {
  const _WorkspaceBody({
    required this.state,
    required this.onChooseProject,
    required this.onWriteCode,
  });

  final WorkspaceUiState state;
  final VoidCallback onChooseProject;
  final VoidCallback onWriteCode;

  @override
  Widget build(BuildContext context) {
    return switch (state.status) {
      WorkspaceStatus.loading => const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      ),
      WorkspaceStatus.error => _WorkspaceError(
        message: state.errorMessage ?? '작업실을 불러오지 못했습니다.',
      ),
      WorkspaceStatus.success =>
        state.activeProject == null
            ? _NoActiveProject(onChooseProject: onChooseProject)
            : Column(
                children: [
                  _ProjectPanel(project: state.activeProject!),
                  const SizedBox(height: 18),
                  _CodeButton(onPressed: onWriteCode),
                ],
              ),
    };
  }
}

class _CodeFlowPanel extends StatelessWidget {
  const _CodeFlowPanel({required this.codeFlow});

  final CodeFlowUiModel codeFlow;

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
                const Icon(Icons.hub_outlined, size: 19, color: AppColors.code),
                const SizedBox(width: 8),
                const Text(
                  '코드 생산 흐름',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Pill(
                  label: codeFlow.statusLabel,
                  color: codeFlow.isStable ? AppColors.code : AppColors.danger,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _FlowMetric(
                    label: '생산',
                    value: codeFlow.productionLabel,
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.inactive,
                ),
                Expanded(
                  child: _FlowMetric(
                    label: '운영 유지',
                    value: codeFlow.maintenanceLabel,
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.inactive,
                ),
                Expanded(
                  child: _FlowMetric(
                    label: '프로젝트',
                    value: codeFlow.projectInputLabel,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _FlowMetric(
                    label: '운영 수익',
                    value: codeFlow.incomeLabel,
                    color: AppColors.money,
                  ),
                ),
                Expanded(
                  child: _FlowMetric(
                    label: '인건비',
                    value: codeFlow.payrollExpenseLabel,
                    color: AppColors.warning,
                  ),
                ),
                Expanded(
                  child: _FlowMetric(
                    label: '복지비',
                    value: codeFlow.welfareExpenseLabel,
                    color: AppColors.welfare,
                  ),
                ),
                Expanded(
                  child: _FlowMetric(
                    label: '순수익',
                    value: codeFlow.netIncomeLabel,
                    color: codeFlow.netIncomeLabel.startsWith('-')
                        ? AppColors.danger
                        : AppColors.code,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FlowMetric extends StatelessWidget {
  const _FlowMetric({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              color: color ?? AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _ProjectPanel extends StatelessWidget {
  const _ProjectPanel({required this.project});

  final ActiveProjectUiModel project;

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
                Pill(label: '진행 중', color: AppColors.progress),
                const SizedBox(width: 6),
                Pill(label: project.categoryLabel, color: AppColors.money),
                const Spacer(),
                Text(
                  project.gradeLabel,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(project.name, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                minHeight: 10,
                value: project.progressRatio,
                backgroundColor: const Color(0xFFE8EEF7),
                color: AppColors.progress,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  '${project.progress} / ${project.requiredCode} 코드',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Flexible(
                  child: Text(
                    project.rewardLabel,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      color: AppColors.money,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NoActiveProject extends StatelessWidget {
  const _NoActiveProject({required this.onChooseProject});

  final VoidCallback onChooseProject;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
        child: Column(
          children: [
            const Icon(
              Icons.assignment_outlined,
              size: 42,
              color: AppColors.progress,
            ),
            const SizedBox(height: 12),
            Text(
              '진행 중인 프로젝트가 없습니다.',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            const Text('프로젝트를 선택한 뒤 코드를 작성할 수 있습니다.'),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onChooseProject,
              icon: const Icon(Icons.folder_open_rounded),
              label: const Text('프로젝트 선택'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CodeButton extends StatelessWidget {
  const _CodeButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 112,
      child: FilledButton(
        key: const Key('write-code-button'),
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.code,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.keyboard_alt_outlined, size: 28),
            SizedBox(height: 7),
            Text(
              '코드 작성',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            Text(
              '+1 코드',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompletionNotice extends StatelessWidget {
  const _CompletionNotice({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF7F3),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFBDE5D8)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline_rounded, color: AppColors.code),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            tooltip: '알림 닫기',
            onPressed: onDismiss,
            icon: const Icon(Icons.close_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceError extends StatelessWidget {
  const _WorkspaceError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: AppColors.danger),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }
}

class _OperationSummary extends StatelessWidget {
  const _OperationSummary();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7DE),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFF4DF9D)),
      ),
      child: const Row(
        children: [
          Icon(Icons.lightbulb_outline_rounded, color: AppColors.welfare),
          SizedBox(width: 10),
          Expanded(child: Text('첫 외주를 완료하면 개발자를 고용할 자금을 마련할 수 있어요.')),
        ],
      ),
    );
  }
}
