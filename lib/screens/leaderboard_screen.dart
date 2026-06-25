import 'package:flutter/material.dart';
import 'neon_theme.dart';
import '../models/score_record.dart';
import '../services/storage_service.dart';
import '../services/audio_service.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  List<ScoreRecord> _scores = [];

  @override
  void initState() {
    super.initState();
    _loadScores();
  }

  void _loadScores() {
    setState(() {
      _scores = StorageService().getHighScores();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NeonColors.darkBg,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              const Color(0xFF0F011B),
              NeonColors.darkBg,
              const Color(0xFF07000E),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(25.0),
          child: Column(
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "DATABASE_LOGS",
                        style: NeonTheme.neonStyle(color: NeonColors.cyan, fontSize: 24, isBold: true),
                      ),
                      Text(
                        "TOP 10 PILOT ENTRIES RECORDED",
                        style: NeonTheme.neonStyle(color: NeonColors.cyan.withOpacity(0.6), fontSize: 10),
                      ),
                    ],
                  ),
                  
                  // Back Button
                  Container(
                    height: 38,
                    decoration: NeonTheme.neonBoxDecoration(
                      color: NeonColors.pink,
                      bgColor: Colors.black.withOpacity(0.5),
                      borderRadius: 8,
                      borderWidth: 1.5,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          AudioService().playSfx('click');
                          Navigator.of(context).pop();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Center(
                            child: Row(
                              children: [
                                const Icon(Icons.arrow_back, color: NeonColors.pink, size: 16),
                                const SizedBox(width: 8),
                                Text(
                                  "BACK_TO_BASE",
                                  style: NeonTheme.neonStyle(color: NeonColors.pink, fontSize: 11, isBold: true),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 20),

              // Scores Table
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.4),
                    border: Border.all(color: NeonColors.cyan.withOpacity(0.2)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: _scores.isEmpty
                      ? _buildEmptyState()
                      : Column(
                          children: [
                            // Table Header
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              decoration: BoxDecoration(
                                color: NeonColors.cyan.withOpacity(0.08),
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(9),
                                  topRight: Radius.circular(9),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 1,
                                    child: Text("RANK", style: NeonTheme.neonStyle(color: NeonColors.cyan, fontSize: 11, isBold: true)),
                                  ),
                                  Expanded(
                                    flex: 3,
                                    child: Text("SCORE", style: NeonTheme.neonStyle(color: NeonColors.cyan, fontSize: 11, isBold: true)),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text("DISTANCE", style: NeonTheme.neonStyle(color: NeonColors.cyan, fontSize: 11, isBold: true)),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text("COINS", style: NeonTheme.neonStyle(color: NeonColors.cyan, fontSize: 11, isBold: true)),
                                  ),
                                  Expanded(
                                    flex: 3,
                                    child: Text("PILOT ID", style: NeonTheme.neonStyle(color: NeonColors.cyan, fontSize: 11, isBold: true)),
                                  ),
                                ],
                              ),
                            ),
                            
                            // Table Content
                            Expanded(
                              child: ListView.separated(
                                padding: EdgeInsets.zero,
                                itemCount: _scores.length,
                                separatorBuilder: (context, index) => Divider(
                                  color: NeonColors.cyan.withOpacity(0.1),
                                  height: 1,
                                ),
                                itemBuilder: (context, index) {
                                  final record = _scores[index];
                                  final rank = index + 1;
                                  
                                  // Style top 3 uniquely
                                  Color rankColor = NeonColors.white;
                                  if (rank == 1) rankColor = NeonColors.yellow;
                                  if (rank == 2) rankColor = NeonColors.cyan;
                                  if (rank == 3) rankColor = NeonColors.pink;

                                  return Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          flex: 1,
                                          child: Text(
                                            "#${rank.toString().padLeft(2, '0')}",
                                            style: NeonTheme.neonStyle(color: rankColor, fontSize: 12, isBold: true),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 3,
                                          child: Text(
                                            "${record.score.toString().padLeft(6, '0')} PTS",
                                            style: NeonTheme.neonStyle(color: NeonColors.yellow, fontSize: 12, isBold: true),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            "${record.distance.toInt()} M",
                                            style: NeonTheme.neonStyle(color: NeonColors.cyan, fontSize: 12),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            "${record.coins} C",
                                            style: NeonTheme.neonStyle(color: NeonColors.green, fontSize: 12),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 3,
                                          child: Text(
                                            record.pilotName,
                                            style: NeonTheme.neonStyle(color: Colors.white, fontSize: 12, isBold: true),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.terminal, color: NeonColors.pink.withOpacity(0.5), size: 48),
          const SizedBox(height: 16),
          Text(
            "NO_LOGGED_DATA_FOUND",
            style: NeonTheme.neonStyle(color: NeonColors.pink, fontSize: 14, isBold: true),
          ),
          const SizedBox(height: 6),
          Text(
            "LAUNCH A SYSTEM RUN TO POPULATE DATABASE LOGS",
            style: NeonTheme.neonStyle(color: Colors.white38, fontSize: 10),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
