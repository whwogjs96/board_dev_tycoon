import 'package:flutter/material.dart';

import '../core/themes/app_theme.dart';
import '../core/widgets/page_heading.dart';
import '../core/widgets/pill.dart';
import 'workspace_view_model.dart';

class WorkspaceScreen extends StatelessWidget {
  const WorkspaceScreen({super.key, required this.viewModel});

  final WorkspaceViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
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
                  const _CodeFlowPanel(),
                  const SizedBox(height: 12),
                  _ProjectPanel(progress: viewModel.projectProgress),
                  const SizedBox(height: 18),
                  _CodeButton(onPressed: viewModel.writeCode),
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

class _CodeFlowPanel extends StatelessWidget {
  const _CodeFlowPanel();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.hub_outlined, size: 19, color: AppColors.code),
                SizedBox(width: 8),
                Text('코드 생산 흐름', style: TextStyle(fontWeight: FontWeight.w800)),
                Spacer(),
                Pill(label: '안정', color: AppColors.code),
              ],
            ),
            const SizedBox(height: 14),
            const Row(
              children: [
                Expanded(
                  child: _FlowMetric(label: '생산', value: '0/s'),
                ),
                Icon(Icons.arrow_forward_rounded, color: AppColors.inactive),
                Expanded(
                  child: _FlowMetric(label: '유지', value: '0/s'),
                ),
                Icon(Icons.arrow_forward_rounded, color: AppColors.inactive),
                Expanded(
                  child: _FlowMetric(label: '프로젝트', value: '0/s'),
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
  const _FlowMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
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
  const _ProjectPanel({required this.progress});

  final int progress;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Pill(label: '초급', color: AppColors.progress),
                SizedBox(width: 6),
                Pill(label: '외주', color: AppColors.money),
                Spacer(),
                Text(
                  'D',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('랜딩 페이지 제작', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 5),
            const Text('직원 없이 가능 · 플레이어 직접 작업'),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                minHeight: 10,
                value: progress / WorkspaceViewModel.projectCodeGoal,
                backgroundColor: const Color(0xFFE8EEF7),
                color: AppColors.progress,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  '$progress / ${WorkspaceViewModel.projectCodeGoal} 코드',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                const Text(
                  '완료 보상 300',
                  style: TextStyle(
                    color: AppColors.money,
                    fontWeight: FontWeight.w800,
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

class _CodeButton extends StatelessWidget {
  const _CodeButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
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
