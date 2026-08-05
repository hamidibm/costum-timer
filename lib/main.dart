import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';

// Sesuaikan path import dengan struktur folder Anda
import 'services/timer_service.dart';
import 'providers/timer_provider.dart';
import 'ui/main_app/screens/home_screen.dart';

// Dummy entry point untuk menenangkan flutter_overlay_window
// Nanti akan kita isi dengan UI sungguhan saat mengerjakan Bagian 4 (Overlay)
@pragma("vm:entry-point")
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
}

void main() async {
  // Wajib dipanggil pertama kali sebelum inisialisasi native lainnya
  WidgetsFlutterBinding.ensureInitialized();

  // 1. TODONG IZIN NOTIFIKASI
  // Sangat krusial untuk Android 13+ agar sistem tidak membunuh Foreground Service
  if (await Permission.notification.isDenied) {
    await Permission.notification.request();
  }

  // 2. NYALAKAN MESIN FOREGROUND SERVICE
  await TimerEngineService.initializeService();

  runApp(
    // 3. BUNGKUS APLIKASI DENGAN PROVIDER
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TimerProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 4. INISIALISASI SCREEN UTIL (Standard Android 360x800)
    return ScreenUtilInit(
      designSize: const Size(360, 800),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp(
          title: 'Interval Timer MVP',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF2196F3),
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
          home: const HomeScreen(), // Mengarah ke UI Utama
        );
      },
    );
  }
}