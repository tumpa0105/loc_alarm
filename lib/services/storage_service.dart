import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/geo_alarm.dart';

class StorageService {
  static const String _alarmsKey = 'geo_alarms';
  
  // Save all alarms
  Future<void> saveAlarms(List<GeoAlarm> alarms) async {
    final prefs = await SharedPreferences.getInstance();
    final alarmsJson = alarms.map((alarm) => alarm.toJson()).toList();
    await prefs.setString(_alarmsKey, jsonEncode(alarmsJson));
  }
  
  // Load all alarms
  Future<List<GeoAlarm>> loadAlarms() async {
    final prefs = await SharedPreferences.getInstance();
    final alarmsString = prefs.getString(_alarmsKey);
    
    if (alarmsString == null || alarmsString.isEmpty) {
      return [];
    }
    
    final List<dynamic> alarmsJson = jsonDecode(alarmsString);
    return alarmsJson.map((json) => GeoAlarm.fromJson(json)).toList();
  }
  
  // Add a new alarm
  Future<void> addAlarm(GeoAlarm alarm) async {
    final alarms = await loadAlarms();
    alarms.add(alarm);
    await saveAlarms(alarms);
  }
  
  // Update an existing alarm
  Future<void> updateAlarm(GeoAlarm updatedAlarm) async {
    final alarms = await loadAlarms();
    final index = alarms.indexWhere((alarm) => alarm.id == updatedAlarm.id);
    
    if (index != -1) {
      alarms[index] = updatedAlarm;
      await saveAlarms(alarms);
    }
  }
  
  // Delete an alarm
  Future<void> deleteAlarm(String alarmId) async {
    final alarms = await loadAlarms();
    alarms.removeWhere((alarm) => alarm.id == alarmId);
    await saveAlarms(alarms);
  }
  
  // Get a specific alarm
  Future<GeoAlarm?> getAlarm(String alarmId) async {
    final alarms = await loadAlarms();
    try {
      return alarms.firstWhere((alarm) => alarm.id == alarmId);
    } catch (e) {
      return null;
    }
  }
  
  // Clear all alarms
  Future<void> clearAllAlarms() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_alarmsKey);
  }
}
