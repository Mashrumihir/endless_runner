import 'package:audioplayers/audioplayers.dart';
import 'storage_service.dart';

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  late AudioPlayer _bgmPlayer;
  
  bool _isBgmPlaying = false;

  void init() {
    _bgmPlayer = AudioPlayer();
    
    // Set release mode for looping background music
    _bgmPlayer.setReleaseMode(ReleaseMode.loop);
  }

  Future<void> playBgm() async {
    if (!StorageService().isSoundEnabled) return;
    if (_isBgmPlaying) return;

    try {
      // In a real app, bgm.wav would be inside assets/audio/
      await _bgmPlayer.play(AssetSource('audio/cyber_bgm.wav'), volume: 1.0);
      _isBgmPlaying = true;
    } catch (e) {
      print("Could not play BGM (asset may not exist yet): $e");
    }
  }

  Future<void> stopBgm() async {
    try {
      await _bgmPlayer.stop();
      _isBgmPlaying = false;
    } catch (e) {
      print("Could not stop BGM: $e");
    }
  }

  Future<void> playSfx(String name) async {
    if (!StorageService().isSoundEnabled) return;

    try {
      // Create a temporary player to allow overlapping sound effects
      final player = AudioPlayer();
      await player.play(AssetSource('audio/$name.wav'), volume: 1.0);
      // Clean up after playing
      player.onPlayerComplete.listen((_) {
        player.dispose();
      });
    } catch (e) {
      print("Could not play SFX $name (asset may not exist yet): $e");
    }
  }

  void toggleSound() {
    final bool current = StorageService().isSoundEnabled;
    StorageService().setSoundEnabled(!current);
    
    if (!current) {
      // Sound was turned on, start BGM if in game
      playBgm();
    } else {
      // Sound was turned off, stop BGM
      stopBgm();
    }
  }
}
