import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../constant/theme/app_color.dart';
import '../constant/theme/app_text.dart';

/// Memilih foto lampiran dari galeri atau kamera.
///
/// Sama dengan pemilih lampiran di form cuti: galeri diizinkan karena
/// dokumen pendukung biasanya sudah ada di HP sebelum pengajuan dibuat.
/// Mengembalikan null kalau dibatalkan atau gagal (snackbar sudah ditampilkan).
Future<XFile?> pickAttachmentImage(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: AppColor.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Text('Tambah lampiran', style: AppText.h2),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text('Pilih dari galeri', style: AppText.body),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: Text('Ambil foto', style: AppText.body),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );

  if (source == null) return null;

  try {
    return await ImagePicker().pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 1600,
    );
  } catch (e) {
    debugPrint('Gagal memilih lampiran: $e');

    if (!context.mounted) return null;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Tidak bisa membuka galeri atau kamera. Periksa izinnya di '
          'pengaturan HP, lalu coba lagi.',
        ),
        backgroundColor: AppColor.danger,
        duration: const Duration(seconds: 5),
      ),
    );
    return null;
  }
}

/// Kolom lampiran opsional: tombol "Tambah lampiran", lalu nama berkas dan
/// tombol hapus setelah dipilih.
class OptionalAttachmentField extends StatelessWidget {
  final XFile? file;
  final bool enabled;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  const OptionalAttachmentField({
    super.key,
    required this.file,
    required this.enabled,
    required this.onPick,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    if (file == null) {
      return OutlinedButton.icon(
        onPressed: enabled ? onPick : null,
        icon: const Icon(Icons.attach_file, size: 20),
        label: const Text('Tambah lampiran (opsional)'),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.attach_file, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              p.basename(file!.path),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body,
            ),
          ),
          IconButton(
            tooltip: 'Hapus lampiran',
            onPressed: enabled ? onRemove : null,
            icon: Icon(Icons.delete_outline, color: AppColor.danger),
          ),
        ],
      ),
    );
  }
}
