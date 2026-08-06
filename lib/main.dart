import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // <-- TAMBAHAN: Untuk mengunci rotasi layar
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';

// Import design system
import 'commons/colors.dart';

// Sesuaikan path import
import 'services/timer_service.dart';
import 'providers/timer_provider.dart';
import 'ui/setup_screen.dart';

@pragma("vm:entry-point")
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // <-- TAMBAHAN: Kunci layar agar selalu Portrait (Tegak)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // TODONG IZIN NOTIFIKASI (Krusial untuk Android 13+)
  if (await Permission.notification.isDenied) {
    await Permission.notification.request();
  }

  // NYALAKAN MESIN FOREGROUND SERVICE
  await TimerEngineService.initializeService();

  runApp(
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
    return ScreenUtilInit(
      designSize: const Size(360, 800),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp(
          title: 'Timer Sehat', // <-- UPDATE: Nama aplikasi di-task manager
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            scaffoldBackgroundColor: bgPrimary, // Terintegrasi dengan colors.dart
            colorScheme: ColorScheme.fromSeed(
              seedColor: primaryColor, // Terintegrasi dengan colors.dart
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
            appBarTheme: const AppBarTheme(
              backgroundColor: bgSecondary,
              elevation: 0,
            ),
          ),
          // Halaman pertama yang dibuka adalah Setup, bukan Home
          home: const SetupScreen(),
        );
      },
    );
  }
}