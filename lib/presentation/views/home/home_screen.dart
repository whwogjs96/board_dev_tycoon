import 'package:flutter/material.dart';

import '../../../data/models/tab_ui_state.dart';
import '../company/company_screen.dart';
import '../office/office_screen.dart';
import '../project/project_screen.dart';
import '../setting/setting_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  
  // 탭 목록을 관리하는 리스트
  final List<TabUiState> _tabs = [
    const TabUiState(
      title: '프로젝트',
      icon: Icons.work,
      screen: ProjectScreen(),
    ),
    const TabUiState(
      title: '오피스',
      icon: Icons.home,
      screen: OfficeScreen(),
    ),
    const TabUiState(
      title: '회사',
      icon: Icons.business,
      screen: CompanyScreen(),
    ),
    const TabUiState(
      title: '설정',
      icon: Icons.settings,
      screen: SettingScreen(),
    ),
  ];

  // 새로운 탭을 추가하는 메서드
  void addTab(TabUiState newTab) {
    setState(() {
      _tabs.add(newTab);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: _tabs[_selectedIndex].screen,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: _tabs.map((tab) => BottomNavigationBarItem(
          icon: Icon(tab.icon),
          label: tab.title,
        )).toList(),
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
      ),
    );
  }
} 