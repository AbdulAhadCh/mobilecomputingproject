import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'dashboard_screen.dart';
import 'login_screen.dart';
import 'marketplace_screen.dart';
import 'rewards_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  String? _userRole;

  List<Widget> _screens = [];
  List<BottomNavigationBarItem> _navBarItems = [];
  List<String> _titles = [];

  @override
  void initState() {
    super.initState();
    _fetchUserRole();
  }

  Future<void> _fetchUserRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    if (mounted) {
      setState(() {
        _userRole = doc.data()?['role'];
        _setupNavBasedOnRole();
      });
    }
  }

  void _setupNavBasedOnRole() {
    final allScreens = {
      'Dashboard': const DashboardScreen(),
      'Marketplace': const MarketplaceScreen(),
      'Rewards': const RewardsScreen(),
      'Settings': const SettingsScreen(),
    };

    final allTitles = {
      'Dashboard': 'Dashboard',
      'Marketplace': 'Marketplace',
      'Rewards': 'My Rewards',
      'Settings': 'Settings',
    };

    final allNavBarItems = {
      'Dashboard': const BottomNavigationBarItem(
        icon: Icon(Icons.dashboard_outlined),
        activeIcon: Icon(Icons.dashboard),
        label: 'Dashboard',
      ),
      'Marketplace': const BottomNavigationBarItem(
        icon: Icon(Icons.store_outlined),
        activeIcon: Icon(Icons.store),
        label: 'Marketplace',
      ),
      'Rewards': const BottomNavigationBarItem(
        icon: Icon(Icons.card_giftcard_outlined),
        activeIcon: Icon(Icons.card_giftcard),
        label: 'Rewards',
      ),
      'Settings': const BottomNavigationBarItem(
        icon: Icon(Icons.settings_outlined),
        activeIcon: Icon(Icons.settings),
        label: 'Settings',
      ),
    };

    List<String> visibleTabTitles = ['Dashboard', 'Marketplace'];
    if (_userRole == 'donor') {
      visibleTabTitles.add('Rewards');
    }
    visibleTabTitles.add('Settings');

    setState(() {
      _screens = visibleTabTitles.map((title) => allScreens[title]!).toList();
      _navBarItems = visibleTabTitles
          .map((title) => allNavBarItems[title]!)
          .toList();
      _titles = visibleTabTitles.map((title) => allTitles[title]!).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles.isNotEmpty ? _titles[_selectedIndex] : ''),
      ),
      body: _screens.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(index: _selectedIndex, children: _screens),
      bottomNavigationBar: _navBarItems.isEmpty
          ? null
          : BottomNavigationBar(
              items: _navBarItems,
              currentIndex: _selectedIndex,
              onTap: (index) => setState(() => _selectedIndex = index),
            ),
    );
  }
}
