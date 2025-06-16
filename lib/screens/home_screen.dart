import 'package:flutter/material.dart';
import '../models/tab_ui_state.dart';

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
      title: '홈',
      icon: Icons.home,
      screen: Center(child: Text('홈 화면')),
    ),
    const TabUiState(
      title: '프로젝트',
      icon: Icons.work,
      screen: Center(child: Text('프로젝트 화면')),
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