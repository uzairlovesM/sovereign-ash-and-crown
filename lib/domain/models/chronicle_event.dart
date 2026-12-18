enum EventTone { neutral, triumph, danger, diplomacy }

class ChronicleEvent {
  const ChronicleEvent({
    required this.id,
    required this.turn,
    required this.year,
    required this.season,
    required this.title,
    required this.summary,
    required this.tone,
    this.rebelKingdomId,
  });

  final String id;
  final int turn;
  final int year;
  final String season;
  final String title;
  final String summary;
  final EventTone tone;
  final String? rebelKingdomId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'turn': turn,
        'year': year,
        'season': season,
        'title': title,
        'summary': summary,
        'tone': tone.name,
        'rebel': rebelKingdomId,
      };

  factory ChronicleEvent.fromJson(Map<String, dynamic> json) => ChronicleEvent(
        id: json['id'] as String,
        turn: json['turn'] as int,
        year: json['year'] as int,
        season: json['season'] as String,
        title: json['title'] as String,
        summary: json['summary'] as String,
        tone: EventTone.values.byName(json['tone'] as String),
        rebelKingdomId: json['rebel'] as String?,
      );
}
