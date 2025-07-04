import 'company_viewmodel.dart';

class CompanyViewModelImpl extends CompanyViewModel {
  String _companyName = '나의 회사';

  @override
  String get companyName => _companyName;

  @override
  void setCompanyName(String name) {
    _companyName = name;
    notifyListeners();
  }
} 