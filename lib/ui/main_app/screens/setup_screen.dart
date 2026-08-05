import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../../../../commons/colors.dart';
import '../../../../commons/fonts.dart';
import '../../../../providers/timer_provider.dart';
import 'home_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final List<int> _timerSequence = [60];
  int _maxLoops = 1;

  void _addTimer() {
    setState(() => _timerSequence.add(60));
  }

  void _removeTimer(int index) {
    if (_timerSequence.length > 1) {
      setState(() => _timerSequence.removeAt(index));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Minimal harus ada 1 timer!', style: regularFont(14)),
          backgroundColor: accentColor,
        ),
      );
    }
  }

  void _updateTimer(int index, int newSeconds) {
    setState(() {
      _timerSequence[index] = newSeconds;
    });
  }

  void _saveAndProceed() {
    context.read<TimerProvider>().setSetupData(
      sequence: _timerSequence,
      maxLoops: _maxLoops,
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgPrimary,
      appBar: AppBar(
        title: Text('Interval Setup', style: semiBoldFont(20)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
                children: [
                  _buildLoopConfiguration(),
                  SizedBox(height: 24.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Timer Sequence', style: semiBoldFont(18)),
                      IconButton(
                        onPressed: _addTimer,
                        icon: Icon(Icons.add_circle, color: primaryColor, size: 28.sp),
                      )
                    ],
                  ),
                  SizedBox(height: 12.h),
                  ..._timerSequence.asMap().entries.map((entry) {
                    return _buildTimerItem(entry.key, entry.value);
                  }).toList(),
                ],
              ),
            ),
            _buildBottomButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildLoopConfiguration() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: bgSecondary,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Max Loops', style: mediumFont(16).copyWith(color: textSecondary)),
          Row(
            children: [
              IconButton(
                onPressed: () {
                  if (_maxLoops > 1) setState(() => _maxLoops--);
                },
                icon: Icon(Icons.remove_circle_outline, color: colorInactive, size: 24.sp),
              ),
              SizedBox(
                width: 40.w,
                child: Text(
                  '$_maxLoops',
                  textAlign: TextAlign.center,
                  style: boldFont(18),
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _maxLoops++),
                icon: Icon(Icons.add_circle_outline, color: colorInactive, size: 24.sp),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildTimerItem(int index, int currentSeconds) {
    TextEditingController controller = TextEditingController(text: currentSeconds.toString());

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: bgSecondary,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: bgSubtle, width: 1),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(10.w),
            decoration: const BoxDecoration(
              color: bgPrimary,
              shape: BoxShape.circle,
            ),
            child: Text(
              '${index + 1}',
              style: boldFont(14).copyWith(color: primaryColor),
            ),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Row(
              children: [
                SizedBox(
                  width: 80.w,
                  child: TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: regularFont(18),
                    decoration: InputDecoration(
                      contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                      filled: true,
                      fillColor: bgPrimary,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.r),
                        borderSide: BorderSide.none,
                      ),
                      suffixText: 's',
                      suffixStyle: regularFont(14).copyWith(color: textSecondary),
                    ),
                    onChanged: (val) {
                      int newDuration = int.tryParse(val) ?? 0;
                      _updateTimer(index, newDuration);
                    },
                  ),
                ),
                SizedBox(width: 12.w),
                Text('Detik', style: regularFont(14).copyWith(color: textSecondary)),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _removeTimer(index),
            icon: Icon(Icons.delete_outline, color: accentColor, size: 24.sp),
          )
        ],
      ),
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: const BoxDecoration(
        color: bgSecondary,
        boxShadow: [
          BoxShadow(
            color: Colors.black45,
            offset: Offset(0, -4),
            blurRadius: 8,
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _saveAndProceed,
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          minimumSize: Size(double.infinity, 56.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
        ),
        child: Text(
          'Simpan & Lanjut',
          style: boldFont(16).copyWith(color: textPrimary),
        ),
      ),
    );
  }
}