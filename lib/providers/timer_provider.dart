import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TimerProvider extends ChangeNotifier with WidgetsBindingObserver {
  final service = FlutterBackgroundService();

  List<int> sequence = [60];
  int maxLoops = 1;

  int remainingSeconds = 0;
  int currentLoop = 1;
  int currentTimerIndex = 0;
  bool isRunning = false;
  bool isPreparing = false;
  int totalTimers = 0;

  List<Map<String, dynamic>> savedPresets = [];

  TimerProvider() {
    WidgetsBinding.instance.addObserver(this);
    _listenToService();
    loadPresets();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      if (!isRunning && !isPreparing) {
        stopTimer();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _listenToService() {
    service.on('tick').listen((event) {
      if (event != null) {
        if (isPreparing) isPreparing = false;

        remainingSeconds = event['remaining'] ?? 0;
        currentLoop = event['currentLoop'] ?? 1;
        currentTimerIndex = event['currentTimerIndex'] ?? 0;
        totalTimers = event['totalTimers'] ?? 0;
        isRunning = true;
        notifyListeners();
      }
    });
    // Event timerFinished ditangkap langsung di Halaman UI (HomeScreen) agar bisa munculin Pop-up
  }

  Future<void> loadPresets() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString('timer_presets');
    if (data != null) {
      final List<dynamic> decoded = jsonDecode(data);
      savedPresets = decoded.map<Map<String, dynamic>>((e) {
        return {
          'sequence': (e['sequence'] as List).map((i) => i as int).toList(),
          'maxLoops': e['maxLoops'] as int,
        };
      }).toList();
      notifyListeners();
    }
  }

  Future<void> saveNewPreset(List<int> seq, int loops) async {
    savedPresets.add(<String, dynamic>{'sequence': List<int>.from(seq), 'maxLoops': loops});
    await _saveToStorage();
  }

  Future<void> updatePreset(int index, List<int> seq, int loops) async {
    savedPresets[index] = <String, dynamic>{'sequence': List<int>.from(seq), 'maxLoops': loops};
    await _saveToStorage();
  }

  Future<void> deletePreset(int index) async {
    savedPresets.removeAt(index);
    await _saveToStorage();
  }

  void reorderPresets(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    final item = savedPresets.removeAt(oldIndex);
    savedPresets.insert(newIndex, item);
    _saveToStorage();
  }

  Future<void> _saveToStorage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('timer_presets', jsonEncode(savedPresets));
    notifyListeners();
  }

  void setSetupData({required List<int> sequence, required int maxLoops}) {
    this.sequence = List<int>.from(sequence);
    this.maxLoops = maxLoops;
    notifyListeners();
  }

  void startTimer() async {
    isPreparing = true;
    notifyListeners();

    bool isRunningInService = await service.isRunning();
    if (!isRunningInService) {
      await service.startService();
    }

    await Future.delayed(const Duration(seconds: 1, milliseconds: 500));

    service.invoke('startTimer', {
      'sequence': sequence,
      'maxLoops': maxLoops,
    });
  }

  void stopTimer() {
    service.invoke('stopService');
    isRunning = false;
    isPreparing = false;
    remainingSeconds = 0;
    notifyListeners();
  }
}