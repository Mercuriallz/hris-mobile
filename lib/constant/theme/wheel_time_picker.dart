import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_color.dart';
import 'app_text.dart';

const _formatKey = 'time_format_24h';

/// Pemilih jam bergaya roda gulir, tanpa input keyboard.
///
/// Pengganti `showTimePicker` di seluruh aplikasi. Formatnya bisa dipilih di
/// dalam lembar (12 jam dengan AM/PM, atau 24 jam) dan pilihannya diingat.
/// Mengembalikan null kalau dibatalkan.
Future<TimeOfDay?> showWheelTimePicker(
  BuildContext context, {
  required TimeOfDay initialTime,
  String title = 'Pilih jam',
}) async {
  final prefs = await SharedPreferences.getInstance();
  if (!context.mounted) return null;
  final is24 = prefs.getBool(_formatKey) ?? true;

  return showModalBottomSheet<TimeOfDay>(
    context: context,
    // Tanpa ini tinggi lembar dibatasi 9/16 layar dan isinya meluap di HP kecil.
    isScrollControlled: true,
    backgroundColor: AppColor.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _WheelTimeSheet(
      initial: initialTime,
      title: title,
      is24: is24,
      onFormatChanged: (v) => prefs.setBool(_formatKey, v),
    ),
  );
}

class _WheelTimeSheet extends StatefulWidget {
  final TimeOfDay initial;
  final String title;
  final bool is24;
  final ValueChanged<bool> onFormatChanged;

  const _WheelTimeSheet({
    required this.initial,
    required this.title,
    required this.is24,
    required this.onFormatChanged,
  });

  @override
  State<_WheelTimeSheet> createState() => _WheelTimeSheetState();
}

class _WheelTimeSheetState extends State<_WheelTimeSheet> {
  static const _itemExtent = 46.0;

  /// Sumber kebenaran selalu jam 24 (0-23); format 12 jam hanya tampilan.
  late int _hour = widget.initial.hour;
  late int _minute = widget.initial.minute;
  late bool _is24 = widget.is24;

  // Dibuat ulang tiap format berganti (lihat _setFormat).
  late FixedExtentScrollController _hourCtrl;
  late FixedExtentScrollController _minuteCtrl;
  late FixedExtentScrollController _periodCtrl;

  /// Menambah kunci supaya roda dibangun ulang dengan posisi awal yang baru.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _makeControllers();
  }

  void _makeControllers() {
    _hourCtrl = FixedExtentScrollController(initialItem: _hourIndex);
    _minuteCtrl = FixedExtentScrollController(initialItem: _minute);
    _periodCtrl = FixedExtentScrollController(initialItem: _hour >= 12 ? 1 : 0);
  }

  void _disposeControllers() {
    _hourCtrl.dispose();
    _minuteCtrl.dispose();
    _periodCtrl.dispose();
  }

  /// Indeks roda jam: 0-23 untuk 24 jam, 0-11 untuk 12 jam (tampil 12,1,...,11).
  int get _hourIndex => _is24 ? _hour : _hour % 12;

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _setFormat(bool is24) {
    if (is24 == _is24) return;
    HapticFeedback.selectionClick();
    final old = (_hourCtrl, _minuteCtrl, _periodCtrl);
    setState(() {
      _is24 = is24;
      _generation++;
      _makeControllers();
    });
    // Dibuang setelah frame: roda lama masih terpasang sampai frame ini selesai.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      old.$1.dispose();
      old.$2.dispose();
      old.$3.dispose();
    });
    widget.onFormatChanged(is24);
  }

  Widget _wheel({
    required FixedExtentScrollController controller,
    required List<String> labels,
    required int selected,
    required ValueChanged<int> onChanged,
    bool looping = true,
  }) {
    return Expanded(
      child: CupertinoPicker(
        scrollController: controller,
        itemExtent: _itemExtent,
        looping: looping,
        magnification: 1.05,
        squeeze: 1.1,
        useMagnifier: true,
        selectionOverlay: const SizedBox.shrink(),
        onSelectedItemChanged: (i) {
          HapticFeedback.selectionClick();
          onChanged(i);
        },
        children: [
          for (var i = 0; i < labels.length; i++)
            Center(
              child: Text(
                labels[i],
                style: AppText.display.copyWith(
                  fontSize: 26,
                  fontWeight: i == selected ? FontWeight.w700 : FontWeight.w400,
                  color: i == selected ? AppColor.textPrimary : AppColor.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _two(int i) => i.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final isPm = _hour >= 12;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _RoundButton(
                  icon: Icons.close_rounded,
                  background: AppColor.background,
                  foreground: AppColor.textPrimary,
                  tooltip: 'Batal',
                  onTap: () => Navigator.pop(context),
                ),
                Expanded(
                  child: Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: AppText.h2,
                  ),
                ),
                _RoundButton(
                  icon: Icons.check_rounded,
                  background: AppColor.primary,
                  foreground: Colors.white,
                  tooltip: 'Pilih',
                  onTap: () => Navigator.pop(
                    context,
                    TimeOfDay(hour: _hour, minute: _minute),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _FormatToggle(is24: _is24, onChanged: _setFormat),
            const SizedBox(height: 8),
            SizedBox(
              height: _itemExtent * 5,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Pita penanda baris terpilih.
                  Container(
                    height: _itemExtent,
                    decoration: BoxDecoration(
                      color: AppColor.background,
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  Row(
                    key: ValueKey(_generation),
                    children: [
                      if (_is24)
                        _wheel(
                          controller: _hourCtrl,
                          labels: [for (var i = 0; i < 24; i++) _two(i)],
                          selected: _hour,
                          onChanged: (i) => setState(() => _hour = i),
                        )
                      else
                        _wheel(
                          controller: _hourCtrl,
                          labels: ['12', for (var i = 1; i < 12; i++) _two(i)],
                          selected: _hour % 12,
                          onChanged: (i) => setState(
                            () => _hour = i + (isPm ? 12 : 0),
                          ),
                        ),
                      Text(':', style: AppText.display.copyWith(fontSize: 26)),
                      _wheel(
                        controller: _minuteCtrl,
                        labels: [for (var i = 0; i < 60; i++) _two(i)],
                        selected: _minute,
                        onChanged: (i) => setState(() => _minute = i),
                      ),
                      if (!_is24)
                        _wheel(
                          controller: _periodCtrl,
                          labels: const ['AM', 'PM'],
                          selected: isPm ? 1 : 0,
                          looping: false,
                          onChanged: (i) => setState(
                            () => _hour = (_hour % 12) + (i == 1 ? 12 : 0),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pilihan format jam: 12 jam (AM/PM) atau 24 jam.
class _FormatToggle extends StatelessWidget {
  final bool is24;
  final ValueChanged<bool> onChanged;

  const _FormatToggle({required this.is24, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget segment(String label, bool value) {
      final active = is24 == value;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: active ? AppColor.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: active ? Border.all(color: AppColor.border) : null,
            ),
            child: Text(
              label,
              style: AppText.bodyStrong.copyWith(
                color: active ? AppColor.primary : AppColor.textSecondary,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(children: [segment('12 jam', false), segment('24 jam', true)]),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final Color background;
  final Color foreground;
  final String tooltip;
  final VoidCallback onTap;

  const _RoundButton({
    required this.icon,
    required this.background,
    required this.foreground,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, color: foreground, size: 24),
          ),
        ),
      ),
    );
  }
}
