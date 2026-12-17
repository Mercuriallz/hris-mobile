import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../constant/theme/app_color.dart';
import '../constant/theme/app_text.dart';

/// Batas ukuran lampiran; sama dengan batas di server (5 MB).
const int kMaxAttachmentBytes = 5 * 1024 * 1024;

/// Pilihan sumber lampiran: foto dari galeri/kamera, atau berkas PDF.
enum _AttachmentSource { gallery, camera, pdf }

/// Memilih lampiran: foto dari galeri atau kamera, atau berkas PDF.
///
/// Sama dengan pemilih lampiran di form cuti: galeri diizinkan karena
/// dokumen pendukung biasanya sudah ada di HP sebelum pengajuan dibuat.
/// Mengembalikan null kalau dibatalkan atau gagal (snackbar sudah ditampilkan).
Future<XFile?> pickAttachmentImage(BuildContext context) async {
  final source = await showModalBottomSheet<_AttachmentSource>(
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
            onTap: () => Navigator.pop(context, _AttachmentSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: Text('Ambil foto', style: AppText.body),
            onTap: () => Navigator.pop(context, _AttachmentSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: Text('Pilih berkas PDF', style: AppText.body),
            onTap: () => Navigator.pop(context, _AttachmentSource.pdf),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );

  if (source == null || !context.mounted) return null;

  try {
    if (source == _AttachmentSource.pdf) {
      return await _pickPdf(context);
    }

    return await ImagePicker().pickImage(
      source: source == _AttachmentSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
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

Future<XFile?> _pickPdf(BuildContext context) async {
  final result = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['pdf'],
    withData: false,
  );

  final path = result?.files.single.path;
  if (path == null) return null;

  final file = XFile(path);

  // Foto diperkecil otomatis, PDF tidak; tolak di sini daripada menunggu
  // unggahan ditolak server.
  if (await file.length() > kMaxAttachmentBytes) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Ukuran PDF maksimal 5 MB. Pilih berkas yang lebih kecil.'),
          backgroundColor: AppColor.danger,
          duration: const Duration(seconds: 5),
        ),
      );
    }
    return null;
  }

  return file;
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
