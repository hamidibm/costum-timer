import 'dart:async';
import 'dart:ui';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_background_service_android/flutter_background_service_android.dart';
import 'package:audioplayers/audioplayers.dart' as ap;
import 'package:audio_session/audio_session.dart' as session;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';


class TimerEngineService {
  static Future<void> initializeService() async {
    final service = FlutterBackgroundService();

    // BARU: daftarkan channel dulu SEBELUM configure()
    const androidChannel = AndroidNotificationChannel(
      'timer_channel', // harus sama persis dgn notificationChannelId di bawah
      'Interval Timer Service',
      description: 'Status timer saat berjalan di background',
      importance: Importance.low, // wajib low/higher, jangan none
    );

    final flnPlugin = FlutterLocalNotificationsPlugin();
    await flnPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: 'timer_channel',
        initialNotificationTitle: 'Interval Timer',
        initialNotificationContent: 'Menunggu instruksi...',
        foregroundServiceNotificationId: 888,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
      ),
    );
  }
}

// WAJIB menggunakan pragma agar fungsi ini tidak terhapus saat kompilasi
// dan bisa dijalankan di Isolate terpisah (Headless)
@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  // ==========================================
  // 1. SETUP AUDIO ENGINE (ANTI-DUCKING/PAUSE)
  // ==========================================

  // Gunakan alias 'session' untuk pemanggilan AudioSession
  final audioSession = await session.AudioSession.instance;

  // HAPUS keyword 'const' di sini karena ada operasi bitwise '|' di bawahnya
  await audioSession.configure(session.AudioSessionConfiguration(
    avAudioSessionCategory: session.AVAudioSessionCategory.playback,
    avAudioSessionCategoryOptions: session.AVAudioSessionCategoryOptions.mixWithOthers |
    session.AVAudioSessionCategoryOptions.duckOthers,
    // const boleh dipakai di level properti ini karena murni statis
    androidAudioAttributes: const session.AndroidAudioAttributes(
      contentType: session.AndroidAudioContentType.sonification,
      usage: session.AndroidAudioUsage.notificationEvent,
    ),
    androidAudioFocusGainType: session.AndroidAudioFocusGainType.gainTransientMayDuck,
    androidWillPauseWhenDucked: false,
  ));

  // Gunakan alias 'ap' untuk pemanggilan AudioPlayers
  final ap.AudioPlayer audioPlayer = ap.AudioPlayer();
  await audioPlayer.setAudioContext(ap.AudioContext(
    android: const ap.AudioContextAndroid(
      isSpeakerphoneOn: true,
      audioFocus: ap.AndroidAudioFocus.gainTransientMayDuck,
    ),
  ));

  // ==========================================
  // 2. STATE TIMER & LOGIKA WAKTU (MULTI-TIMER & LOOPING)
  // ==========================================
  Timer? periodicTimer;
  DateTime? startTime;

  // State khusus sesuai spesifikasi Anda:
  List<int> timerSequence = []; // Menyimpan list timer (misal: [60, 15, 30])
  int maxLoops = 0;             // 0 = Infinite loop, >0 = Berhenti setelah X loop

  int currentLoop = 0;          // Melacak putaran saat ini
  int currentTimerIndex = 0;    // Melacak urutan alarm yang sedang jalan
  int currentTargetDuration = 0;
  bool isRunning = false;

  void updateNotification(String title, String content) {
    if (service is AndroidServiceInstance) {
      service.setForegroundNotificationInfo(title: title, content: content);
    }
  }

  service.on('stopService').listen((event) {
    periodicTimer?.cancel();
    service.stopSelf();
  });

  service.on('startTimer').listen((event) {
    // Menangkap payload List dari UI (default ke 1 menit jika kosong)
    List<dynamic> rawSequence = event?['sequence'] ?? [60];
    timerSequence = rawSequence.map((e) => int.parse(e.toString())).toList();
    maxLoops = event?['maxLoops'] ?? 0;

    // Reset state untuk sesi baru
    currentLoop = 0;
    currentTimerIndex = 0;
    currentTargetDuration = timerSequence[currentTimerIndex];
    startTime = DateTime.now();
    isRunning = true;

    periodicTimer?.cancel();

    periodicTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (!isRunning) return;

      final now = DateTime.now();
      final elapsed = now.difference(startTime!).inSeconds;
      final remaining = currentTargetDuration - elapsed;

      // Update teks notifikasi agar user tahu posisi loop-nya
      updateNotification(
          "Loop ${currentLoop + 1}",
          "Timer ${currentTimerIndex + 1}: $remaining detik"
      );

      // Broadcast ke UI Utama & Overlay dengan data yang lengkap
      service.invoke('tick', {
        'remaining': remaining,
        'currentLoop': currentLoop + 1,
        'currentTimerIndex': currentTimerIndex,
        'maxLoops': maxLoops,
        'totalTimers': timerSequence.length
      });

      // Transisi saat satu alarm habis
      if (remaining <= 0) {
        // 1. Bunyikan Beep numpang lewat (Anti-Ducking)
        audioPlayer.play(ap.AssetSource('sounds/beep.mp3'));

        // 2. Pindah ke timer berikutnya dalam daftar
        currentTimerIndex++;

        // 3. Jika semua alarm dalam 1 putaran sudah selesai
        if (currentTimerIndex >= timerSequence.length) {
          currentLoop++; // Tambah hitungan putaran/loop
          currentTimerIndex = 0; // Reset ke alarm pertama

          // Cek apakah user menset batas loop (dan apakah sudah tercapai)
          if (maxLoops > 0 && currentLoop >= maxLoops) {
            timer.cancel();
            isRunning = false;
            service.invoke('timerFinished');
            updateNotification("Selesai", "Latihan tuntas!");
            return; // Eksekusi berhenti total di sini
          }
        }

        // 4. Lanjut ke alarm berikutnya tanpa jeda sama sekali
        currentTargetDuration = timerSequence[currentTimerIndex];
        startTime = DateTime.now(); // Reset titik awal waktu
      }
    });
  });
}