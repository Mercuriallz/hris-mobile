/// Jenis pengajuan koreksi absensi.
///
/// Nilainya harus persis sama dengan enum AttendanceRequestType di backend —
/// `@IsEnum` akan menolak apa pun yang berbeda, termasuk beda huruf besar.
class AttendanceRequestTypes {
  static const forgotClockIn = 'forgot_clock_in';
  static const forgotClockOut = 'forgot_clock_out';
  static const wfh = 'wfh';
  static const businessTrip = 'business_trip';
  static const lateArrival = 'late_arrival';
  static const earlyLeave = 'early_leave';

  static const labels = {
    forgotClockIn: 'Lupa clock in',
    forgotClockOut: 'Lupa clock out',
    wfh: 'Kerja dari rumah',
    businessTrip: 'Dinas luar kota',
    lateArrival: 'Izin datang terlambat',
    earlyLeave: 'Izin pulang cepat',
  };

  static const descriptions = {
    forgotClockIn:
        'Anda bekerja tapi tidak sempat absen masuk lewat aplikasi.',
    forgotClockOut:
        'Anda sudah absen masuk tapi lupa absen pulang.',
    wfh: 'Anda bekerja dari rumah, jadi tidak bisa absen di radius kantor.',
    businessTrip:
        'Anda bertugas di luar kota, jadi tidak bisa absen di radius kantor.',
    lateArrival:
        'Anda datang terlambat dengan izin. Kalau disetujui, keterlambatan di shift ini dihitung 0 menit.',
    earlyLeave:
        'Anda pulang lebih awal dengan izin. Cukup isi alasan dan swafoto, tidak perlu mengisi jam.',
  };

  /// Jenis yang tidak mengusulkan jam: cukup alasan, swafoto, dan lampiran.
  static bool isPermit(String? type) => type == lateArrival || type == earlyLeave;
}

class CreateAttendanceRequestModel {
  final String employeeShiftId;
  final String type;

  
  final String? proposedClockInAt;

  final String? proposedClockOutAt;

  final String reason;

  final String selfieFileId;

  /// Lampiran opsional (id berkas kategori request_attachment).
  final String? attachmentFileId;

  final String? photoTakenAt;
  final double? latitude;
  final double? longitude;

  const CreateAttendanceRequestModel({
    required this.employeeShiftId,
    required this.type,
    this.proposedClockInAt,
    this.proposedClockOutAt,
    required this.reason,
    required this.selfieFileId,
    this.attachmentFileId,
    this.photoTakenAt,
    this.latitude,
    this.longitude,
  });

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      "employeeShiftId": employeeShiftId,
      "type": type,
      "reason": reason.trim(),
      "selfieFileId": selfieFileId,
    };

    if (proposedClockInAt != null) {
      data["proposedClockInAt"] = proposedClockInAt;
    }
    if (proposedClockOutAt != null) {
      data["proposedClockOutAt"] = proposedClockOutAt;
    }
    if (attachmentFileId != null) data["attachmentFileId"] = attachmentFileId;
    if (photoTakenAt != null) data["photoTakenAt"] = photoTakenAt;
    if (latitude != null) data["latitude"] = latitude;
    if (longitude != null) data["longitude"] = longitude;

    return data;
  }
}