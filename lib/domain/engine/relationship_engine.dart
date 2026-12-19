import 'dart:math';

import '../models/game_state.dart';
import '../models/kingdom.dart';
import '../models/ruler.dart';
import '../models/treaty.dart';
import 'ai_supreme_brain.dart';

/// Human-readable standing bands derived from a 0..100 relationship score.
enum RelationshipTier {
  swornEnemy('Sworn Enemy', 0, 14, 0xFFB02E2E),
  hostile('Hostile', 15, 29, 0xFFC95A2E),
  cold('Cold', 30, 44, 0xFFB38B4D),
  neutral('Neutral', 45, 59, 0xFF8C8C8C),
  cordial('Cordial', 60, 74, 0xFF5D9E6E),
  friendly('Friendly', 75, 89, 0xFF3E9C82),
  bloodBound('Blood-Bound', 90, 100, 0xFFD4AF37);

  const RelationshipTier(this.label, this.minScore, this.maxScore, this.colorValue);

  final String label;
  final int minScore;
  final int maxScore;
  final int colorValue;

  static RelationshipTier fromScore(int score) {
    final s = score.clamp(0, 100);
    for (final tier in RelationshipTier.values) {
      if (s >= tier.minScore && s <= tier.maxScore) return tier;
    }
    return RelationshipTier.neutral;
  }
}

/// Concrete diplomatic and military events that move a 0..100 relationship score.
enum RelationshipEventType {
  giftGold(12, 'Sent royal gift'),
  tradeAgreement(8, 'Signed trade agreement'),
  defensivePact(10, 'Sealed defensive pact'),
  alliance(14, 'Swore full alliance'),
  joinedWarDefense(18, 'Answered defensive call to arms'),
  sharedEnemyBonus(6, 'Fought a common enemy'),
  releasedPrisoners(10, 'Released noble captives'),
  royalMarriage(16, 'Celebrated royal marriage'),
  honoredTruce(8, 'Honored expiring truce'),
  peaceTreaty(6, 'Ended hostilities in peace'),
  declaredWar(-35, 'Declared open war'),
  backstabAttack(-48, 'Opportunistic backstab attack'),
  brokeTruce(-42, 'Broke a sworn truce'),
  spyCaught(-24, 'Agent caught spying in court'),
  annexedBorderProvince(-22, 'Annexed contested borderland'),
  aggressiveExpansionShock(-10, 'Alarmed by rapid expansion'),
  refusedCallToArms(-30, 'Abandoned ally in war'),
  demandedTribute(-14, 'Demanded humiliating tribute'),
  embargoedTrade(-16, 'Halted border trade'),
  borderFriction(-4, 'Frontier tax & tariff friction');

  const RelationshipEventType(this.baseDelta, this.defaultReason);

  final int baseDelta;
  final String defaultReason;
}

/// Timestamped change entry explaining why a relationship rose or fell.
class RelationshipDeltaRecord {
  const RelationshipDeltaRecord({
    required this.turn,
    required this.delta,
    required this.resultingScore,
    required this.reason,
    required this.type,
  });

  final int turn;
  final int delta;
  final int resultingScore;
  final String reason;
  final RelationshipEventType type;

  Map<String, dynamic> toJson() => {
        'turn': turn,
        'delta': delta,
        'score': resultingScore,
        'reason': reason,
        'type': type.name,
      };

  factory RelationshipDeltaRecord.fromJson(Map<String, dynamic> json) =>
      RelationshipDeltaRecord(
        turn: json['turn'] as int,
        delta: json['delta'] as int,
        resultingScore: json['score'] as int,
        reason: json['reason'] as String,
        type: RelationshipEventType.values.byName(json['type'] as String),
      );
}

/// Directed 0..100 relationship state from [sourceId] toward [targetId].
class RelationshipEntry {
  const RelationshipEntry({
    required this.sourceId,
    required this.targetId,
    required this.score,
    required this.lastUpdatedTurn,
    this.history = const <RelationshipDeltaRecord>[],
  });

  final String sourceId;
  final String targetId;
  final int score; // Strict 0..100 scale
  final int lastUpdatedTurn;
  final List<RelationshipDeltaRecord> history;

  RelationshipTier get tier => RelationshipTier.fromScore(score);

  /// Net movement across the last 5 recorded events (positive = warming, negative = souring).
  int get recentTrend =>
      history.take(5).fold<int>(0, (sum, entry) => sum + entry.delta);

  RelationshipEntry applyDelta({
    required int delta,
    required int turn,
    required String reason,
    required RelationshipEventType type,
  }) {
    final nextScore = (score + delta).clamp(0, 100);
    final record = RelationshipDeltaRecord(
      turn: turn,
      delta: nextScore - score,
      resultingScore: nextScore,
      reason: reason,
      type: type,
    );
    return RelationshipEntry(
      sourceId: sourceId,
      targetId: targetId,
      score: nextScore,
      lastUpdatedTurn: turn,
      history: [record, ...history].take(12).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'src': sourceId,
        'dst': targetId,
        'score': score,
        'turn': lastUpdatedTurn,
        'hist': history.map((e) => e.toJson()).toList(),
      };

  factory RelationshipEntry.fromJson(Map<String, dynamic> json) =>
      RelationshipEntry(
        sourceId: json['src'] as String,
        targetId: json['dst'] as String,
        score: (json['score'] as int).clamp(0, 100),
        lastUpdatedTurn: json['turn'] as int,
        history: ((json['hist'] as List<dynamic>?) ?? const [])
            .map((e) =>
                RelationshipDeltaRecord.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// Complete bilateral 0..100 relationship matrix covering all kingdom pairs
/// (player-to-AI, AI-to-player, and AI-to-AI).
class RelationshipMatrix {
  const RelationshipMatrix({
    this.entries = const <String, RelationshipEntry>{},
  });

  final Map<String, RelationshipEntry> entries;

  static String pairKey(String sourceId, String targetId) =>
      '$sourceId->$targetId';

  /// Seeds a fresh 0..100 matrix from existing kingdom stats (mapping legacy -100..100 smoothly).
  factory RelationshipMatrix.fromGameState(GameState state) {
    final map = <String, RelationshipEntry>{};
    for (final src in state.kingdoms) {
      for (final dst in state.kingdoms) {
        if (src.id == dst.id) continue;
        final base = src.isPlayer || dst.isPlayer
            ? ((dst.isPlayer ? src.relationToPlayer : dst.relationToPlayer) + 100) ~/ 2
            : 50;
        final adjusted = switch (src.personality) {
          AiPersonality.paranoid => base - 6,
          AiPersonality.expansionist => base - 4,
          AiPersonality.honorable => base + 4,
          AiPersonality.greedy => base,
        }
            .clamp(0, 100);
        map[pairKey(src.id, dst.id)] = RelationshipEntry(
          sourceId: src.id,
          targetId: dst.id,
          score: adjusted,
          lastUpdatedTurn: state.turn,
        );
      }
    }
    return RelationshipMatrix(entries: map);
  }

  /// Current 0..100 score (defaults to neutral 50 if pair not yet recorded).
  int scoreBetween(String sourceId, String targetId) {
    return entries[pairKey(sourceId, targetId)]?.score ?? 50;
  }

  /// Full entry including tier, recent trend, and history records.
  RelationshipEntry entryBetween(String sourceId, String targetId, int turn) {
    return entries[pairKey(sourceId, targetId)] ??
        RelationshipEntry(
          sourceId: sourceId,
          targetId: targetId,
          score: 50,
          lastUpdatedTurn: turn,
        );
  }

  /// Applies a diplomatic/military event with personality & ruler diplomacy scaling.
  RelationshipMatrix recordEvent({
    required GameState state,
    required String sourceId,
    required String targetId,
    required RelationshipEventType event,
    String? customReason,
    bool bilateral = true,
  }) {
    final nextEntries = Map<String, RelationshipEntry>.from(entries);

    void applyOne(String aId, String bId) {
      if (aId == bId) return;
      final aK = _findKingdom(state, aId);
      final bRuler = _findRuler(state, _findKingdom(state, bId)?.rulerId);
      var mult = 1.0;

      if (aK != null) {
        if (aK.personality == AiPersonality.honorable &&
            (event == RelationshipEventType.brokeTruce ||
                event == RelationshipEventType.backstabAttack ||
                event == RelationshipEventType.refusedCallToArms)) {
          mult *= 1.35;
        } else if (aK.personality == AiPersonality.honorable &&
            (event == RelationshipEventType.honoredTruce ||
                event == RelationshipEventType.joinedWarDefense)) {
          mult *= 1.25;
        } else if (aK.personality == AiPersonality.greedy &&
            (event == RelationshipEventType.tradeAgreement ||
                event == RelationshipEventType.giftGold)) {
          mult *= 1.30;
        } else if (aK.personality == AiPersonality.paranoid && event.baseDelta < 0) {
          mult *= 1.20;
        } else if (aK.personality == AiPersonality.paranoid && event.baseDelta > 0) {
          mult *= 0.85;
        }
      }

      // High ruler diplomacy amplifies gains and softens losses.
      final dip = bRuler?.diplomacy ?? 8;
      if (event.baseDelta > 0) {
        mult *= 1.0 + ((dip - 8) * 0.03).clamp(-0.18, 0.30);
      } else {
        mult *= 1.0 - ((dip - 8) * 0.02).clamp(-0.12, 0.22);
      }

      final delta = (event.baseDelta * mult).round();
      final key = pairKey(aId, bId);
      final current = nextEntries[key] ??
          RelationshipEntry(
            sourceId: aId,
            targetId: bId,
            score: 50,
            lastUpdatedTurn: state.turn,
          );
      nextEntries[key] = current.applyDelta(
        delta: delta,
        turn: state.turn,
        reason: customReason ?? event.defaultReason,
        type: event,
      );
    }

    applyOne(sourceId, targetId);
    if (bilateral) {
      applyOne(targetId, sourceId);
    }

    return RelationshipMatrix(entries: nextEntries);
  }

  /// Monthly/seasonal passive drift accounting for treaties, wars, shared enemies,
  /// aggressive expansion shock, and equilibrium return toward neutral (50).
  RelationshipMatrix advanceTurnDrift(
    GameState state, {
    AiMemoryBank? aiMemory,
  }) {
    final nextEntries = Map<String, RelationshipEntry>.from(entries);

    for (final src in state.kingdoms) {
      for (final dst in state.kingdoms) {
        if (src.id == dst.id) continue;
        final key = pairKey(src.id, dst.id);
        final current = nextEntries[key] ??
            RelationshipEntry(
              sourceId: src.id,
              targetId: dst.id,
              score: 50,
              lastUpdatedTurn: state.turn,
            );

        var drift = 0;
        String? reason;
        var eventType = RelationshipEventType.honoredTruce;

        final atWar = state.wars.any((w) =>
            (w.attackerId == src.id && w.defenderId == dst.id) ||
            (w.attackerId == dst.id && w.defenderId == src.id));
        final hasTrade = state.treaties.any((t) =>
            t.involves(src.id) &&
            t.involves(dst.id) &&
            t.clauses.contains(TreatyClause.tradeAgreement));
        final hasAlliance = state.treaties.any((t) =>
            t.involves(src.id) &&
            t.involves(dst.id) &&
            (t.clauses.contains(TreatyClause.alliance) ||
                t.clauses.contains(TreatyClause.defensivePact)));

        if (atWar) {
          drift -= 2;
          reason = 'Active warfare poisons relations';
          eventType = RelationshipEventType.declaredWar;
        } else {
          if (hasAlliance) {
            drift += 2;
            reason = 'Mutual alliance builds trust';
            eventType = RelationshipEventType.alliance;
          } else if (hasTrade) {
            drift += 1;
            reason = 'Ongoing trade warms relations';
            eventType = RelationshipEventType.tradeAgreement;
          }

          // Shared enemy bonus
          final sharedEnemy = state.wars.any((w1) {
            final srcEnemy = w1.attackerId == src.id
                ? w1.defenderId
                : (w1.defenderId == src.id ? w1.attackerId : null);
            if (srcEnemy == null) return false;
            return state.wars.any((w2) =>
                (w2.attackerId == dst.id && w2.defenderId == srcEnemy) ||
                (w2.defenderId == dst.id && w2.attackerId == srcEnemy));
          });
          if (sharedEnemy) {
            drift += 2;
            reason = 'Common enemy unites courts';
            eventType = RelationshipEventType.sharedEnemyBonus;
          }

          // Aggressive expansion shock from AiMemoryBank
          final ae = aiMemory?.expansionThreatOf(dst.id) ?? 0;
          if (ae >= 40) {
            drift -= 2;
            reason = 'Alarmed by rapid expansion';
            eventType = RelationshipEventType.aggressiveExpansionShock;
          }

          // Gentle equilibrium decay toward 50 when nothing else pushes strongly
          if (drift == 0) {
            if (current.score > 52) {
              drift = -1;
            } else if (current.score < 48) {
              drift = src.personality == AiPersonality.paranoid ? 0 : 1;
            }
          }
        }

        if (drift != 0) {
          if (reason != null) {
            nextEntries[key] = current.applyDelta(
              delta: drift,
              turn: state.turn,
              reason: reason,
              type: eventType,
            );
          } else {
            nextEntries[key] = RelationshipEntry(
              sourceId: current.sourceId,
              targetId: current.targetId,
              score: (current.score + drift).clamp(0, 100),
              lastUpdatedTurn: state.turn,
              history: current.history,
            );
          }
        }
      }
    }

    return RelationshipMatrix(entries: nextEntries);
  }

  /// Syncs legacy `Kingdom.relationToPlayer` (-100..100) from the 0..100 matrix.
  List<Kingdom> syncLegacyPlayerRelations(GameState state) {
    final pId = state.playerKingdomId;
    return state.kingdoms.map((k) {
      if (k.id == pId) return k;
      final score0to100 = scoreBetween(k.id, pId);
      final legacy = ((score0to100 - 50) * 2).clamp(-100, 100);
      return k.copyWith(relationToPlayer: legacy);
    }).toList();
  }

  /// Gameplay modifiers derived directly from a 0..100 relationship score.
  static int treatyAcceptanceModifier(int score) {
    final s = score.clamp(0, 100);
    return ((s - 50) * 0.72).round(); // -36 at 0, 0 at 50, +36 at 100
  }

  static double tradeYieldMultiplier(int score) {
    final s = score.clamp(0, 100);
    if (s < 30) return 0.70;
    if (s < 50) return 0.90;
    return 1.0 + ((s - 50) / 50.0) * 0.35; // Up to 1.35x at 100
  }

  static double warAggressionMultiplier(int score) {
    final s = score.clamp(0, 100);
    if (s <= 14) return 1.65;
    if (s <= 29) return 1.35;
    if (s <= 44) return 1.12;
    if (s <= 59) return 0.95;
    if (s <= 74) return 0.65;
    if (s <= 89) return 0.35;
    return 0.12;
  }

  Map<String, dynamic> toJson() => {
        'entries': entries.map((k, v) => MapEntry(k, v.toJson())),
      };

  factory RelationshipMatrix.fromJson(Map<String, dynamic> json) {
    final raw = (json['entries'] as Map<String, dynamic>?) ?? const {};
    final map = <String, RelationshipEntry>{};
    for (final entry in raw.entries) {
      map[entry.key] =
          RelationshipEntry.fromJson(entry.value as Map<String, dynamic>);
    }
    return RelationshipMatrix(entries: map);
  }

  static Kingdom? _findKingdom(GameState state, String id) {
    for (final k in state.kingdoms) {
      if (k.id == id) return k;
    }
    return null;
  }

  static Ruler? _findRuler(GameState state, String? rulerId) {
    if (rulerId == null) return null;
    for (final r in state.rulers) {
      if (r.id == rulerId) return r;
    }
    return null;
  }

  /// Convenience helper computing strongest ally & bitterest rival for a kingdom.
  ({String? bestAllyId, String? worstRivalId}) extremesFor(String kingdomId) {
    String? ally;
    int best = -1;
    String? rival;
    int worst = 101;
    for (final e in entries.values) {
      if (e.sourceId != kingdomId) continue;
      if (e.score > best) {
        best = e.score;
        ally = e.targetId;
      }
      if (e.score < worst) {
        worst = e.score;
        rival = e.targetId;
      }
    }
    return (
      bestAllyId: best >= 60 ? ally : null,
      worstRivalId: worst <= 40 ? rival : null,
    );
  }
}

/// Guard helper ensuring 0..100 relationship display values never overflow.
int clampRelationshipScore(int raw) => max(0, min(100, raw));
