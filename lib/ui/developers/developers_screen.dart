import 'package:flutter/material.dart';

import '../core/widgets/page_heading.dart';
import '../core/widgets/section_screen.dart';

class DevelopersScreen extends StatelessWidget {
  const DevelopersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SectionScreen(
      storageKey: 'developers',
      heading: PageHeading(title: '개발자', subtitle: '팀의 생산량과 월급, 스트레스를 관리하세요.'),
      tabs: ['재직자 0/1', '채용 후보'],
      child: EmptySection(
        icon: Icons.person_search_outlined,
        title: '아직 혼자 일하고 있어요',
        message: '첫 외주를 완료하면 개발자를 채용할 수 있습니다.',
      ),
    );
  }
}
