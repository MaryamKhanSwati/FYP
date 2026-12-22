import 'package:flutter/material.dart';

import 'package:house_of_tutor/AttendanceReport.dart';
import 'package:house_of_tutor/AttendanceWidgets.dart';
import 'package:house_of_tutor/TutorMarkAttendance.dart';
import 'package:house_of_tutor/services/attendance_api.dart';

// =====================================================
// TUTOR: GROUP ATTENDANCE
//
// The study groups of a Non-Visiting tutor, then one
// group's conducted classes and its students.
// =====================================================

class TutorGroupAttendance extends StatelessWidget {
  const TutorGroupAttendance({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kAttBackground,
      appBar: attendanceAppBar('Group Attendance'),
      body: LoadView<List<Map<String, dynamic>>>(
        load: () async => jsonList(
          await AttendanceApi.get('/api/Attendance/tutor/groups'),
        ),
        builder: (context, groups, reload) => [
          if (groups.isEmpty) const EmptyText('You have no study groups yet.'),
          for (final group in groups)
            AttendanceCard(
              onTap: () async {
                await openAttendancePage(
                  context,
                  TutorGroupClasses(
                    studyGroupId: group['studyGroupId'] as int,
                    groupName: '${group['groupName']}',
                  ),
                );
                await reload();
              },
              children: [
                CardTitle('${group['groupName']}'),
                CardText('${group['courseTitle']}'),
                CardText(
                  '${group['memberCount']} students · '
                  '${group['classCount']} classes conducted',
                ),
              ],
            ),
        ],
      ),
    );
  }
}

typedef _GroupRecords = ({
  List<Map<String, dynamic>> classes,
  List<Map<String, dynamic>> students,
});

class TutorGroupClasses extends StatefulWidget {
  const TutorGroupClasses({
    super.key,
    required this.studyGroupId,
    required this.groupName,
  });

  final int studyGroupId;
  final String groupName;

  @override
  State<TutorGroupClasses> createState() => _TutorGroupClassesState();
}

class _TutorGroupClassesState extends State<TutorGroupClasses> {
  String _tab = 'Classes';

  Future<_GroupRecords> _load() async {
    final base = '/api/Attendance/tutor/groups/${widget.studyGroupId}';

    final results = await Future.wait([
      AttendanceApi.get('$base/classes'),
      AttendanceApi.get('$base/students'),
    ]);

    return (classes: jsonList(results[0]), students: jsonList(results[1]));
  }

  Future<void> _openForm(
    Future<void> Function() reload, [
    Map<String, dynamic>? existing,
  ]) async {
    await openAttendancePage(
      context,
      TutorMarkAttendance(
        studyGroupId: widget.studyGroupId,
        existing: existing,
      ),
    );
    await reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kAttBackground,
      appBar: attendanceAppBar(widget.groupName),
      body: LoadView<_GroupRecords>(
        load: _load,
        builder: (context, data, reload) => [
          PrimaryButton(
            label: 'Mark Attendance',
            icon: Icons.fact_check_outlined,
            onPressed: () => _openForm(reload),
          ),
          const SizedBox(height: 12),
          SegmentTabs(
            tabs: const ['Classes', 'Students'],
            selected: _tab,
            onChanged: (tab) => setState(() => _tab = tab),
          ),
          if (_tab == 'Classes') ..._classCards(data.classes, reload),
          if (_tab == 'Students') ..._studentCards(data.students, reload),
        ],
      ),
    );
  }

  List<Widget> _classCards(
    List<Map<String, dynamic>> classes,
    Future<void> Function() reload,
  ) {
    if (classes.isEmpty) {
      return const [EmptyText('No classes recorded yet.')];
    }

    return [
      for (final item in classes)
        AttendanceCard(
          onTap: () => _openForm(reload, item),
          children: [
            CardTitle(niceDate(item['classDate'])),
            CardText(timeRange(item)),
            CardText('Topics: ${topicNames(item['topics'])}'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final mark in jsonList(item['attendance']))
                  StatusBadge(
                    '${mark['attendanceStatus']}',
                    label: '${mark['studentName']}: '
                        '${mark['attendanceStatus']}',
                  ),
              ],
            ),
            const CardText('Tap to edit'),
          ],
        ),
    ];
  }

  List<Widget> _studentCards(
    List<Map<String, dynamic>> students,
    Future<void> Function() reload,
  ) {
    if (students.isEmpty) {
      return const [EmptyText('No students in this group.')];
    }

    return [
      for (final student in students)
        AttendanceCard(
          onTap: () async {
            await openAttendancePage(
              context,
              AttendanceReport(
                role: AttendanceRole.tutor,
                studyGroupId: widget.studyGroupId,
                studentId: student['studentId'] as int,
              ),
            );
            await reload();
          },
          children: [
            CardTitle('${student['studentName']}'),
            AttendanceStats(student),
            if ((student['outstandingTopics'] as num? ?? 0) > 0)
              CardText(
                '${student['outstandingTopics']} missed topic(s) '
                'need a make-up',
              ),
          ],
        ),
    ];
  }
}
