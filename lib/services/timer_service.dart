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

    const androidChannel = AndroidNotificationChannel(
      'timer_channel',
      'Interval Timer Service',
      description: 'Status timer saat berjalan di background',
      importance: Importance.low,
    );

    // Bikin channel baru (v2) supaya sistem Android mereset izin pop-up nya jadi paling tinggi
    const completionChannel = AndroidNotificationChannel(
      'timer_completion_channel_v2',
      'Timer Selesai',
      description: 'Notifikasi saat seluruh sesi latihan tuntas',
      importance: Importance.max,
    );

    final flnPlugin = FlutterLocalNotificationsPlugin();

    await flnPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    await flnPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(completionChannel);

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

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  final audioSession = await session.AudioSession.instance;

  await audioSession.configure(session.AudioSessionConfiguration(
    avAudioSessionCategory: session.AVAudioSessionCategory.playback,
    avAudioSessionCategoryOptions: session.AVAudioSessionCategoryOptions.mixWithOthers |
    session.AVAudioSessionCategoryOptions.duckOthers,
    androidAudioAttributes: const session.AndroidAudioAttributes(
      contentType: session.AndroidAudioContentType.sonification,
      usage: session.AndroidAudioUsage.notificationEvent,
    ),
    androidAudioFocusGainType: session.AndroidAudioFocusGainType.gainTransientMayDuck,
    androidWillPauseWhenDucked: false,
  ));

  final ap.AudioPlayer audioPlayer = ap.AudioPlayer();
  await audioPlayer.setAudioContext(ap.AudioContext(
    android: const ap.AudioContextAndroid(
      isSpeakerphoneOn: true,
      audioFocus: ap.AndroidAudioFocus.gainTransientMayDuck,
    ),
  ));

  await audioPlayer.setSource(ap.AssetSource('sounds/beep.mp3'));

  Timer? periodicTimer;
  DateTime? startTime;

  List<int> timerSequence = [];
  int maxLoops = 0;

  int currentLoop = 0;
  int currentTimerIndex = 0;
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
    List<dynamic> rawSequence = event?['sequence'] ?? [60];
    timerSequence = rawSequence.map((e) => int.parse(e.toString())).toList();
    maxLoops = event?['maxLoops'] ?? 0;

    currentLoop = 0;
    currentTimerIndex = 0;
    currentTargetDuration = timerSequence[currentTimerIndex];
    startTime = DateTime.now();
    isRunning = true;

    periodicTimer?.cancel();

    service.invoke('tick', {
      'remaining': currentTargetDuration,
      'currentLoop': currentLoop + 1,
      'currentTimerIndex': currentTimerIndex,
      'maxLoops': maxLoops,
      'totalTimers': timerSequence.length
    });

    updateNotification(
        "Loop ${currentLoop + 1}",
        "Timer ${currentTimerIndex + 1}: $currentTargetDuration detik"
    );

    periodicTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) async {
      if (!isRunning) return;

      final now = DateTime.now();
      final elapsed = now.difference(startTime!).inSeconds;
      final remaining = currentTargetDuration - elapsed;

      updateNotification(
          "Loop ${currentLoop + 1}",
          "Timer ${currentTimerIndex + 1}: $remaining detik"
      );

      service.invoke('tick', {
        'remaining': remaining,
        'currentLoop': currentLoop + 1,
        'currentTimerIndex': currentTimerIndex,
        'maxLoops': maxLoops,
        'totalTimers': timerSequence.length
      });

      if (remaining <= 0) {
        audioPlayer.play(ap.AssetSource('sounds/beep.mp3'));

        currentTimerIndex++;

        if (currentTimerIndex >= timerSequence.length) {
          currentLoop++;
          currentTimerIndex = 0;

          if (maxLoops > 0 && currentLoop >= maxLoops) {
            timer.cancel();
            isRunning = false;

            // 1. Tembak UI biar Pop-up Windows di tengah aplikasi muncul
            service.invoke('timerFinished');

            // 2. Tembak Alarm Android biar maksa nabrak YouTube
            final fln = FlutterLocalNotificationsPlugin();
            await fln.show(
              id: 889,
              title: 'Selesai! 🎉',
              body: 'Mantap jiwa buk, dah selesai olahraganya.\nGaskan bukk, semoga sehat selalu! 🔥',
              notificationDetails: const NotificationDetails(
                android: AndroidNotificationDetails(
                  'timer_completion_channel_v2',
                  'Timer Selesai',
                  importance: Importance.max,
                  priority: Priority.high,
                  fullScreenIntent: true, // INI MAGIC-NYA: Bertindak seperti Alarm Telepon masuk!
                  icon: '@mipmap/ic_launcher',
                ),
              ),
            );

            // Tunggu bunyi selesai, baru matikan mesin background
            await audioPlayer.onPlayerComplete.first;
            service.stopSelf();
            return;
          }
        }

        currentTargetDuration = timerSequence[currentTimerIndex];
        startTime = DateTime.now();
      }
    });
  });
}