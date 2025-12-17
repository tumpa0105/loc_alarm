import 'package:flutter_test/flutter_test.dart';
import 'dart:io';

void main() {
  test('Check if alarm sound file exists and is not empty', () {
    final file = File('assets/alarm_sound.mp3');
    
    expect(file.existsSync(), true, 
      reason: 'alarm_sound.mp3 must exist in assets folder');
    
    final fileSize = file.lengthSync();
    expect(fileSize > 1000, true, 
      reason: 'alarm_sound.mp3 appears to be a placeholder. Please add a real MP3 file (should be > 1KB)');
  });
}
