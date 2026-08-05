import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';

class TimerProvider extends ChangeNotifier {
  final service = FlutterBackgroundService();

  // --- STATE UNTUK INPUT USER ---
  // Default: 3 alarm (1 menit, 15 detik, 30 detik) seperti skenario Anda
  List<int> sequence = [60, 15, 30];
  int maxLoops = 2; // Default 2 putaran (0 = infinity)

  // --- STATE DARI SERVICE (UNTUK UI) ---
  int remainingSeconds = 0;
  int currentLoop = 1;
  int currentTimerIndex = 0;
  bool isRunning = false;
  int totalTimers = 0;

  TimerProvider() {
    _listenToService();
  }

  // MENDENGARKAN SIARAN DARI FOREGROUND SERVICE
  void _listenToService() {
    service.on('tick').listen((event) {
      if (event != null) {
        remainingSeconds = event['remaining'] ?? 0;
        currentLoop = event['currentLoop'] ?? 1;
        currentTimerIndex = event['currentTimerIndex'] ?? 0;
        totalTimers = event['totalTimers'] ?? 0;
        isRunning = true;
        notifyListeners(); // Update UI
      }
    });

    service.on('timerFinished').listen((event) {
      isRunning = false;
      remainingSeconds = 0;
      notifyListeners();
    });
  }

  // --- FUNGSI KENDALI DARI UI ---

  // FUNGSI BARU: Untuk menyimpan data dari SetupScreen sekaligus
  void setSetupData({required List<int> sequence, required int maxLoops}) {
    this.sequence = sequence;
    this.maxLoops = maxLoops;
    // Cukup panggil notifyListeners() sekali setelah kedua data di-update
    notifyListeners();
  }

  // Mengubah input alarm (Fungsi lama, bisa dihapus atau dipertahankan jika butuh update parsial)
  void updateSequence(List<int> newSequence) {
    sequence = newSequence;
    notifyListeners();
  }

  void updateMaxLoops(int loops) {
    maxLoops = loops;
    notifyListeners();
  }

  // Mengirim perintah ke otak (Service)
  void startTimer() async {
    bool isRunningInService = await service.isRunning();
    if (!isRunningInService) {
      await service.startService();

      // TAMBAHAN KRUSIAL: Tunggu Isolate FGS selesai booting
      await Future.delayed(const Duration(seconds: 1));
    }

    // Kirim list timer dan batas loop yang diatur user
    service.invoke('startTimer', {
      'sequence': sequence,
      'maxLoops': maxLoops,
    });

    isRunning = true;
    notifyListeners();
  }

  void stopTimer() {
    service.invoke('stopService');
    isRunning = false;
    remainingSeconds = 0;
    notifyListeners();
  }
}