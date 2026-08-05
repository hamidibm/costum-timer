import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../../../../commons/colors.dart';
import '../../../../commons/fonts.dart';
import '../../../../providers/timer_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // ⚠️ WARNING FIXED: context.watch() DIBUANG dari level atas Scaffold!
    // Kerangka Scaffold & AppBar ini hanya akan di-build 1 kali.

    return Scaffold(
      backgroundColor: bgPrimary,
      appBar: AppBar(
        title: Text('Interval Timer', style: semiBoldFont(20)),
        centerTitle: true,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // KITA BUNGKUS WIDGET YANG BERUBAH TIAP 500ms DENGAN CONSUMER
            Consumer<TimerProvider>(
              builder: (context, timerState, child) {
                return Column(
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
                      width: 220.w,
                      height: 220.w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: timerState.isRunning ? primaryColor : colorInactive,
                          width: 8.w,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${timerState.remainingSeconds}',
                        style: boldFont(72),
                      ),
                    ),
                  ],
                );
              },
            ),

            SizedBox(height: 50.h),

            // Tombol Kontrol juga dibungkus Consumer karena merespons timerState.isRunning
            Consumer<TimerProvider>(
              builder: (context, timerState, child) {
                return Row(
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
                );
              },
            )
          ],
        ),
      ),
    );
  }
}