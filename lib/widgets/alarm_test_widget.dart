import 'package:flutter/material.dart';
import '../services/alarm_manager_service.dart';

/// Simple test widget to verify alarm system
class AlarmTestWidget extends StatefulWidget {
  const AlarmTestWidget({Key? key}) : super(key: key);

  @override
  State<AlarmTestWidget> createState() => _AlarmTestWidgetState();
}

class _AlarmTestWidgetState extends State<AlarmTestWidget> {
  final AlarmManagerService _alarmManager = AlarmManagerService();
  bool _isInitialized = false;
  Set<String> _ringingAlarms = {};

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await _alarmManager.initialize();
    
    // Listen for ringing alarms
    _alarmManager.ringingAlarms.listen((ringingSet) {
      setState(() {
        _ringingAlarms = ringingSet;
      });
      
      if (ringingSet.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🚨 ALARM TRIGGERED! ${ringingSet.length} alarm(s) ringing'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 10),
          ),
        );
      }
    });
    
    setState(() => _isInitialized = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _ringingAlarms.isEmpty ? Colors.green[100] : Colors.red[100],
        border: Border.all(
          color: _ringingAlarms.isEmpty ? Colors.green : Colors.red,
          width: 3,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _ringingAlarms.isEmpty ? Icons.check_circle : Icons.alarm,
            size: 48,
            color: _ringingAlarms.isEmpty ? Colors.green : Colors.red,
          ),
          const SizedBox(height: 8),
          Text(
            _ringingAlarms.isEmpty
                ? 'System Ready'
                : '🚨 ALARM RINGING! 🚨',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: _ringingAlarms.isEmpty ? Colors.green[900] : Colors.red[900],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _alarmManager.isUsingNativeGeofencing
                ? 'Native Geofencing Active'
                : 'Location Tracking Active',
            style: const TextStyle(fontSize: 14),
          ),
          if (_ringingAlarms.isNotEmpty) ...[
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                for (final alarmId in _ringingAlarms) {
                  await _alarmManager.stopAlarmFor(alarmId);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('STOP ALARM'),
            ),
          ],
        ],
      ),
    );
  }

  @override
  void dispose() {
    _alarmManager.dispose();
    super.dispose();
  }
}
