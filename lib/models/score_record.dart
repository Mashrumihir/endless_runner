import 'dart:convert';

class ScoreRecord {
  final int score;
  final int coins;
  final double distance;
  final DateTime date;
  final String pilotName;

  ScoreRecord({
    required this.score,
    required this.coins,
    required this.distance,
    required this.date,
    this.pilotName = 'GUEST',
  });

  Map<String, dynamic> toMap() {
    return {
      'score': score,
      'coins': coins,
      'distance': distance,
      'date': date.toIso8601String(),
      'pilotName': pilotName,
    };
  }

  factory ScoreRecord.fromMap(Map<String, dynamic> map) {
    return ScoreRecord(
      score: map['score'] ?? 0,
      coins: map['coins'] ?? 0,
      distance: (map['distance'] as num?)?.toDouble() ?? 0.0,
      date: DateTime.parse(map['date'] ?? DateTime.now().toIso8601String()),
      pilotName: map['pilotName'] ?? 'GUEST',
    );
  }

  String toJson() => json.encode(toMap());

  factory ScoreRecord.fromJson(String source) => ScoreRecord.fromMap(json.decode(source));
}
