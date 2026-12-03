import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hris_mobile/constant/theme/app_color.dart';
import 'package:hris_mobile/constant/theme/wheel_time_picker.dart';

import '../helpers/test_env.dart';

void main() {
  setUpAll(() async {
    await setUpTestEnv();
    await loadApproximateFonts();
  });

  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('mengembalikan jam awal, dan jam hasil gulir, $brightness', (tester) async {
      AppColor.use(brightness);
      addTearDown(() => AppColor.use(Brightness.light));
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      TimeOfDay? result;
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => result = await showWheelTimePicker(
                context,
                initialTime: const TimeOfDay(hour: 14, minute: 34),
                title: 'Jam mulai',
              ),
              child: const Text('buka'),
            ),
          ),
        ),
      ));

      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
      expect(find.text('Jam mulai'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      await tester.tap(find.byIcon(Icons.check_rounded));
      await tester.pumpAndSettle();
      expect(result, const TimeOfDay(hour: 14, minute: 34));

      // Gulir roda jam ke atas satu baris (46 px): 14 -> 15.
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
      await tester.drag(find.text('14').first, const Offset(0, -46));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.check_rounded));
      await tester.pumpAndSettle();
      expect(result?.hour, 15);
      expect(result?.minute, 34);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('format 12 jam: AM/PM, hasil tetap jam 24, dan pilihan diingat', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    TimeOfDay? result;
    Future<void> open() async {
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => result = await showWheelTimePicker(
              context,
              initialTime: const TimeOfDay(hour: 14, minute: 34),
            ),
            child: const Text('buka'),
          ),
        ),
      ),
    ));

    await open();
    expect(find.text('AM'), findsNothing);
    await tester.tap(find.text('12 jam'));
    await tester.pumpAndSettle();
    // 14:34 tampil 02:34 PM
    expect(find.text('PM'), findsWidgets);
    await tester.tap(find.byIcon(Icons.check_rounded));
    await tester.pumpAndSettle();
    expect(result, const TimeOfDay(hour: 14, minute: 34));

    // Dibuka lagi: pilihan 12 jam diingat. Ganti ke AM -> 02:34.
    await open();
    expect(find.text('PM'), findsWidgets);
    await tester.tap(find.text('AM'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.check_rounded));
    await tester.pumpAndSettle();
    expect(result, const TimeOfDay(hour: 2, minute: 34));
    expect(tester.takeException(), isNull);
  });
}
