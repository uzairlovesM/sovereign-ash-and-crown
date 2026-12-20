import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_ash_and_crown/domain/models/game_state.dart';
import 'package:sovereign_ash_and_crown/domain/models/kingdom.dart';
import 'package:sovereign_ash_and_crown/domain/models/province.dart';
import 'package:sovereign_ash_and_crown/domain/models/ruler.dart';
import 'package:sovereign_ash_and_crown/features/hub/sovereign_command_hub.dart';

GameState _miniState() => const GameState(
      seed: 1,
      turn: 2,
      playerKingdomId: 'p',
      provinces: [
        Province(
          id: 1,
          name: 'Aurelia',
          center: Offset(100, 100),
          polygon: [Offset(0, 0), Offset(100, 0), Offset(100, 100)],
          neighborIds: [],
          biome: Biome.plains,
          ownerId: 'p',
          population: 1000,
          goldYield: 35,
          grainYield: 22,
          unrest: 10,
          fortLevel: 2,
          isCapital: true,
        ),
      ],
      kingdoms: [
        Kingdom(
          id: 'p',
          name: 'Aurelia',
          colorValue: 0xFFC59B38,
          crestSeed: 1,
          rulerId: 'rp',
          treasury: 300,
          grain: 120,
          manpower: 900,
          prestige: 100,
          dread: 10,
          personality: AiPersonality.honorable,
          relationToPlayer: 0,
          taxLevel: TaxLevel.balanced,
          isPlayer: true,
        ),
      ],
      rulers: [
        Ruler(
          id: 'rp',
          name: 'Aldric',
          dynastyName: 'Aurelia',
          dynastyMotto: 'Light Endures',
          age: 34,
          economy: 10,
          war: 10,
          intrigue: 8,
          learning: 9,
          diplomacy: 10,
          traits: ['Just'],
        ),
      ],
      treaties: [],
      wars: [],
      chronicles: [],
      legacy: [],
    );

void main() {
  testWidgets('SovereignCommandHub renders all 7 wired v17 modules', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SovereignCommandHub(
            state: _miniState(),
            onRestoreSave: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('2.5D Grand Atlas'), findsOneWidget);
    expect(find.text('Court Relations (0–100)'), findsOneWidget);
    expect(find.text('Tactical Battle Arena'), findsOneWidget);
    expect(find.text('World Market & Logistics'), findsOneWidget);
    expect(find.text('Campaign Timelapse Replay'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Check GitHub Updates'),
      120,
    );
    expect(find.text('Full Save Backup (Game + AI)'), findsOneWidget);
    expect(find.text('Check GitHub Updates'), findsOneWidget);
  });
}
