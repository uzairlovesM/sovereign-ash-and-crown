import '../models/kingdom.dart';
import '../models/ruler.dart';
import '../models/treaty.dart';

class TreatyFactor {
  const TreatyFactor(this.label, this.delta);
  final String label;
  final int delta;
}

class TreatyScoreResult {
  const TreatyScoreResult({
    required this.total,
    required this.factors,
  });

  final int total;
  final List<TreatyFactor> factors;

  bool get willAccept => total > 0;
}

/// Real-time transparent Treaty Score calculator (inspired by Clovis).
/// Every clause and personality modifier is visible to the player before signing.
class TreatyScorer {
  const TreatyScorer._();

  static TreatyScoreResult evaluate({
    required Kingdom player,
    required Ruler playerRuler,
    required Kingdom target,
    required List<TreatyClause> clauses,
    required bool alreadyAtWar,
  }) {
    final factors = <TreatyFactor>[
      const TreatyFactor('Base Reluctance', -18),
      TreatyFactor(
        'Relations (${target.relationToPlayer})',
        (target.relationToPlayer * 0.55).round(),
      ),
      TreatyFactor(
        'Diplomacy Skill (${playerRuler.diplomacy})',
        (playerRuler.diplomacy - 5) * 3,
      ),
    ];

    if (alreadyAtWar) {
      factors.add(const TreatyFactor('Currently at War', -40));
    }

    if (player.prestige > target.prestige) {
      factors.add(const TreatyFactor('Higher Prestige', 10));
    }

    switch (target.personality) {
      case AiPersonality.honorable:
        factors.add(const TreatyFactor('Honorable Ruler', 6));
      case AiPersonality.paranoid:
        factors.add(const TreatyFactor('Paranoid Ruler', -12));
      case AiPersonality.expansionist:
        factors.add(const TreatyFactor('Expansionist Ambition', -8));
      case AiPersonality.greedy:
        if (clauses.contains(TreatyClause.tributeOffered)) {
          factors.add(const TreatyFactor('Greedy Loves Tribute', 16));
        } else {
          factors.add(const TreatyFactor('Greedy Demands Gold', -6));
        }
    }

    for (final clause in clauses) {
      switch (clause) {
        case TreatyClause.alliance:
          factors.add(const TreatyFactor('Alliance Commitment', -18));
        case TreatyClause.defensivePact:
          factors.add(const TreatyFactor('Defensive Pact', -8));
        case TreatyClause.truce:
          factors.add(const TreatyFactor('Mutual Truce', 10));
        case TreatyClause.tradeAgreement:
          factors.add(const TreatyFactor('Mutual Trade Profit', 14));
        case TreatyClause.tributeOffered:
          factors.add(const TreatyFactor('Gold Tribute (120g)', 26));
      }
    }

    final total = factors.fold<int>(0, (sum, f) => sum + f.delta);
    return TreatyScoreResult(total: total, factors: factors);
  }
}
