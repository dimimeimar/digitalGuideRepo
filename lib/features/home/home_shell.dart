import 'package:flutter/material.dart';

import '../map/map_screen.dart';
import '../plan/visit_plan_screen.dart';
import '../profile/profile_screen.dart';
import '../scan/scan_screen.dart';
import 'dashboard_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    const screens = [
      DashboardScreen(),
      ScanScreen(),
      MapScreen(),
      VisitPlanScreen(),
      ProfileScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Αρχική',
          ),
          NavigationDestination(
            icon: Icon(Icons.camera_alt_outlined),
            label: 'Σάρωση',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            label: 'Χάρτης',
          ),
          NavigationDestination(
            icon: Icon(Icons.route_outlined),
            label: 'Πλάνο',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Προφίλ',
          ),
        ],
      ),
    );
  }
}
