import 'package:flutter/material.dart';

import '../chronicle/chronicle_screen.dart';
import '../court/court_screen.dart';
import '../diplomacy/diplomacy_screen.dart';
import '../intro/tutorial_overlay.dart';
import '../map/map_screen.dart';
import '../realm/realm_screen.dart';

/// Responsive shell with persistent 1-tap Map navigation and automatic
/// first-time-open luxury onboarding tutorial.
class SovereignShell extends StatefulWidget {
  const SovereignShell({super.key});

  @override
  State<SovereignShell> createState() => _SovereignShellState();
}

class _SovereignShellState extends State<SovereignShell> {
  int _index = 0;
  bool _shownTutorial = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_shownTutorial && mounted) {
        _shownTutorial = true;
        TutorialOverlay.show(context);
      }
    });
  }

  static const _screens = <Widget>[
    MapScreen(),
    RealmScreen(),
    CourtScreen(),
    DiplomacyScreen(),
    ChronicleScreen(),
  ];

  static const _destinations = <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.map_outlined),
      selectedIcon: Icon(Icons.map_rounded),
      label: 'Map',
    ),
    NavigationDestination(
      icon: Icon(Icons.account_balance_outlined),
      selectedIcon: Icon(Icons.account_balance_rounded),
      label: 'Realm',
    ),
    NavigationDestination(
      icon: Icon(Icons.workspace_premium_outlined),
      selectedIcon: Icon(Icons.workspace_premium_rounded),
      label: 'Court',
    ),
    NavigationDestination(
      icon: Icon(Icons.handshake_outlined),
      selectedIcon: Icon(Icons.handshake_rounded),
      label: 'Diplomacy',
    ),
    NavigationDestination(
      icon: Icon(Icons.menu_book_outlined),
      selectedIcon: Icon(Icons.menu_book_rounded),
      label: 'Chronicle',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 760;

    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _index != 0) {
          setState(() => _index = 0);
        }
      },
      child: Scaffold(
        body: wide
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: _index,
                    onDestinationSelected: (i) => setState(() => _index = i),
                    labelType: NavigationRailLabelType.all,
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.map_outlined),
                        selectedIcon: Icon(Icons.map_rounded),
                        label: Text('Map'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.account_balance_outlined),
                        selectedIcon: Icon(Icons.account_balance_rounded),
                        label: Text('Realm'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.workspace_premium_outlined),
                        selectedIcon: Icon(Icons.workspace_premium_rounded),
                        label: Text('Court'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.handshake_outlined),
                        selectedIcon: Icon(Icons.handshake_rounded),
                        label: Text('Diplomacy'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.menu_book_outlined),
                        selectedIcon: Icon(Icons.menu_book_rounded),
                        label: Text('Chronicle'),
                      ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: IndexedStack(index: _index, children: _screens),
                  ),
                ],
              )
            : IndexedStack(index: _index, children: _screens),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: (i) => setState(() => _index = i),
                destinations: _destinations,
              ),
      ),
    );
  }
}
