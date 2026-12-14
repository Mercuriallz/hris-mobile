import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Memperkecil foto scan wajah untuk diunggah sebagai bukti absen.
///
/// Foto kamera bisa 2–4 MB, terlalu berat untuk jaringan seluler di depan
/// pintu. Untuk HR cukup untuk mengenali wajah: lebar 480 px, JPEG kualitas
/// 70, sekitar 30 KB. Hasilnya berkas sementara baru; foto aslinya tidak
/// disentuh. Mengembalikan null kalau gagal — foto tidak boleh menggagalkan
/// absen.
Future<String?> compressSelfie(String sourcePath) async {
  try {
    final bytes = await compute(_compress, await File(sourcePath).readAsBytes());
    if (bytes == null) return null;

    final out = File(
      '${Directory.systemTemp.path}/selfie_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    await out.writeAsBytes(bytes, flush: true);
    return out.path;
  } catch (_) {
    return null;
  }
}

Uint8List? _compress(Uint8List input) {
  final decoded = img.decodeImage(input);
  if (decoded == null) return null;

  final upright = img.bakeOrientation(decoded);
  final small = upright.width > 480
      ? img.copyResize(upright, width: 480, interpolation: img.Interpolation.linear)
      : upright;

  return Uint8List.fromList(img.encodeJpg(small, quality: 70));
}
