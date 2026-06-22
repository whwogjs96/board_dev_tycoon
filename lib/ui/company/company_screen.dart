import 'package:flutter/material.dart';

import '../core/widgets/page_heading.dart';
import '../core/widgets/section_screen.dart';

class CompanyScreen extends StatelessWidget {
  const CompanyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SectionScreen(
      storageKey: 'company',
      heading: PageHeading(title: '회사', subtitle: '복지와 장비를 개선해 더 좋은 팀을 만드세요.'),
      tabs: ['복지', '장비', '인센티브'],
      child: EmptySection(
        icon: Icons.chair_alt_outlined,
        title: '아직 구매한 복지가 없어요',
        message: '자금을 모으면 커피 머신과 업무 장비를 도입할 수 있습니다.',
      ),
    );
  }
}
