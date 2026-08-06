import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:flutter_background_service/flutter_background_service.dart';

import '../../commons/colors.dart';
import '../../commons/fonts.dart';
import '../../providers/timer_provider.dart';
import 'home_screen.dart';

// ==========================================
// HALAMAN 1: DAFTAR PRESET TERSIMPAN
// ==========================================
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  StreamSubscription? _finishedSubscription;

  @override
  void initState() {
    super.initState();
    // PENYELAMAT BUG: Mendengarkan sinyal selesai dari background walau HomeScreen tertutup
    _finishedSubscription = FlutterBackgroundService().on('timerFinished').listen((event) {
      if (mounted) {
        context.read<TimerProvider>().isRunning = false;
        context.read<TimerProvider>().remainingSeconds = 0;
      }
    });
  }

  @override
  void dispose() {
    _finishedSubscription?.cancel();
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    int h = totalSeconds ~/ 3600;
    int m = (totalSeconds % 3600) ~/ 60;
    int s = totalSeconds % 60;
    if (h > 0) return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  // WIDGET KHUSUS: Mini Player
  Widget _buildMiniPlayer(BuildContext context, TimerProvider timerState) {
    return GestureDetector(
      onTap: () {
        // Bawa user kembali ke layar timer saat diklik
        Navigator.push(context, MaterialPageRoute(builder: (context) => const HomeScreen()));
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        decoration: const BoxDecoration(
            color: primaryColor,
            boxShadow: [
              BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, -2))
            ]
        ),
        child: SafeArea(
          bottom: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.timer, color: Colors.white),
                  SizedBox(width: 12.w),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Sesi Aktif Berjalan', style: semiBoldFont(14).copyWith(color: Colors.white)),
                      Text('Timer Ke-${timerState.currentTimerIndex + 1} - Sisa ${timerState.remainingSeconds}s', style: regularFont(12).copyWith(color: Colors.white70)),
                    ],
                  ),
                ],
              ),
              const Icon(Icons.chevron_right, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TimerProvider>();
    final presets = provider.savedPresets;

    return Scaffold(
      backgroundColor: bgPrimary,
      appBar: AppBar(title: Text('Daftar Timer', style: semiBoldFont(20)), centerTitle: true),
      // MUNCULKAN MINI PLAYER JIKA TIMER SEDANG JALAN
      bottomNavigationBar: provider.isRunning ? _buildMiniPlayer(context, provider) : null,

      body: SafeArea(
        child: presets.isEmpty
            ? Center(child: Text('Belum ada timer tersimpan.\nTekan + untuk membuat.', textAlign: TextAlign.center, style: regularFont(16).copyWith(color: textSecondary)))
            : ReorderableListView.builder(
          padding: EdgeInsets.only(left: 20.w, right: 20.w, top: 20.h, bottom: 120.h),
          itemCount: presets.length,
          onReorder: (oldIndex, newIndex) {
            context.read<TimerProvider>().reorderPresets(oldIndex, newIndex);
          },
          itemBuilder: (context, index) {
            final preset = presets[index];
            final List<int> seq = preset['sequence'];
            final int loops = preset['maxLoops'];

            return Container(
              key: ValueKey('preset_$index'),
              margin: EdgeInsets.only(bottom: 16.h),
              decoration: BoxDecoration(
                color: bgSecondary,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: bgSubtle, width: 1),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16.r),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PresetFormScreen(editIndex: index, initialSequence: List.from(seq), initialLoops: loops),
                    ),
                  );
                },
                child: Padding(
                  padding: EdgeInsets.fromLTRB(10.w, 16.w, 10.w, 16.w),
                  child: Row(
                    children: [
                      ReorderableDragStartListener(
                        index: index,
                        child: Icon(Icons.drag_handle, color: textSecondary, size: 28.sp),
                      ),
                      SizedBox(width: 10.w),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('$loops Loop', style: boldFont(22).copyWith(color: primaryColor)),
                            Text('${seq.length} Timer', style: semiBoldFont(14).copyWith(color: textSecondary)),
                            SizedBox(height: 12.h),

                            ...seq.take(3).toList().asMap().entries.map((entry) {
                              return Padding(
                                padding: EdgeInsets.only(bottom: 4.h),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(width: 18.w, child: Text('${entry.key + 1}.', style: boldFont(16).copyWith(color: textPrimary))),
                                    Text(_formatDuration(entry.value), style: boldFont(16).copyWith(color: textPrimary)),
                                  ],
                                ),
                              );
                            }),

                            if (seq.length > 3)
                              Padding(
                                padding: EdgeInsets.only(top: 4.h, left: 18.w),
                                child: Text('+ ${seq.length - 3} timer lainnya...', style: regularFont(13).copyWith(color: textSecondary, fontStyle: FontStyle.italic)),
                              ),
                          ],
                        ),
                      ),

                      // TOMBOL AKSI DI KANAN
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(Icons.delete_outline, color: accentColor, size: 24.sp),
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  backgroundColor: bgSecondary,
                                  title: Text('Hapus Preset?', style: semiBoldFont(18)),
                                  content: Text('Preset timer ini akan dihapus secara permanen.', style: regularFont(14).copyWith(color: textPrimary)),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Batal', style: regularFont(14).copyWith(color: textSecondary))),
                                    TextButton(
                                      onPressed: () {
                                        context.read<TimerProvider>().deletePreset(index);
                                        Navigator.pop(ctx);
                                      },
                                      child: Text('Hapus', style: boldFont(14).copyWith(color: accentColor)),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          IconButton(
                            icon: Icon(Icons.play_circle_fill, color: primaryColor, size: 42.sp),
                            onPressed: () {
                              final tp = context.read<TimerProvider>();

                              // KILL & REPLACE LOGIC
                              if (tp.isRunning) {
                                tp.stopTimer(); // Matikan yang lama
                              }

                              tp.setSetupData(sequence: seq, maxLoops: loops);
                              tp.startTimer(); // Langsung gaskan yang baru

                              Navigator.push(context, MaterialPageRoute(builder: (context) => const HomeScreen()));
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: primaryColor,
        child: const Icon(Icons.add, color: textPrimary),
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const PresetFormScreen()));
        },
      ),
    );
  }
}

// ==========================================
// HALAMAN 2: FORM CREATE & EDIT
// ==========================================
class PresetFormScreen extends StatefulWidget {
  final int? editIndex;
  final List<int>? initialSequence;
  final int? initialLoops;

  const PresetFormScreen({super.key, this.editIndex, this.initialSequence, this.initialLoops});

  @override
  State<PresetFormScreen> createState() => _PresetFormScreenState();
}

class _PresetFormScreenState extends State<PresetFormScreen> {
  late List<int> _sequence;
  late int _maxLoops;

  @override
  void initState() {
    super.initState();
    _sequence = widget.initialSequence != null ? List.from(widget.initialSequence!) : [];
    _maxLoops = widget.initialLoops ?? 1;
  }

  bool _hasUnsavedChanges() {
    bool sequenceChanged = !listEquals(_sequence, widget.initialSequence ?? []);
    bool loopsChanged = _maxLoops != (widget.initialLoops ?? 1);
    return sequenceChanged || loopsChanged;
  }

  String _formatDuration(int totalSeconds) {
    int h = totalSeconds ~/ 3600;
    int m = (totalSeconds % 3600) ~/ 60;
    int s = totalSeconds % 60;
    if (h > 0) return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  void _moveUp(int index) {
    if (index > 0) {
      setState(() {
        final item = _sequence.removeAt(index);
        _sequence.insert(index - 1, item);
      });
    }
  }

  void _moveDown(int index) {
    if (index < _sequence.length - 1) {
      setState(() {
        final item = _sequence.removeAt(index);
        _sequence.insert(index + 1, item);
      });
    }
  }

  Future<void> _openTimePicker({int? targetIndex, int? initialSeconds}) async {
    final result = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: bgSecondary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20.r))),
      builder: (BuildContext builderContext) {
        return _TimePickerBottomSheet(
          initialSeconds: initialSeconds,
          isEditMode: targetIndex != null,
        );
      },
    );

    if (result != null && result > 0) {
      setState(() {
        if (targetIndex != null) {
          _sequence[targetIndex] = result;
        } else {
          _sequence.add(result);
        }
      });
    }
  }

  void _savePreset() {
    if (_sequence.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Minimal tambah 1 timer!', style: regularFont(14).copyWith(color: Colors.white)), backgroundColor: accentColor),
      );
      return;
    }

    if (widget.editIndex != null) {
      context.read<TimerProvider>().updatePreset(widget.editIndex!, _sequence, _maxLoops);
    } else {
      context.read<TimerProvider>().saveNewPreset(_sequence, _maxLoops);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    bool isEditing = widget.editIndex != null;

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;

        if (_hasUnsavedChanges()) {
          final confirm = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: bgSecondary,
              title: Text('Buang Perubahan?', style: semiBoldFont(18)),
              content: Text('Anda memiliki timer yang belum disimpan. Yakin ingin kembali?', style: regularFont(14).copyWith(color: textPrimary)),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Batal', style: regularFont(14).copyWith(color: textSecondary))),
                TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Buang', style: boldFont(14).copyWith(color: accentColor))),
              ],
            ),
          );
          if (confirm == true && context.mounted) {
            Navigator.pop(context);
          }
        } else {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: bgPrimary,
        appBar: AppBar(
          title: Text(isEditing ? 'Edit Timer' : 'Buat Timer Baru', style: semiBoldFont(20)),
          centerTitle: true,
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.all(20.w),
                child: Container(
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(color: bgSecondary, borderRadius: BorderRadius.circular(16.r)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Max Loops', style: mediumFont(16).copyWith(color: textSecondary)),
                      Row(
                        children: [
                          IconButton(
                            onPressed: () { if (_maxLoops > 1) setState(() => _maxLoops--); },
                            icon: Icon(Icons.remove_circle_outline, color: colorInactive, size: 24.sp),
                          ),
                          SizedBox(width: 40.w, child: Text('$_maxLoops', textAlign: TextAlign.center, style: boldFont(18))),
                          IconButton(
                            onPressed: () => setState(() => _maxLoops++),
                            icon: Icon(Icons.add_circle_outline, color: colorInactive, size: 24.sp),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              ),

              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: OutlinedButton.icon(
                  onPressed: () => _openTimePicker(), // Mode Create
                  icon: Icon(Icons.add_alarm, color: primaryColor, size: 24.sp),
                  label: Text('Tambah Durasi Timer', style: semiBoldFont(16).copyWith(color: primaryColor)),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                    side: const BorderSide(color: primaryColor),
                    minimumSize: Size(double.infinity, 50.h),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                  ),
                ),
              ),
              SizedBox(height: 10.h),

              Expanded(
                child: ReorderableListView.builder(
                  padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
                  itemCount: _sequence.length,
                  onReorder: (oldIndex, newIndex) {
                    setState(() {
                      if (newIndex > oldIndex) newIndex -= 1;
                      final item = _sequence.removeAt(oldIndex);
                      _sequence.insert(newIndex, item);
                    });
                  },
                  itemBuilder: (context, index) {
                    bool isFirst = index == 0;
                    bool isLast = index == _sequence.length - 1;

                    return Container(
                      key: ValueKey('item_$index\_${_sequence[index]}'),
                      margin: EdgeInsets.only(bottom: 12.h),
                      decoration: BoxDecoration(
                        color: bgSecondary,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: ListTile(
                        onTap: () => _openTimePicker(targetIndex: index, initialSeconds: _sequence[index]), // Tap to Edit
                        contentPadding: EdgeInsets.only(left: 16.w, right: 8.w),
                        leading: Container(
                          padding: EdgeInsets.all(8.w),
                          decoration: const BoxDecoration(color: bgPrimary, shape: BoxShape.circle),
                          child: Text('${index + 1}', style: boldFont(14).copyWith(color: primaryColor)),
                        ),
                        title: Text(_formatDuration(_sequence[index]), style: boldFont(18)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(Icons.arrow_upward,
                                  color: isFirst ? colorInactive.withOpacity(0.3) : textSecondary, size: 20.sp),
                              onPressed: isFirst ? null : () => _moveUp(index),
                            ),
                            IconButton(
                              icon: Icon(Icons.arrow_downward,
                                  color: isLast ? colorInactive.withOpacity(0.3) : textSecondary, size: 20.sp),
                              onPressed: isLast ? null : () => _moveDown(index),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: accentColor),
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    backgroundColor: bgSecondary,
                                    title: Text('Hapus Timer?', style: semiBoldFont(18)),
                                    content: Text('Durasi timer ini akan dihapus dari antrean.', style: regularFont(14).copyWith(color: textPrimary)),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Batal', style: regularFont(14).copyWith(color: textSecondary))),
                                      TextButton(
                                        onPressed: () {
                                          setState(() => _sequence.removeAt(index));
                                          Navigator.pop(ctx);
                                        },
                                        child: Text('Hapus', style: boldFont(14).copyWith(color: accentColor)),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            Icon(Icons.drag_handle, color: colorInactive, size: 24.sp),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              Container(
                padding: EdgeInsets.all(20.w),
                decoration: const BoxDecoration(color: bgSecondary),
                child: ElevatedButton(
                  onPressed: _savePreset,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    minimumSize: Size(double.infinity, 56.h),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
                  ),
                  child: Text('Simpan Preset', style: boldFont(16).copyWith(color: textPrimary)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// WIDGET KHUSUS: Roda Waktu
// ==========================================
class _TimePickerBottomSheet extends StatefulWidget {
  final int? initialSeconds;
  final bool isEditMode;

  const _TimePickerBottomSheet({this.initialSeconds, required this.isEditMode});

  @override
  State<_TimePickerBottomSheet> createState() => _TimePickerBottomSheetState();
}

class _TimePickerBottomSheetState extends State<_TimePickerBottomSheet> {
  late FixedExtentScrollController _hController;
  late FixedExtentScrollController _mController;
  late FixedExtentScrollController _sController;

  int _selH = 0;
  int _selM = 0;
  int _selS = 0;

  @override
  void initState() {
    super.initState();
    _selH = widget.initialSeconds != null ? widget.initialSeconds! ~/ 3600 : 0;
    _selM = widget.initialSeconds != null ? (widget.initialSeconds! % 3600) ~/ 60 : 0;
    _selS = widget.initialSeconds != null ? widget.initialSeconds! % 60 : 0;

    _hController = FixedExtentScrollController(initialItem: _selH);
    _mController = FixedExtentScrollController(initialItem: _selM);
    _sController = FixedExtentScrollController(initialItem: _selS);
  }

  @override
  void dispose() {
    _hController.dispose();
    _mController.dispose();
    _sController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      child: SizedBox(
        height: 350.h,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.all(16.w),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Batal', style: regularFont(16).copyWith(color: accentColor)),
                  ),
                  Text(widget.isEditMode ? 'Edit Waktu' : 'Pilih Waktu', style: semiBoldFont(18)),
                  TextButton(
                    onPressed: () {
                      int totalSec = (_selH * 3600) + (_selM * 60) + _selS;
                      Navigator.pop(context, totalSec);
                    },
                    child: Text('Simpan', style: regularFont(16).copyWith(color: primaryColor)),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Text('Jam', style: regularFont(14).copyWith(color: textSecondary)),
                Text('Menit', style: regularFont(14).copyWith(color: textSecondary)),
                Text('Detik', style: regularFont(14).copyWith(color: textSecondary)),
              ],
            ),
            Expanded(
              child: Row(
                children: [
                  _buildWheel(100, _hController, (val) => _selH = val),
                  Text(':', style: boldFont(24).copyWith(color: textSecondary)),
                  _buildWheel(60, _mController, (val) => _selM = val),
                  Text(':', style: boldFont(24).copyWith(color: textSecondary)),
                  _buildWheel(60, _sController, (val) => _selS = val),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWheel(int itemCount, ScrollController controller, ValueChanged<int> onChanged) {
    return Expanded(
      child: ListWheelScrollView.useDelegate(
        controller: controller,
        itemExtent: 50.h,
        physics: const FixedExtentScrollPhysics(),
        diameterRatio: 2.0,
        useMagnifier: true,
        magnification: 1.2,
        overAndUnderCenterOpacity: 0.3,
        onSelectedItemChanged: onChanged,
        childDelegate: ListWheelChildLoopingListDelegate(
          children: List.generate(itemCount, (index) {
            return Center(
              child: Text(
                index.toString().padLeft(2, '0'),
                style: boldFont(32).copyWith(color: textPrimary),
              ),
            );
          }),
        ),
      ),
    );
  }
}