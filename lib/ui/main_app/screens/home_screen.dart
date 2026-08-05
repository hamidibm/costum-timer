import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

// Sesuaikan path import dengan struktur folder Anda
import '../../../../commons/colors.dart';
import '../../../../commons/fonts.dart';
import '../../../../providers/timer_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Membaca state dari Provider secara reaktif
    final timerState = context.watch<TimerProvider>();

    return Scaffold(
      backgroundColor: bgPrimary,
      appBar: AppBar(
        title: Text('Interval Timer', style: semiBoldFont(20)),
        backgroundColor: bgSecondary,
        centerTitle: true,
        elevation: 0,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Info Loop
            Text(
              'Loop: ${timerState.currentLoop} / ${timerState.maxLoops == 0 ? "∞" : timerState.maxLoops}',
              style: regularFont(16).copyWith(color: textSecondary),
            ),
            SizedBox(height: 10.h),

            // Info Urutan Timer
            Text(
              'Timer Ke-${timerState.currentTimerIndex + 1} dari ${timerState.totalTimers}',
              style: mediumFont(18).copyWith(color: primaryColor),
            ),
            SizedBox(height: 30.h),

            // Lingkaran Waktu Utama
            Container(
              width: 220.w, // Responsif menggunakan ScreenUtil
              height: 220.w, // Sengaja pakai .w juga agar bentuknya bulat sempurna
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: timerState.isRunning ? primaryColor : colorInactive,
                    width: 8.w
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                '${timerState.remainingSeconds}',
                style: boldFont(72), // Responsif karena .sp sudah di-setup di fonts.dart
              ),
            ),
            SizedBox(height: 50.h),

            // Tombol Kontrol
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: timerState.isRunning ? bgDisabled : primaryColor,
                    padding: EdgeInsets.symmetric(horizontal: 35.w, vertical: 15.h),
                  ),
                  onPressed: timerState.isRunning ? null : () {
                    context.read<TimerProvider>().startTimer();
                  },
                  child: Text('START', style: boldFont(16)),
                ),
                SizedBox(width: 20.w),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    padding: EdgeInsets.symmetric(horizontal: 35.w, vertical: 15.h),
                  ),
                  onPressed: !timerState.isRunning ? null : () {
                    context.read<TimerProvider>().stopTimer();
                  },
                  child: Text('STOP', style: boldFont(16)),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}