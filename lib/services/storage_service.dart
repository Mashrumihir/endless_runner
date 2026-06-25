import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/score_record.dart';

class StorageService {
  static const String _keyHighScores = 'cyber_runner_high_scores';
  static const String _keySoundEnabled = 'cyber_runner_sound_enabled';
  static const String _keyPilots = 'cyber_runner_pilots';
  static const String _keyActivePilot = 'cyber_runner_active_pilot';
  
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // Active Session Management
  String? getActivePilot() {
    return _prefs.getString(_keyActivePilot);
  }

  Future<void> setActivePilot(String? username) async {
    if (username == null) {
      await _prefs.remove(_keyActivePilot);
    } else {
      await _prefs.setString(_keyActivePilot, username);
    }
  }

  // Pilot Credentials Registry
  Map<String, String> _getRegisteredPilots() {
    final String? pilotsJson = _prefs.getString(_keyPilots);
    if (pilotsJson == null) return {};
    try {
      final Map<String, dynamic> decoded = json.decode(pilotsJson);
      return decoded.map((key, value) => MapEntry(key, value.toString()));
    } catch (e) {
      print("Error loading pilots: $e");
      return {};
    }
  }

  Future<bool> registerPilot(String username, String password) async {
    final usernameNormalized = username.trim().toUpperCase();
    if (usernameNormalized.isEmpty || password.isEmpty) return false;

    final pilots = _getRegisteredPilots();
    if (pilots.containsKey(usernameNormalized)) {
      return false; // Pilot already registered
    }

    pilots[usernameNormalized] = password;
    final String encoded = json.encode(pilots);
    await _prefs.setString(_keyPilots, encoded);
    
    // Automatically set as active pilot upon registration
    await setActivePilot(usernameNormalized);
    return true;
  }

  Future<bool> authenticatePilot(String username, String password) async {
    final usernameNormalized = username.trim().toUpperCase();
    if (usernameNormalized.isEmpty || password.isEmpty) return false;

    final pilots = _getRegisteredPilots();
    if (pilots.containsKey(usernameNormalized) && pilots[usernameNormalized] == password) {
      await setActivePilot(usernameNormalized);
      return true;
    }
    return false;
  }

  // Sound settings
  bool get isSoundEnabled {
    return _prefs.getBool(_keySoundEnabled) ?? true;
  }

  Future<void> setSoundEnabled(bool enabled) async {
    await _prefs.setBool(_keySoundEnabled, enabled);
  }

  // High Scores
  List<ScoreRecord> getHighScores() {
    final String? scoresJson = _prefs.getString(_keyHighScores);
    if (scoresJson == null) return [];
    
    try {
      final List<dynamic> decoded = json.decode(scoresJson);
      final List<ScoreRecord> records = decoded
          .map((item) => ScoreRecord.fromMap(item))
          .toList();
      // Sort descending
      records.sort((a, b) => b.score.compareTo(a.score));
      return records;
    } catch (e) {
      print("Error reading high scores: $e");
      return [];
    }
  }

  Future<void> saveScore(ScoreRecord record) async {
    final String pilot = getActivePilot() ?? 'GUEST';
    
    // Recreate record with the logged-in pilot name
    final recordWithPilot = ScoreRecord(
      score: record.score,
      coins: record.coins,
      distance: record.distance,
      date: record.date,
      pilotName: pilot,
    );

    final List<ScoreRecord> currentScores = getHighScores();
    currentScores.add(recordWithPilot);
    
    // Sort descending
    currentScores.sort((a, b) => b.score.compareTo(a.score));
    
    // Keep only top 10
    final List<ScoreRecord> topScores = currentScores.take(10).toList();
    
    final String encoded = json.encode(
      topScores.map((score) => score.toMap()).toList(),
    );
    
    await _prefs.setString(_keyHighScores, encoded);
  }

  int getHighScore() {
    final scores = getHighScores();
    return scores.isNotEmpty ? scores.first.score : 0;
  }
}
