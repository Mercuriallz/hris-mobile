import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hris_mobile/helper/dio_service.dart';
import 'package:hris_mobile/helper/push_routing.dart';

import '../helpers/test_env.dart';

void main() {
  setUp(() => setUpTestEnv());

  test('getInstance mengembalikan instance yang sama & baseUrl dari .env', () async {
    final a = await DioService.getInstance();
    final b = await DioService.getInstance();
    expect(identical(a, b), isTrue);
    expect(a.options.baseUrl, 'http://fake.invalid');
  });

  test('token disisipkan sebagai Bearer', () async {
    final api = await installFakeApi((_) => const FakeReply(200, {'ok': true}));
    final dio = await DioService.getInstance();
    await dio.get('/me');
    expect(api.requests.single.headers['Authorization'], 'Bearer test-token');
  });

  test('tanpa token → tidak ada header Authorization', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final api = await installFakeApi((_) => const FakeReply(200, {}));
    await (await DioService.getInstance()).get('/me');
    expect(api.requests.single.headers.containsKey('Authorization'), isFalse);
  });

  test('401 menghapus sesi dan memanggil onUnauthorized, tanpa melempar', () async {
    var called = 0;
    DioService.onUnauthorized = () => called++;
    addTearDown(() => DioService.onUnauthorized = null);
    await installFakeApi((_) => const FakeReply(401, {'message': 'Unauthorized'}));
    final res = await (await DioService.getInstance()).get('/me');
    expect(res.statusCode, 401);
    expect(called, 1);
    expect(await const FlutterSecureStorage().read(key: 'token'), isNull);
  });

  test('4xx tidak melempar (validateStatus < 500), 5xx melempar', () async {
    await installFakeApi((o) => FakeReply(o.path == '/a' ? 422 : 500, {'message': 'x'}));
    final dio = await DioService.getInstance();
    expect((await dio.get('/a')).statusCode, 422);
    await expectLater(dio.get('/b'), throwsA(anything));
  });

  group('refresh token', () {
    Future<void> seed({String? refresh = 'r1'}) async {
      FlutterSecureStorage.setMockInitialValues({
        'token': 'old-access',
        'refreshToken': 'r1',
        'deviceId': 'dev1',
      });
    }

    test('401 → tukar token → ulangi permintaan dengan token baru', () async {
      await seed();
      var meCalls = 0;
      final api = await installFakeApi((o) {
        if (o.path == '/auth/refresh') {
          return const FakeReply(200, {
            'data': {'accessToken': 'new-access', 'refreshToken': 'r2'},
          });
        }
        meCalls++;
        return o.headers['Authorization'] == 'Bearer new-access'
            ? const FakeReply(200, {'ok': true})
            : const FakeReply(401, {'message': 'expired'});
      });
      final res = await (await DioService.getInstance()).get('/me');
      expect(res.statusCode, 200);
      expect(meCalls, 2);
      expect(api.requests.where((r) => r.path == '/auth/refresh'), hasLength(1));
      const s = FlutterSecureStorage();
      expect(await s.read(key: 'token'), 'new-access');
      expect(await s.read(key: 'refreshToken'), 'r2');
    });

    test('beberapa 401 serentak hanya memicu satu penukaran', () async {
      await seed();
      final api = await installFakeApi((o) {
        if (o.path == '/auth/refresh') {
          return const FakeReply(200, {
            'data': {'accessToken': 'new-access', 'refreshToken': 'r2'},
          });
        }
        return o.headers['Authorization'] == 'Bearer new-access'
            ? const FakeReply(200, {'ok': true})
            : const FakeReply(401, {});
      });
      final dio = await DioService.getInstance();
      final r = await Future.wait([dio.get('/a'), dio.get('/b'), dio.get('/c')]);
      expect(r.map((e) => e.statusCode), everyElement(200));
      expect(api.requests.where((q) => q.path == '/auth/refresh'), hasLength(1));
    });

    test('refresh ditolak (401) → sesi dihapus dan ke login', () async {
      await seed();
      var called = 0;
      DioService.onUnauthorized = () => called++;
      addTearDown(() => DioService.onUnauthorized = null);
      await installFakeApi((_) => const FakeReply(401, {'message': 'x'}));
      final res = await (await DioService.getInstance()).get('/me');
      expect(res.statusCode, 401);
      expect(called, 1);
      const s = FlutterSecureStorage();
      expect(await s.read(key: 'token'), isNull);
      expect(await s.read(key: 'refreshToken'), isNull);
    });

    test('server error saat refresh → sesi dipertahankan, tanpa logout', () async {
      await seed();
      var called = 0;
      DioService.onUnauthorized = () => called++;
      addTearDown(() => DioService.onUnauthorized = null);
      await installFakeApi(
        (o) => o.path == '/auth/refresh'
            ? const FakeReply(500, {'message': 'boom'})
            : const FakeReply(401, {}),
      );
      await expectLater((await DioService.getInstance()).get('/me'), throwsA(anything));
      expect(called, 0);
      expect(await const FlutterSecureStorage().read(key: 'refreshToken'), 'r1');
    });

    test('401 dari /auth/signin tidak memicu refresh', () async {
      await seed();
      final api = await installFakeApi((_) => const FakeReply(401, {'message': 'salah'}));
      await (await DioService.getInstance()).post('/auth/signin', data: {});
      expect(api.requests.where((q) => q.path == '/auth/refresh'), isEmpty);
    });

    test('revokeSession memanggil /auth/logout dan tidak melempar', () async {
      await seed();
      final api = await installFakeApi((_) => const FakeReply(200, {}));
      await DioService.revokeSession();
      expect(api.requests.map((q) => q.path), contains('/auth/logout'));
    });
  });

  group('PushRouting (bagian publik yang bisa diuji)', () {
    test('consumeIfReady tanpa tujuan tertunda tidak melakukan apa-apa', () async {
      PushRouting.clear();
      await PushRouting.consumeIfReady();
    });
    // _targetOf privat dan hanya terjangkau lewat OneSignal click listener;
    // tidak bisa diuji tanpa mengubah lib/ (lihat saran di laporan).
  });
}
