import 'package:flutter/material.dart';

import 'package:house_of_tutor/AttendanceWidgets.dart';
import 'package:house_of_tutor/MakeupClassDetail.dart';
import 'package:house_of_tutor/ScheduleMakeupClass.dart';
import 'package:house_of_tutor/services/attendance_api.dart';

// =====================================================
// MAKE-UP CLASSES
//
// Tutor: their make-up classes and scheduling.
// Student / parent: the ones they are invited to.
// =====================================================

class MakeupClasses extends StatelessWidget {
  const MakeupClasses({super.key, required this.role, this.studentId});

  final AttendanceRole role;

  /// The child's id when opened by a parent.
  final int? studentId;

  String get _path => switch (role) {
        AttendanceRole.tutor => '/api/MakeupClass/tutor',
        AttendanceRole.student => '/api/MakeupClass/student',
        AttendanceRole.parent =>
          '/api/MakeupClass/parent/children/$studentId',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kAttBackground,
      appBar: attendanceAppBar('Make-Up Classes'),
      body: LoadView<List<Map<String, dynamic>>>(
        load: () async => jsonList(await AttendanceApi.get(_path)),
        builder: (context, classes, reload) => [
          if (role == AttendanceRole.tutor) ...[
            PrimaryButton(
              label: 'Schedule Make-Up Class',
              icon: Icons.event_available_outlined,
              onPressed: () async {
                await openAttendancePage(context, const ScheduleMakeupClass());
                await reload();
              },
            ),
            const SizedBox(height: 12),
          ],
          if (classes.isEmpty) const EmptyText('No make-up classes.'),
          for (final item in classes)
            AttendanceCard(
              onTap: () async {
                await openAttendancePage(
                  context,
                  MakeupClassDetail(
                    makeupClassId: item['makeupClassId'] as int,
                    role: role,
                  ),
                );
                await reload();
              },
              children: [
                CardTitle(
                  '${item['courseTitle']}',
                  badge: StatusBadge('${item['status']}'),
                ),
                CardText(
                  '${niceDate(item['classDate'])}, ${timeRange(item)}',
                ),
                CardText(
                  item['roomName'] == null
                      ? '${item['groupName']}'
                      : '${item['groupName']} · ${item['roomName']}',
                ),
                CardText('Topics: ${topicNames(item['topics'])}'),
                if (role == AttendanceRole.tutor)
                  CardText('${jsonList(item['students']).length} student(s)'),
              ],
            ),
        ],
      ),
    );
  }
}
