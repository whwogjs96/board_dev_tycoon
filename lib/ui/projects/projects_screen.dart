import 'package:flutter/material.dart';

import '../core/widgets/page_heading.dart';
import '../core/widgets/section_screen.dart';

class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SectionScreen(
      storageKey: 'projects',
      heading: PageHeading(
        title: '프로젝트',
        subtitle: '외주로 자금을 모으고 자체 서비스를 운영하세요.',
      ),
      tabs: ['외주', '개발', '운영'],
      child: EmptySection(
        icon: Icons.folder_open_rounded,
        title: '초급 외주 2개가 열려 있어요',
        message: '프로젝트 목록과 상세 선택 기능은 다음 단계에서 연결합니다.',
      ),
    );
  }
}
