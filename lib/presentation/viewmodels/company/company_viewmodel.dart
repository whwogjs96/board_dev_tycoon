import 'package:flutter/material.dart';

abstract class CompanyViewModel extends ChangeNotifier {
  String get companyName;
  void setCompanyName(String name);
} 