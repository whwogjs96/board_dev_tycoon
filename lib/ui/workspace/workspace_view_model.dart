import 'package:flutter/foundation.dart';

class WorkspaceViewModel extends ChangeNotifier {
  static const int projectCodeGoal = 100;

  int _projectProgress = 0;

  int get projectProgress => _projectProgress;

  void writeCode() {
    if (_projectProgress >= projectCodeGoal) {
      return;
    }

    _projectProgress += 1;
    notifyListeners();
  }
}
