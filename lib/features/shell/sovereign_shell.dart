import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../chronicle/chronicle_screen.dart';
import '../court/court_screen.dart';
import '../diplomacy/diplomacy_screen.dart';
import '../intro/tutorial_overlay.dart';
import '../map/map_screen.dart';
import '../realm/realm_screen.dart';
import '../research/research_and_armies_screen.dart';

/// Responsive shell with persistent 1-tap Map navigation, Era/Research/Army
/// command hub, smooth fade/scale tab transitions, tactile haptics, and
/// first-time onboarding tutorial.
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

  void _selectTab(int next) {
    if (next == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = next);
  }

  static const _screens = <Widget>[
    MapScreen(),
    ResearchAndArmiesScreen(),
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
      icon: Icon(Icons.science_outlined),
      selectedIcon: Icon(Icons.science_rounded),
      label: 'Era & Tech',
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
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    final content = disableAnim
        ? IndexedStack(index: _index, children: _screens)
        : AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.985, end: 1.0).animate(animation),
                child: child,
              ),
            ),
            child: KeyedSubtree(
              key: ValueKey<int>(_index),
              child: _screens[_index],
            ),
          );

    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _index != 0) {
          _selectTab(0);
        }
      },
      child: Scaffold(
        body: wide
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: _index,
                    onDestinationSelected: _selectTab,
                    labelType: NavigationRailLabelType.all,
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.map_outlined),
                        selectedIcon: Icon(Icons.map_rounded),
                        label: Text('Map'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.science_outlined),
                        selectedIcon: Icon(Icons.science_rounded),
                        label: Text('Era & Tech'),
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
                  Expanded(child: content),
                ],
              )
            : content,
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: _selectTab,
                destinations: _destinations,
              ),
      ),
    );
  }
}
