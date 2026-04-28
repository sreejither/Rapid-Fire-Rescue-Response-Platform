import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class SoundService {
  static final AudioPlayer _player = AudioPlayer();

  /// Play alert sound when new incident arrives
  static Future<void> playAlertSound() async {
    try {
      await _player.play(AssetSource('sounds/alert_beep.mp3'));
    } catch (e) {
      debugPrint('Sound error: $e');
    }
  }

  static void dispose() {
    _player.dispose();
  }
}
