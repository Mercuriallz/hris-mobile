import 'package:flutter_test/flutter_test.dart';
import 'package:hris_mobile/features/approval/model/approval_detail_model.dart';
import 'package:hris_mobile/features/attendance_request/model/create_attendance_request_model.dart';
import 'package:hris_mobile/features/leave/model/leave_model.dart';

LeaveTypeData _type(String code, String category) =>
    LeaveTypeData(id: code, code: code, name: code, category: category);

void main() {
  group('Izin pulang cepat dan lampiran', () {
    test('early_leave punya label dan dihitung sebagai izin tanpa jam', () {
      expect(AttendanceRequestTypes.earlyLeave, 'early_leave');
      expect(AttendanceRequestTypes.labels['early_leave'], 'Izin pulang cepat');
      expect(AttendanceRequestTypes.isPermit('early_leave'), isTrue);
      expect(AttendanceRequestTypes.isPermit('late_arrival'), isTrue);
      expect(AttendanceRequestTypes.isPermit('wfh'), isFalse);
    });

    test('toJson menyertakan type early_leave dan attachmentFileId', () {
      final j = const CreateAttendanceRequestModel(
        employeeShiftId: 's1',
        type: AttendanceRequestTypes.earlyLeave,
        reason: ' sakit ',
        selfieFileId: 'f1',
        attachmentFileId: 'a1',
      ).toJson();

      expect(j['type'], 'early_leave');
      expect(j['attachmentFileId'], 'a1');
      expect(j['reason'], 'sakit');
    });

    test('toJson tidak mengirim attachmentFileId kalau kosong', () {
      final j = const CreateAttendanceRequestModel(
        employeeShiftId: 's1',
        type: AttendanceRequestTypes.lateArrival,
        reason: 'macet',
        selfieFileId: 'f1',
      ).toJson();

      expect(j.containsKey('attachmentFileId'), isFalse);
    });

    test('ApprovalDetail membaca attachmentUrl dan attachmentName', () {
      final d = ApprovalDetail.fromJson({
        'title': 't',
        'attachmentUrl': 'https://x/y.pdf',
        'attachmentName': 'y.pdf',
      });
      expect(d.attachmentUrl, 'https://x/y.pdf');
      expect(d.attachmentName, 'y.pdf');
      expect(ApprovalDetail.fromJson({}).attachmentUrl, isNull);
    });
  });

  group('Filter jenis cuti saat jatah tahunan habis', () {
    final types = [
      _type('AL', 'annual'),
      _type('SICK', 'sick'),
      _type('WED', 'special'),
      _type('UNP', 'unpaid'),
    ];

    test('saldo 0 atau negatif menyembunyikan jenis annual saja', () {
      for (final remaining in [0.0, -1.0]) {
        final result = selectableLeaveTypes(types, remaining);
        expect(result.map((t) => t.code), ['SICK', 'WED', 'UNP']);
      }
    });

    test('saldo positif atau tidak diketahui menampilkan semua jenis', () {
      expect(selectableLeaveTypes(types, 0.5), hasLength(4));
      expect(selectableLeaveTypes(types, null), hasLength(4));
    });

    test('isAnnualQuotaExhausted', () {
      expect(isAnnualQuotaExhausted(0), isTrue);
      expect(isAnnualQuotaExhausted(3), isFalse);
      expect(isAnnualQuotaExhausted(null), isFalse);
    });
  });
}
