import 'package:flutter/material.dart';

import 'package:house_of_tutor/AttendanceWidgets.dart';
import 'package:house_of_tutor/services/attendance_api.dart';

// =====================================================
// ONE MAKE-UP CLASS
//
// Everyone sees the details. The tutor also marks
// attendance and can cancel a scheduled class.
// =====================================================

class MakeupClassDetail extends StatefulWidget {
  const MakeupClassDetail({
    super.key,
    required this.makeupClassId,
    required this.role,
  });

  final int makeupClassId;
  final AttendanceRole role;

  @override
  State<MakeupClassDetail> createState() => _MakeupClassDetailState();
}

class _MakeupClassDetailState extends State<MakeupClassDetail> {
  /// The tutor's unsaved choices, studentId -> status.
  final Map<int, String> _marks = {};
  bool _busy = false;

  bool get _isTutor => widget.role == AttendanceRole.tutor;

  Future<void> _update(
    String path,
    Object? body,
    Future<void> Function() reload,
  ) async {
    setState(() => _busy = true);

    try {
      final result = await AttendanceApi.put(path, body);
      if (!mounted) return;

      final message = result is Map ? result['message'] : null;
      showAttendanceMessage(context, '${message ?? 'Saved.'}');
      await reload();
    } catch (e) {
      if (!mounted) return;
      showAttendanceMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancelClass(Future<void> Function() reload) async {
    final confirmed = await confirmAttendanceAction(
      context,
      title: 'Cancel Class',
      message: 'Cancel this make-up class? Students will be notified.',
      cancelLabel: 'Keep',
      confirmLabel: 'Cancel Class',
    );
    if (!confirmed || !mounted) return;

    await _update(
      '/api/MakeupClass/tutor/${widget.makeupClassId}/cancel',
      null,
      reload,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kAttBackground,
      appBar: attendanceAppBar('Make-Up Class'),
      body: LoadView<Map<String, dynamic>>(
        load: () async => Map<String, dynamic>.from(
          await AttendanceApi.get(
            '/api/MakeupClass/${widget.makeupClassId}',
          ) as Map,
        ),
        builder: _content,
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    Map<String, dynamic> makeup,
    Future<void> Function() reload,
  ) {
    final required = jsonList(makeup['students'])
        .where((s) => s['isRequired'] == true)
        .toList();
    final canMark = _isTutor && makeup['status'] != 'Cancelled';

    String? statusOf(Map<String, dynamic> student) =>
        _marks[student['studentId']] ?? student['attendanceStatus'] as String?;

    return [
      AttendanceCard(
        children: [
          CardTitle(
            '${makeup['courseTitle']}',
            badge: StatusBadge('${makeup['status']}'),
          ),
          CardText('Group: ${makeup['groupName']}'),
          CardText('Tutor: ${makeup['tutorName']}'),
          CardText('Date: ${niceDate(makeup['classDate'])}'),
          CardText('Time: ${timeRange(makeup)}'),
          CardText('Room: ${makeup['roomName'] ?? 'To be announced'}'),
          if ('${makeup['remarks'] ?? ''}'.isNotEmpty)
            CardText('Note: ${makeup['remarks']}'),
        ],
      ),
      const SectionTitle('Topics'),
      AttendanceCard(
        children: [
          for (final topic in jsonList(makeup['topics']))
            CardText('• ${topic['topicName']}'),
        ],
      ),
      SectionTitle(_isTutor ? 'Students' : 'Attendance'),
      if (required.isEmpty)
        const EmptyText('No students are required to attend.'),
      for (final student in required)
        AttendanceCard(
          children: [
            CardTitle('${student['studentName']}'),
            const SizedBox(height: 8),
            if (canMark)
              StatusPicker(
                selected: statusOf(student),
                onSelected: (status) => setState(
                  () => _marks[student['studentId'] as int] = status,
                ),
              )
            else if (student['attendanceStatus'] != null)
              StatusBadge('${student['attendanceStatus']}')
            else
              const CardText('Not marked yet'),
          ],
        ),
      if (canMark) ...[
        PrimaryButton(
          label: 'Save Make-Up Attendance',
          busy: _busy,
          onPressed:
              required.isEmpty || required.any((s) => statusOf(s) == null)
                  ? null
                  : () => _update(
                        '/api/MakeupClass/tutor/'
                        '${widget.makeupClassId}/attendance',
                        {
                          'attendance': [
                            for (final student in required)
                              {
                                'studentId': student['studentId'],
                                'status': statusOf(student),
                              },
                          ],
                        },
                        reload,
                      ),
        ),
        const CardText('Attendance can be saved on or after the class date.'),
        const SizedBox(height: 10),
      ],
      if (_isTutor && makeup['status'] == 'Scheduled')
        SecondaryButton(
          label: 'Cancel Class',
          danger: true,
          onPressed: _busy ? null : () => _cancelClass(reload),
        ),
    ];
  }
}
