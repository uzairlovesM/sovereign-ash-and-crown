enum TreatyClause {
  alliance('Alliance', 'Join each other in offensive and defensive wars'),
  defensivePact('Defensive Pact', 'Aid each other when invaded'),
  truce('Non-Aggression Truce', 'No invasions for 12 seasons'),
  tradeAgreement('Trade Agreement', 'Boosts gold yield from mutual borders'),
  tributeOffered('Offer Tribute (120g)', 'Send 120 gold to sweeten negotiations');

  const TreatyClause(this.label, this.summary);
  final String label;
  final String summary;
}

class Treaty {
  const Treaty({
    required this.id,
    required this.kingdomA,
    required this.kingdomB,
    required this.clauses,
    required this.expiresTurn,
  });

  final String id;
  final String kingdomA;
  final String kingdomB;
  final List<TreatyClause> clauses;
  final int expiresTurn;

  bool involves(String kingdomId) => kingdomA == kingdomId || kingdomB == kingdomId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'a': kingdomA,
        'b': kingdomB,
        'clauses': clauses.map((c) => c.name).toList(),
        'exp': expiresTurn,
      };

  factory Treaty.fromJson(Map<String, dynamic> json) => Treaty(
        id: json['id'] as String,
        kingdomA: json['a'] as String,
        kingdomB: json['b'] as String,
        clauses: (json['clauses'] as List<dynamic>)
            .map((e) => TreatyClause.values.byName(e as String))
            .toList(),
        expiresTurn: json['exp'] as int,
      );
}
