import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_ash_and_crown/core/persistence/full_save_backup_sheet.dart';
import 'package:sovereign_ash_and_crown/domain/engine/hybrid_world_systems.dart';
import 'package:sovereign_ash_and_crown/domain/models/game_state.dart';
import 'package:sovereign_ash_and_crown/domain/models/kingdom.dart';
import 'package:sovereign_ash_and_crown/domain/models/province.dart';
import 'package:sovereign_ash_and_crown/domain/models/ruler.dart';
import 'package:sovereign_ash_and_crown/domain/models/war.dart';
import 'package:sovereign_ash_and_crown/features/map/atlas_3d_lod_painter.dart';

GameState _worldFixture() => const GameState(
      seed: 321,
      turn: 4,
      playerKingdomId: 'p',
      provinces: [
        Province(
          id: 1,
          name: 'Capital',
          center: Offset(10, 10),
          polygon: [Offset(0, 0), Offset(20, 0), Offset(20, 20)],
          neighborIds: [2],
          biome: Biome.plains,
          ownerId: 'p',
          population: 1200,
          goldYield: 40,
          grainYield: 25,
          unrest: 10,
          fortLevel: 2,
          isCapital: true,
        ),
        Province(
          id: 2,
          name: 'Connected March',
          center: Offset(40, 10),
          polygon: [Offset(20, 0), Offset(40, 0), Offset(40, 20)],
          neighborIds: [1],
          biome: Biome.highland,
          ownerId: 'p',
          population: 800,
          goldYield: 28,
          grainYield: 18,
          unrest: 15,
          fortLevel: 1,
        ),
        Province(
          id: 3,
          name: 'Cut Off Exclave',
          center: Offset(100, 10),
          polygon: [Offset(90, 0), Offset(110, 0), Offset(110, 20)],
          neighborIds: [],
          biome: Biome.desert,
          ownerId: 'p',
          population: 500,
          goldYield: 20,
          grainYield: 10,
          unrest: 20,
          fortLevel: 1,
        ),
      ],
      kingdoms: [
        Kingdom(
          id: 'p',
          name: 'Aurelia',
          colorValue: 0xFFC59B38,
          crestSeed: 1,
          rulerId: 'rp',
          treasury: 500,
          grain: 10,
          manpower: 900,
          prestige: 120,
          dread: 10,
          personality: AiPersonality.honorable,
          relationToPlayer: 0,
          taxLevel: TaxLevel.balanced,
          isPlayer: true,
        ),
        Kingdom(
          id: 'v1',
          name: 'Vassalshire',
          colorValue: 0xFF3E6340,
          crestSeed: 2,
          rulerId: 'rv',
          treasury: 150,
          grain: 80,
          manpower: 400,
          prestige: 40,
          dread: 5,
          personality: AiPersonality.greedy,
          relationToPlayer: 20,
          taxLevel: TaxLevel.balanced,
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
        Ruler(
          id: 'rv',
          name: 'Bram',
          dynastyName: 'Shire',
          dynastyMotto: 'Quiet Hands',
          age: 39,
          economy: 11,
          war: 7,
          intrigue: 9,
          learning: 8,
          diplomacy: 9,
          traits: ['Greedy'],
        ),
      ],
      treaties: [],
      wars: [
        WarState(
          id: 'w1',
          attackerId: 'p',
          defenderId: 'v1',
          warScore: 0,
          targetProvinceId: 2,
          startedTurn: 2,
        ),
      ],
      chronicles: [],
      legacy: [],
    );

void main() {
  test('SupplyEngine detects connected vs cut-off exclaves via BFS', () {
    final state = _worldFixture();
    final connected = SupplyEngine.checkSupply(state, 2);
    final cutOff = SupplyEngine.checkSupply(state, 3);
    expect(connected.isConnectedToCapital, isTrue);
    expect(connected.hopDistance, 1);
    expect(cutOff.isConnectedToCapital, isFalse);
    expect(cutOff.attritionPerTurn, greaterThan(0));
  });

  test('MarketEngine raises grain and iron prices during famine and war', () {
    final state = _worldFixture();
    final m0 = GlobalMarketState.initial();
    final m1 = MarketEngine.advanceTurn(state, m0);
    expect(m1.priceOf(MarketGood.grain), greaterThan(m0.priceOf(MarketGood.grain)));
    expect(m1.priceOf(MarketGood.iron), greaterThan(m0.priceOf(MarketGood.iron)));
  });

  test('SiegeEngine progresses through phases faster with trebuchets', () {
    final prov = _worldFixture().provinces.first;
    final slow = SiegeEngine.advanceSiege(
      prov,
      const ActiveSiege(
        provinceId: 1,
        attackerId: 'v1',
        progress: 20,
        garrisonRemaining: 600,
        hasTrebuchets: false,
      ),
    );
    final fast = SiegeEngine.advanceSiege(
      prov,
      const ActiveSiege(
        provinceId: 1,
        attackerId: 'v1',
        progress: 20,
        garrisonRemaining: 600,
        hasTrebuchets: true,
      ),
    );
    expect(fast.progress, greaterThan(slow.progress));
  });

  test('VassalSystem, Bloodlines, Culture, Evolution, Timelapse work cleanly', () {
    final state = _worldFixture();
    final pact = VassalSystem.advanceTurn(
      state,
      const VassalPact(
        overlordId: 'p',
        vassalId: 'v1',
        tributeRate: 0.30,
        levyShare: 0.25,
        libertyDesire: 50,
      ),
    );
    expect(pact.libertyDesire, greaterThan(50));

    final inherited =
        BloodlineEngine.inheritTrait(BloodlineTrait.genius, BloodlineTrait.strategist, 42);
    expect(BloodlineTrait.values.contains(inherited), isTrue);

    final cul = CulturalEngine.advanceAssimilation(
      const ProvinceCultureState(
        provinceId: 1,
        faith: RealmFaith.solarCrown,
        assimilationPercent: 20,
      ),
      tolerantPolicy: false,
    );
    expect(cul.assimilationPercent, 27);

    expect(
      PersonalityEvolutionEngine.evolveAfterCampaign(
        current: AiPersonality.expansionist,
        warsWon: 0,
        warsLost: 2,
        treasury: 100,
      ),
      AiPersonality.paranoid,
    );

    final frame = TimelapseEngine.capture(state);
    expect(frame.ownerByProvinceId[1], 'p');
  });

  test('Zoom-LOD tier resolver and FullSaveEnvelope tamper detection', () {
    expect(resolveAtlasLod(0.5, AtlasQualityMode.high3D), AtlasLodTier.farKingdom);
    expect(resolveAtlasLod(1.0, AtlasQualityMode.high3D), AtlasLodTier.midProvince);
    expect(resolveAtlasLod(1.6, AtlasQualityMode.high3D), AtlasLodTier.closeTactical3D);
    expect(resolveAtlasLod(1.6, AtlasQualityMode.batterySaver), AtlasLodTier.midProvince);

    final state = _worldFixture();
    final exported = FullSaveEnvelope.exportFromState(state);
    final good = FullSaveEnvelope.importFromJson(exported);
    expect(good.verified, isTrue);

    final tampered = exported.replaceFirst('"digest":"', '"digest":"deadbeef');
    final bad = FullSaveEnvelope.importFromJson(tampered);
    expect(bad.verified, isFalse);
  });
}
