import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/project_difficulty.dart';
import 'package:board_dev_tycoon/domain/models/project_grade.dart';
import 'package:board_dev_tycoon/domain/models/project_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OutsourceProject', () {
    test('초급 외주는 직원 없이 시작할 수 있다', () {
      final project = OutsourceProject(
        id: 'landing_page',
        name: '랜딩 페이지 제작',
        description: '첫 외주 프로젝트',
        grade: ProjectGrade.d,
        requiredCode: 100,
        difficulty: ProjectDifficulty.beginner,
        rewardMoney: 300,
      );

      expect(project.type, ProjectType.outsource);
      expect(project.canStartWithoutDevelopers, isTrue);
      expect(project.requiredParts, isEmpty);
    });

    test('초급 외주에는 개발 파트 조건을 설정할 수 없다', () {
      expect(
        () => OutsourceProject(
          id: 'invalid_beginner',
          name: '잘못된 초급 외주',
          description: '',
          grade: ProjectGrade.d,
          requiredCode: 100,
          difficulty: ProjectDifficulty.beginner,
          rewardMoney: 300,
          requiredParts: const {DeveloperPart.web: 1},
        ),
        throwsArgumentError,
      );
    });

    test('완료 보상은 0보다 커야 한다', () {
      expect(
        () => OutsourceProject(
          id: 'invalid_reward',
          name: '잘못된 보상',
          description: '',
          grade: ProjectGrade.d,
          requiredCode: 100,
          difficulty: ProjectDifficulty.normal,
          rewardMoney: 0,
        ),
        throwsArgumentError,
      );
    });
  });

  group('ProductProject', () {
    test('수익과 유지 코드, 필요 파트를 표현한다', () {
      final project = ProductProject(
        id: 'todo_saas',
        name: '할 일 관리 SaaS',
        description: '초반 핵심 수익원',
        grade: ProjectGrade.c,
        requiredCode: 1500,
        incomePerSecond: 25,
        maintenanceCodePerSecond: 25,
        requiredParts: const {DeveloperPart.web: 1, DeveloperPart.server: 1},
      );

      expect(project.type, ProjectType.product);
      expect(project.incomePerSecond, 25);
      expect(project.maintenanceCodePerSecond, 25);
      expect(project.requiredCountFor(DeveloperPart.web), 1);
      expect(project.requiredCountFor(DeveloperPart.android), 0);
    });

    test('개발 프로젝트에는 최소 하나의 개발 파트가 필요하다', () {
      expect(
        () => ProductProject(
          id: 'invalid_product',
          name: '잘못된 개발 프로젝트',
          description: '',
          grade: ProjectGrade.d,
          requiredCode: 100,
          incomePerSecond: 1,
          maintenanceCodePerSecond: 1,
          requiredParts: const {},
        ),
        throwsArgumentError,
      );
    });
  });

  group('Project validation', () {
    test('필요 코드는 0보다 커야 한다', () {
      expect(
        () => OutsourceProject(
          id: 'invalid_code',
          name: '잘못된 필요 코드',
          description: '',
          grade: ProjectGrade.d,
          requiredCode: 0,
          difficulty: ProjectDifficulty.normal,
          rewardMoney: 100,
        ),
        throwsArgumentError,
      );
    });

    test('필요 파트 맵은 생성 후 변경할 수 없다', () {
      final requiredParts = <DeveloperPart, int>{DeveloperPart.web: 1};
      final project = OutsourceProject(
        id: 'admin_page',
        name: '관리자 페이지',
        description: '',
        grade: ProjectGrade.c,
        requiredCode: 250,
        difficulty: ProjectDifficulty.normal,
        rewardMoney: 750,
        requiredParts: requiredParts,
      );

      requiredParts[DeveloperPart.web] = 2;

      expect(project.requiredCountFor(DeveloperPart.web), 1);
      expect(
        () => project.requiredParts[DeveloperPart.server] = 1,
        throwsUnsupportedError,
      );
    });
  });
}
