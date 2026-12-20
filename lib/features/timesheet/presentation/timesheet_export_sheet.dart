import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';

import '../../../constant/theme/app_color.dart';
import '../../../constant/theme/app_text.dart';
import '../repository/timesheet_repository.dart';

const _xlsxMime =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

/// Pilih periode, lalu unduh laporan Excel aktivitas sendiri.
///
/// Isi dan kolomnya sama dengan "Download Rincian" di dashboard web.
Future<void> showTimesheetExportSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColor.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => const _ExportSheet(),
  );
}

class _ExportSheet extends StatefulWidget {
  const _ExportSheet();

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  static final _iso = DateFormat('yyyy-MM-dd');
  static final _pretty = DateFormat('d MMM yyyy', 'id_ID');

  bool _busy = false;
  bool _portal = false;
  String? _error;

  Future<void> _run(DateTime from, DateTime to) async {
    setState(() {
      _busy = true;
      _error = null;
    });

    final result = await TimesheetRepository().exportMine(
      from: _iso.format(from),
      to: _iso.format(to),
      portal: _portal,
    );
    if (!mounted) return;

    await result.fold(
      (message) async => setState(() {
        _busy = false;
        _error = message;
      }),
      (path) async {
        final opened = await OpenFilex.open(path, type: _xlsxMime);
        if (!mounted) return;
        if (opened.type == ResultType.done) {
          Navigator.pop(context);
        } else {
          setState(() {
            _busy = false;
            _error = opened.type == ResultType.noAppToOpen
                ? 'Laporan sudah diunduh, tetapi tidak ada aplikasi untuk membuka berkas Excel. Pasang Google Sheets atau Microsoft Excel.'
                : 'Laporan sudah diunduh, tetapi gagal dibuka (${opened.message}).';
          });
        }
      },
    );
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: now,
      initialDateRange: DateTimeRange(
        start: DateTime(now.year, now.month, 1),
        end: now,
      ),
      locale: const Locale('id', 'ID'),
    );
    if (picked != null) await _run(picked.start, picked.end);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monthStart = DateTime(now.year, now.month, 1);
    final lastMonthStart = DateTime(now.year, now.month - 1, 1);
    final lastMonthEnd = DateTime(now.year, now.month, 0);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColor.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Ekspor Timesheet', style: AppText.h2),
            const SizedBox(height: 4),
            Text(
              'Laporan Excel seluruh aktivitas Anda pada periode yang dipilih, '
              'dengan format yang sama seperti Download Rincian di dashboard.',
              style: AppText.caption,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _portal,
              onChanged: _busy ? null : (v) => setState(() => _portal = v),
              title: Text('Format portal activity', style: AppText.body),
              subtitle: Text(
                'Kolom sama dengan template impor portal. Tidak ada kolom '
                'tanggal: impor per hari, di portal.',
                style: AppText.caption,
              ),
            ),
            const SizedBox(height: 8),
            if (_busy)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              _Option(
                icon: Icons.calendar_month_outlined,
                title: 'Bulan ini',
                subtitle:
                    '${_pretty.format(monthStart)} – ${_pretty.format(today)}',
                onTap: () => _run(monthStart, today),
              ),
              _Option(
                icon: Icons.history_toggle_off_outlined,
                title: 'Bulan lalu',
                subtitle:
                    '${_pretty.format(lastMonthStart)} – ${_pretty.format(lastMonthEnd)}',
                onTap: () => _run(lastMonthStart, lastMonthEnd),
              ),
              _Option(
                icon: Icons.date_range_outlined,
                title: '30 hari terakhir',
                subtitle:
                    '${_pretty.format(today.subtract(const Duration(days: 29)))} – ${_pretty.format(today)}',
                onTap: () =>
                    _run(today.subtract(const Duration(days: 29)), today),
              ),
              _Option(
                icon: Icons.edit_calendar_outlined,
                title: 'Pilih tanggal sendiri',
                subtitle: 'Tentukan tanggal awal dan akhir',
                onTap: _pickRange,
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColor.dangerSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _error!,
                  style: AppText.caption.copyWith(color: AppColor.danger),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _Option({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColor.primarySurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: AppColor.primary),
      ),
      title: Text(title, style: AppText.bodyStrong),
      subtitle: Text(subtitle, style: AppText.caption),
      trailing: Icon(
        Icons.download_rounded,
        size: 20,
        color: AppColor.textDisabled,
      ),
    );
  }
}
