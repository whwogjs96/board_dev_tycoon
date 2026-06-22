import 'package:board_dev_tycoon/data/models/project_dto.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/project_difficulty.dart';
import 'package:board_dev_tycoon/domain/models/project_grade.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ProjectDto', () {
    test('외주 JSON을 OutsourceProject로 변환한다', () {
      final dto = ProjectDto.fromJson({
        'id': 'shopping_mall_mvp',
        'type': 'outsource',
        'name': '쇼핑몰 MVP',
        'description': '중급 외주',
        'grade': 'c',
        'difficulty': 'normal',
        'requiredCode': 800,
        'rewardMoney': 2500,
        'requiredParts': {'web': 1, 'server': 1},
      });

      final project = dto.toDomain() as OutsourceProject;

      expect(project.grade, ProjectGrade.c);
      expect(project.difficulty, ProjectDifficulty.normal);
      expect(project.rewardMoney, 2500);
      expect(project.requiredCountFor(DeveloperPart.server), 1);
    });

    test('개발 프로젝트 JSON을 ProductProject로 변환한다', () {
      final dto = ProjectDto.fromJson({
        'id': 'todo_saas',
        'type': 'product',
        'name': '할 일 관리 SaaS',
        'description': '지속 수익 프로젝트',
        'grade': 'c',
        'requiredCode': 1500,
        'incomePerSecond': 25,
        'maintenanceCodePerSecond': 25,
        'requiredParts': {'web': 1, 'server': 1},
      });

      final project = dto.toDomain() as ProductProject;

      expect(project.incomePerSecond, 25);
      expect(project.maintenanceCodePerSecond, 25);
      expect(project.requiredCountFor(DeveloperPart.web), 1);
    });

    test('지원하지 않는 enum 값이면 FormatException을 던진다', () {
      expect(
        () => ProjectDto.fromJson({
          'id': 'invalid_grade',
          'type': 'outsource',
          'name': '잘못된 프로젝트',
          'description': '',
          'grade': 'ss',
          'difficulty': 'normal',
          'requiredCode': 100,
          'rewardMoney': 100,
          'requiredParts': <String, Object?>{},
        }),
        throwsFormatException,
      );
    });

    test('지원하지 않는 개발 파트면 FormatException을 던진다', () {
      expect(
        () => ProjectDto.fromJson({
          'id': 'invalid_part',
          'type': 'outsource',
          'name': '잘못된 프로젝트',
          'description': '',
          'grade': 'd',
          'difficulty': 'normal',
          'requiredCode': 100,
          'rewardMoney': 100,
          'requiredParts': {'desktop': 1},
        }),
        throwsFormatException,
      );
    });
  });
}
