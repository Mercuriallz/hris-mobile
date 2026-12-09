import 'session_events.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'storage.dart';

/// Satu Dio untuk seluruh aplikasi.
///
/// Token disisipkan lewat interceptor, bukan diteruskan sebagai parameter ke
/// setiap panggilan. Dengan begitu tidak ada satu pun tempat yang bisa lupa
/// mengirimkannya, dan penanganan token kedaluwarsa cukup ditulis sekali.
class DioService {
  static Dio? _dio;

  /// Dipanggil saat server menolak token. Diisi di main.dart supaya lapisan
  /// jaringan tidak perlu tahu apa pun tentang rute.
  static void Function()? onUnauthorized;

  /// Penukaran refresh token yang sedang berjalan. Dipakai bersama: refresh
  /// token diputar server tiap dipakai, jadi dua penukaran paralel akan saling
  /// mematikan. Request lain yang kena 401 ikut menunggu hasil yang sama.
  static Future<_RefreshResult>? _refreshing;

  /// Kunci di RequestOptions.extra untuk melewati logika refresh.
  static const _skipRefresh = 'skipAuthRefresh';
  static const _retried = 'authRetried';

  static Future<_RefreshResult> _refresh(Dio dio, SecureStorageService storage) {
    return _refreshing ??= _doRefresh(dio, storage).whenComplete(() {
      _refreshing = null;
    });
  }

  static Future<_RefreshResult> _doRefresh(
    Dio dio,
    SecureStorageService storage,
  ) async {
    final refresh = await storage.read('refreshToken');
    if (refresh == null || refresh.isEmpty) return _RefreshResult.rejected;

    try {
      final deviceId = await storage.read('deviceId');
      final res = await dio.post(
        '/auth/refresh',
        data: {
          'refreshToken': refresh,
          if (deviceId != null && deviceId.isNotEmpty) 'deviceId': deviceId,
        },
        options: Options(
          extra: {_skipRefresh: true},
          headers: {'Authorization': null},
        ),
      );
      final status = res.statusCode ?? 0;
      if (status == 200 || status == 201) {
        final data = (res.data is Map ? res.data['data'] : null) as Map?;
        final access = data?['accessToken'] as String?;
        final next = data?['refreshToken'] as String?;
        if (access != null && next != null) {
          await storage.write('token', access);
          await storage.write('refreshToken', next);
          return _RefreshResult.ok;
        }
        return _RefreshResult.failed;
      }
      // 401/4xx: server menolak refresh token (dicabut, kedaluwarsa, akun nonaktif).
      return status >= 400 && status < 500
          ? _RefreshResult.rejected
          : _RefreshResult.failed;
    } catch (_) {
      // Jaringan putus atau server 5xx: sesi belum tentu habis.
      return _RefreshResult.failed;
    }
  }

  /// Memberi tahu server bahwa sesi ini berakhir. Tidak pernah melempar.
  static Future<void> revokeSession() async {
    try {
      final storage = SecureStorageService();
      final refresh = await storage.read('refreshToken');
      if (refresh == null || refresh.isEmpty) return;
      final dio = await getInstance();
      await dio
          .post(
            '/auth/logout',
            data: {'refreshToken': refresh},
            options: Options(
              extra: {_skipRefresh: true},
              sendTimeout: const Duration(seconds: 5),
              receiveTimeout: const Duration(seconds: 5),
            ),
          )
          .timeout(const Duration(seconds: 6));
    } catch (_) {}
  }

  static Future<Dio> getInstance() async {
    if (_dio != null) return _dio!;

    final dio = Dio(
      BaseOptions(
        baseUrl: dotenv.env['API_BASE_URL'] ?? 'http://10.0.2.2:3001',
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        contentType: Headers.jsonContentType,

        validateStatus: (status) => status != null && status < 500,
      ),
    );

    final storage = SecureStorageService();

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await storage.read("token");
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          debugPrint('${options.method} ${options.path}');
          handler.next(options);
        },
        onResponse: (response, handler) async {
          final status = response.statusCode ?? 0;

          if (status == 401) {
            final req = response.requestOptions;
            // Panggilan refresh/logout menangani hasilnya sendiri; jangan
            // ikut mengeluarkan orang dari sini (nanti terhitung dua kali).
            if (req.extra[_skipRefresh] == true) {
              return handler.next(response);
            }
            final canRefresh = req.extra[_skipRefresh] != true &&
                req.extra[_retried] != true &&
                !req.path.startsWith('/auth/');
            final hasRefresh =
                (await storage.read('refreshToken'))?.isNotEmpty ?? false;

            if (canRefresh && hasRefresh) {
              final result = await _refresh(dio, storage);

              if (result == _RefreshResult.ok) {
                // Ulangi permintaan semula dengan token baru.
                try {
                  final token = await storage.read('token');
                  req.extra[_retried] = true;
                  req.headers['Authorization'] = 'Bearer $token';
                  return handler.resolve(await dio.fetch(req));
                } on DioException catch (e) {
                  return handler.reject(e);
                }
              }

              if (result == _RefreshResult.failed) {
                // Sinyal buruk bukan alasan mengeluarkan orang. Sesi tetap,
                // permintaan ini saja yang gagal.
                return handler.reject(
                  DioException(
                    requestOptions: req,
                    type: DioExceptionType.connectionError,
                    message: 'Gagal memperbarui sesi. Periksa koneksi.',
                  ),
                );
              }
            }

            await storage.clearSession();
            SessionEvents.notifyCleared();
            onUnauthorized?.call();
          }

          handler.next(response);
        },
        onError: (e, handler) {
          debugPrint('${e.requestOptions.path} gagal: ${e.message}');
          handler.next(e);
        },
      ),
    );

    _dio = dio;
    return dio;
  }
}

enum _RefreshResult { ok, rejected, failed }
