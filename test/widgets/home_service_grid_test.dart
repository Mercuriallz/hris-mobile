import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hris_mobile/constant/theme/app_color.dart';
import 'package:hris_mobile/features/attendance/presentation/home_widgets.dart';

import '../helpers/test_env.dart';

/// Kartu layanan di Home: tidak boleh overflow di layar sempit dengan teks
/// besar, di mode terang maupun gelap, dan ketukan memanggil aksinya.
void main() {
  setUpAll(() async {
    await setUpTestEnv();
    await loadApproximateFonts();
  });

  List<HomeService> services(List<String> taps) => [
        for (final t in [
          'Riwayat Absensi',
          'Tukar Shift',
          'Pengajuan Koreksi',
          'Lembur',
          'Daily Timesheet',
        ])
          HomeService(
            icon: Icons.history_rounded,
            title: t,
            subtitle: t == 'Daily Timesheet'
                ? 'Catat pekerjaan harian, lihat tim, dan ekspor laporan'
                : 'Rekap kehadiran dan koreksi',
            accent: AppColor.primary,
            accentSurface: AppColor.primarySurface,
            badge: t == 'Pengajuan Koreksi' ? 120 : 0,
            onTap: () => taps.add(t),
          ),
      ];

  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('tanpa overflow, teks 130%, $brightness', (tester) async {
      AppColor.use(brightness);
      addTearDown(() => AppColor.use(Brightness.light));
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final taps = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(360, 640), textScaler: TextScaler.linear(1.3)),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: HomeServiceGrid(services: services(taps)),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('99+'), findsOneWidget);

      await tester.tap(find.text('Lembur'));
      await tester.pump();
      expect(taps, ['Lembur']);
    });
  }

  testWidgets('mode ringkas: tiga kolom, tanpa overflow, tab bisa diganti', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final taps = <String>[];
    var tab = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(360, 640), textScaler: TextScaler.linear(1.3)),
          child: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    HomeSegmented(
                      labels: const ['Layanan', 'Ringkasan', 'Jadwal'],
                      selected: tab,
                      dots: const {1},
                      onChanged: (i) => setState(() => tab = i),
                    ),
                    const SizedBox(height: 12),
                    HomeServiceGrid(compact: true, services: services(taps)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Ringkasan'));
    await tester.pumpAndSettle();
    expect(tab, 1);

    await tester.tap(find.text('Lembur'));
    await tester.pump();
    expect(taps, ['Lembur']);
  });

  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('donat kehadiran tampil tanpa overflow, $brightness', (tester) async {
      AppColor.use(brightness);
      addTearDown(() => AppColor.use(Brightness.light));
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(360, 640), textScaler: TextScaler.linear(1.3)),
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: AttendanceDonut(
                  total: 22,
                  centerValue: '82%',
                  centerLabel: 'Hadir',
                  slices: [
                    DonutSlice('Tepat waktu', 10, AppColor.success),
                    DonutSlice('Terlambat', 3, AppColor.warning),
                    DonutSlice('Belum lengkap', 1, AppColor.info),
                    DonutSlice('Cuti', 2, AppColor.primary),
                    DonutSlice('Alpa', 1, AppColor.danger),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('82%'), findsOneWidget);
    });
  }
}
