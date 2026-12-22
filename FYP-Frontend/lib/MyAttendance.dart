import 'package:flutter/material.dart';

import 'package:house_of_tutor/AttendanceReport.dart';
import 'package:house_of_tutor/AttendanceWidgets.dart';
import 'package:house_of_tutor/services/attendance_api.dart';

// =====================================================
// ATTENDANCE OF A STUDENT, GROUP BY GROUP
//
// The student sees their own groups. A parent passes
// the child's id.
// =====================================================

class MyAttendance extends StatelessWidget {
  const MyAttendance({super.key, this.studentId});

  /// The child's id when opened by a parent, otherwise null.
  final int? studentId;

  @override
  Widget build(BuildContext context) {
    final path = studentId == null
        ? '/api/Attendance/student/summary'
        : '/api/Attendance/parent/children/$studentId/summary';

    return Scaffold(
      backgroundColor: kAttBackground,
      appBar: attendanceAppBar('Attendance'),
      body: LoadView<List<Map<String, dynamic>>>(
        load: () async => jsonList(await AttendanceApi.get(path)),
        builder: (context, groups, reload) => [
          if (groups.isEmpty)
            const EmptyText('Not enrolled in any LT study group yet.'),
          for (final group in groups)
            AttendanceCard(
              onTap: () async {
                await openAttendancePage(
                  context,
                  AttendanceReport(
                    role: studentId == null
                        ? AttendanceRole.student
                        : AttendanceRole.parent,
                    studyGroupId: group['studyGroupId'] as int,
                    studentId: studentId,
                  ),
                );
                await reload();
              },
              children: [
                CardTitle('${group['courseTitle']}'),
                CardText('${group['groupName']} · ${group['tutorName']}'),
                AttendanceStats(group),
                if ((group['outstandingTopics'] as num? ?? 0) > 0)
                  CardText(
                    '${group['outstandingTopics']} missed topic(s) '
                    'outstanding',
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
