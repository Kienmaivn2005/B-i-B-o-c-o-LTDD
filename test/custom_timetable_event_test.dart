import 'package:flutter_test/flutter_test.dart';
import 'package:uniplan_ai/services/ttn_database.dart';
import 'package:uniplan_ai/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TTNDatabase Custom Timetable Event Tests', () {
    const testMsv = '23103035';

    test('addCustomTimetableEvent persists and shows in getStudentTimetableRows for current week', () async {
      final customEvent = {
        'id': 'test_event_1',
        'khid': 'test_event_1',
        'name': 'Học bù Trí tuệ nhân tạo (4)',
        'rawTitle': 'Học bù Trí tuệ nhân tạo',
        'day': 4, // Thứ 4
        'session': 'Sáng',
        'period': '1-4',
        'room': 'Phòng 6.11',
        'lecturer': 'TS. Nguyễn Văn A',
        'activeWeeks': [15, 16],
        'isCustom': true,
      };

      TTNDatabase.addCustomTimetableEvent(testMsv, customEvent);

      // Verify in week 16 (current week)
      final rowsW16 = TTNDatabase.getStudentTimetableRows(testMsv, null, null, 16);
      expect(rowsW16.any((r) => r['rawTitle'] == 'Học bù Trí tuệ nhân tạo'), isTrue);
      final addedRowW16 = rowsW16.firstWhere((r) => r['rawTitle'] == 'Học bù Trí tuệ nhân tạo');
      expect(addedRowW16['day'], 4);
      expect(addedRowW16['session'], 'Sáng');
      expect(addedRowW16['period'], '1-4');

      // Verify in week 15
      final rowsW15 = TTNDatabase.getStudentTimetableRows(testMsv, null, null, 15);
      expect(rowsW15.any((r) => r['rawTitle'] == 'Học bù Trí tuệ nhân tạo'), isTrue);

      // Verify in week 10 (not in activeWeeks [15, 16])
      final rowsW10 = TTNDatabase.getStudentTimetableRows(testMsv, null, null, 10);
      expect(rowsW10.any((r) => r['rawTitle'] == 'Học bù Trí tuệ nhân tạo'), isFalse);
    });

    test('parseScheduleStringToSlot correctly parses various Vietnamese schedule strings', () {
      final slot1 = TTNDatabase.parseScheduleStringToSlot(
        'Lập trình Flutter',
        'Thứ 2 (Tiết 1-4)',
        room: 'Lab 5',
        lecturer: 'TS. Giảng Viên',
        courseCode: 'KC215099',
      );
      expect(slot1, isNotNull);
      expect(slot1!['day'], 2);
      expect(slot1['session'], 'Sáng');
      expect(slot1['period'], '1-4');
      expect(slot1['name'], 'Lập trình Flutter (4)');
      expect(slot1['room'], 'Lab 5');

      final slot2 = TTNDatabase.parseScheduleStringToSlot(
        'Quản trị mạng',
        'Thứ 5 (Tiết 7-9)',
      );
      expect(slot2, isNotNull);
      expect(slot2!['day'], 5);
      expect(slot2['session'], 'Chiều');
      expect(slot2['period'], '7-9');

      final slot3 = TTNDatabase.parseScheduleStringToSlot(
        'Chuyên đề AI',
        'Chủ Nhật (Tiết 1-4)',
      );
      expect(slot3, isNotNull);
      expect(slot3!['day'], 8); // CN is 8
      expect(slot3['session'], 'Sáng');
    });

    test('deleteCustomTimetableEvent removes event from timetable', () {
      final evt = {
        'id': 'to_delete_1',
        'name': 'Sự kiện tạm (2)',
        'rawTitle': 'Sự kiện tạm',
        'day': 3,
        'session': 'Chiều',
        'period': '7-8',
        'activeWeeks': [16],
      };
      TTNDatabase.addCustomTimetableEvent(testMsv, evt);

      var rows = TTNDatabase.getStudentTimetableRows(testMsv, null, null, 16);
      expect(rows.any((r) => r['rawTitle'] == 'Sự kiện tạm'), isTrue);

      TTNDatabase.deleteCustomTimetableEvent(testMsv, 'to_delete_1');
      rows = TTNDatabase.getStudentTimetableRows(testMsv, null, null, 16);
      expect(rows.any((r) => r['rawTitle'] == 'Sự kiện tạm'), isFalse);
    });

    test('updateCustomTimetableEvent preserves week 18 visibility and moves to updated day/session', () {
      final evt = {
        'id': 'custom_w18_edit',
        'khid': 'custom_w18_edit',
        'name': 'Ôn tập CSDL (2)',
        'rawTitle': 'Ôn tập CSDL',
        'day': 3,
        'session': 'Sáng',
        'period': '1-2',
        'room': '6.11',
        'lecturer': 'ThS. A',
        'activeWeeks': [18],
        'isCustom': true,
      };
      TTNDatabase.addCustomTimetableEvent(testMsv, evt);

      // Sửa bằng altKey giống _showEditLessonDialog (chuyển sang Thứ 5 Chiều, phòng 7.3.18)
      TTNDatabase.updateCustomTimetableEvent(testMsv, '3_Sáng_Ôn tập CSDL', {
        'name': 'Ôn tập CSDL Nâng cao (3)',
        'rawTitle': 'Ôn tập CSDL Nâng cao',
        'day': 5,
        'session': 'Chiều',
        'period': '7-9',
        'room': '7.3.18',
        'lecturer': 'ThS. B',
      });

      final rowsW18 = TTNDatabase.getStudentTimetableRows(testMsv, null, null, 18);
      final edited = rowsW18.where((r) => r['rawTitle'] == 'Ôn tập CSDL Nâng cao').toList();
      expect(edited.length, 1);
      expect(edited.first['day'], 5);
      expect(edited.first['session'], 'Chiều');
      expect(edited.first['period'], '7-9');
      expect(edited.first['room'], '7.3.18');
      expect(rowsW18.any((r) => r['rawTitle'] == 'Ôn tập CSDL'), isFalse);

      // Xóa bằng altKey mới
      TTNDatabase.deleteCustomTimetableEvent(testMsv, '5_Chiều_Ôn tập CSDL Nâng cao');
      final rowsAfterDelete = TTNDatabase.getStudentTimetableRows(testMsv, null, null, 18);
      expect(rowsAfterDelete.any((r) => r['rawTitle'] == 'Ôn tập CSDL Nâng cao'), isFalse);
    });
  });
}
