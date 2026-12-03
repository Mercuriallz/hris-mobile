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
}
