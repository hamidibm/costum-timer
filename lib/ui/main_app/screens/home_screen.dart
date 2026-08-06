import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:flutter_background_service/flutter_background_service.dart';

import '../../../../commons/colors.dart';
import '../../../../commons/fonts.dart';
import '../../../../providers/timer_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  StreamSubscription? _finishedSubscription;

  @override
  void initState() {
    super.initState();
    _finishedSubscription = FlutterBackgroundService().on('timerFinished').listen((event) {
      context.read<TimerProvider>().isRunning = false;
      context.read<TimerProvider>().remainingSeconds = 0;
    });
  }

  @override
  void dispose() {
    _finishedSubscription?.cancel();
    super.dispose();
  }

  void _showWarning(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Stop timer terlebih dahulu untuk kembali!', style: regularFont(14).copyWith(color: Colors.white)),
        backgroundColor: accentColor,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final timerState = context.watch<TimerProvider>();

    return PopScope(
      canPop: !timerState.isRunning && !timerState.isPreparing,
      onPopInvoked: (didPop) {
        if (!didPop && (timerState.isRunning || timerState.isPreparing)) {
          _showWarning(context);
        }
      },
      child: Scaffold(
        backgroundColor: bgPrimary,
        appBar: AppBar(
          title: Text('Interval Timer', style: semiBoldFont(20)),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (timerState.isRunning || timerState.isPreparing) {
                _showWarning(context);
              } else {
                Navigator.pop(context);
              }
            },
          ),
        ),
        body: Stack(
          children: [
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Column(
                    children: [
                      Text(
                        'Loop: ${timerState.currentLoop} / ${timerState.maxLoops == 0 ? "∞" : timerState.maxLoops}',
                        style: regularFont(16).copyWith(color: textSecondary),
                      ),
                      SizedBox(height: 10.h),
                      Text(
                        'Timer Ke-${timerState.currentTimerIndex + 1} dari ${timerState.totalTimers}',
                        style: mediumFont(18).copyWith(color: primaryColor),
                      ),
                      SizedBox(height: 30.h),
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
                  ),
                  SizedBox(height: 50.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: timerState.isRunning || timerState.isPreparing ? bgDisabled : primaryColor,
                          padding: EdgeInsets.symmetric(horizontal: 35.w, vertical: 15.h),
                        ),
                        onPressed: timerState.isRunning || timerState.isPreparing ? null : () {
                          context.read<TimerProvider>().startTimer();
                        },
                        child: Text('START', style: boldFont(16).copyWith(color: Colors.white)),
                      ),
                      SizedBox(width: 20.w),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentColor,
                          padding: EdgeInsets.symmetric(horizontal: 35.w, vertical: 15.h),
                        ),
                        onPressed: !timerState.isRunning && !timerState.isPreparing ? null : () {
                          context.read<TimerProvider>().stopTimer();
                        },
                        child: Text('STOP', style: boldFont(16).copyWith(color: Colors.white)),
                      ),
                    ],
                  )
                ],
              ),
            ),
            if (timerState.isPreparing)
              Container(
                color: Colors.black.withOpacity(0.6),
                child: Center(
                  child: CircularProgressIndicator(color: primaryColor),
                ),
              ),
          ],
        ),
      ),
    );
  }
}