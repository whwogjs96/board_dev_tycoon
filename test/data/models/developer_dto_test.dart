import 'package:board_dev_tycoon/data/models/developer_dto.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DeveloperDto', () {
    test('개발자 JSON을 Domain 모델로 변환한다', () {
      final developer = DeveloperDto.fromJson(_developerJson()).toDomain();

      expect(developer.name, '문채원');
      expect(developer.grade, DeveloperGrade.a);
      expect(developer.parts, {DeveloperPart.web, DeveloperPart.server});
      expect(developer.traitIds, ['all_project_progress']);
    });

    test('지원하지 않는 등급과 개발 파트를 거부한다', () {
      expect(
        () => DeveloperDto.fromJson(_developerJson(grade: 'ss')),
        throwsFormatException,
      );
      expect(
        () => DeveloperDto.fromJson(_developerJson(parts: ['desktop'])),
        throwsFormatException,
      );
    });

    test('중복 개발 파트와 특성을 거부한다', () {
      expect(
        () => DeveloperDto.fromJson(_developerJson(parts: ['web', 'web'])),
        throwsFormatException,
      );
      expect(
        () => DeveloperDto.fromJson(_developerJson(traitIds: ['fast', 'fast'])),
        throwsFormatException,
      );
    });

    test('잘못된 수치를 Domain 변환 시 FormatException으로 전달한다', () {
      final dto = DeveloperDto.fromJson(_developerJson(codePerSecond: 0));

      expect(dto.toDomain, throwsFormatException);
    });
  });

  group('DeveloperCatalogDto', () {
    test('카탈로그 버전과 개발자 배열을 변환한다', () {
      final catalog = DeveloperCatalogDto.fromJson({
        'schemaVersion': 1,
        'developers': [_developerJson()],
      });

      expect(catalog.schemaVersion, 1);
      expect(catalog.developers, hasLength(1));
    });

    test('지원하지 않는 스키마 버전을 거부한다', () {
      expect(
        () => DeveloperCatalogDto.fromJson({
          'schemaVersion': 2,
          'developers': <Object?>[],
        }),
        throwsFormatException,
      );
    });
  });
}

Map<String, Object?> _developerJson({
  String grade = 'a',
  List<Object?> parts = const ['web', 'server'],
  int codePerSecond = 140,
  List<Object?> traitIds = const ['all_project_progress'],
}) {
  return {
    'id': 'moon_chaewon',
    'name': '문채원',
    'grade': grade,
    'parts': parts,
    'codePerSecond': codePerSecond,
    'salary': 6800,
    'stress': 95,
    'hireCost': 28000,
    'traitIds': traitIds,
  };
}
