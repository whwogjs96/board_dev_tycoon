import 'dart:async';

import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/ui/developers/developers_ui_state.dart';
import 'package:board_dev_tycoon/ui/developers/developers_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DevelopersViewModel', () {
    test('개발자를 로딩하고 화면용 상태로 변환한다', () async {
      final completer = Completer<List<Developer>>();
      final repository = _FakeDeveloperRepository(
        onGetDevelopers: (_) => completer.future,
      );
      final viewModel = DevelopersViewModel(repository);

      final loading = viewModel.loadDevelopers();

      expect(viewModel.state.status, DevelopersStatus.loading);

      completer.complete(_developers);
      await loading;

      expect(viewModel.state.status, DevelopersStatus.success);
      expect(viewModel.state.candidates, hasLength(3));
      expect(viewModel.state.candidates.first.name, '김민준');
      expect(viewModel.state.candidates.first.codePerSecondLabel, '4 코드/s');
      expect(viewModel.state.candidates.last.salaryLabel, '6,800');
      expect(viewModel.state.candidates.last.parts, ['웹', '서버']);

      viewModel.dispose();
    });

    test('등급과 파트 필터를 함께 적용한다', () async {
      final viewModel = DevelopersViewModel(
        _FakeDeveloperRepository(onGetDevelopers: (_) async => _developers),
      );
      await viewModel.loadDevelopers();

      viewModel.selectGrade(DeveloperGrade.a);
      viewModel.selectPart(DeveloperPart.server);

      expect(viewModel.state.candidates, hasLength(1));
      expect(viewModel.state.candidates.single.name, '문채원');

      viewModel.selectGrade(null);

      expect(viewModel.state.candidates, hasLength(2));
      viewModel.dispose();
    });

    test('Repository 오류를 오류 상태로 변환한다', () async {
      final viewModel = DevelopersViewModel(
        _FakeDeveloperRepository(
          onGetDevelopers: (_) =>
              Future.error(const FormatException('invalid')),
        ),
      );

      await viewModel.loadDevelopers();

      expect(viewModel.state.status, DevelopersStatus.error);
      expect(viewModel.state.errorMessage, isNotEmpty);
      viewModel.dispose();
    });

    test('재시도하면 강제 새로고침을 요청한다', () async {
      bool? forceRefresh;
      final viewModel = DevelopersViewModel(
        _FakeDeveloperRepository(
          onGetDevelopers: (value) async {
            forceRefresh = value;
            return _developers;
          },
        ),
      );

      await viewModel.retry();

      expect(forceRefresh, isTrue);
      expect(viewModel.state.status, DevelopersStatus.success);
      viewModel.dispose();
    });
  });
}

final _developers = <Developer>[
  Developer(
    id: 'kim_minjun',
    name: '김민준',
    grade: DeveloperGrade.d,
    parts: const {DeveloperPart.web},
    codePerSecond: 4,
    salary: 100,
    stress: 0,
    hireCost: 300,
    traitIds: const ['low_salary'],
  ),
  Developer(
    id: 'lim_subin',
    name: '임수빈',
    grade: DeveloperGrade.c,
    parts: const {DeveloperPart.server},
    codePerSecond: 14,
    salary: 350,
    stress: 18,
    hireCost: 1450,
  ),
  Developer(
    id: 'moon_chaewon',
    name: '문채원',
    grade: DeveloperGrade.a,
    parts: const {DeveloperPart.web, DeveloperPart.server},
    codePerSecond: 140,
    salary: 6800,
    stress: 95,
    hireCost: 28000,
    traitIds: const ['all_project_progress'],
  ),
];

final class _FakeDeveloperRepository implements DeveloperRepository {
  _FakeDeveloperRepository({required this.onGetDevelopers});

  final Future<List<Developer>> Function(bool forceRefresh) onGetDevelopers;

  @override
  Future<List<Developer>> getDevelopers({bool forceRefresh = false}) {
    return onGetDevelopers(forceRefresh);
  }

  @override
  Future<Developer?> getDeveloperById(String id) => throw UnimplementedError();
}
