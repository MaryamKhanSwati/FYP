import 'package:flutter/material.dart';

import 'package:house_of_tutor/AttendanceWidgets.dart';
import 'package:house_of_tutor/services/attendance_api.dart';

// =====================================================
// TUTOR: MARK ATTENDANCE
//
// Marks a new class of a study group, or corrects a
// saved one when [TutorMarkAttendance.existing] is given.
//
// A new class is picked from the group's schedule; a
// saved one keeps its date and time.
// =====================================================

class TutorMarkAttendance extends StatefulWidget {
  const TutorMarkAttendance({
    super.key,
    required this.studyGroupId,
    this.existing,
  });

  final int studyGroupId;

  /// A conducted class as returned by the group's class list.
  final Map<String, dynamic>? existing;

  @override
  State<TutorMarkAttendance> createState() => _TutorMarkAttendanceState();
}

class _TutorMarkAttendanceState extends State<TutorMarkAttendance> {
  final _remarks = TextEditingController();
  final Set<int> _topicIds = {};
  final Map<int, String> _marks = {};

  Map<String, dynamic>? _form;
  Map<String, dynamic>? _slot;
  String? _error;
  bool _saving = false;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();

    final existing = widget.existing;
    if (existing != null) {
      _slot = existing;
      _remarks.text = existing['remarks']?.toString() ?? '';

      for (final topic in jsonList(existing['topics'])) {
        _topicIds.add(topic['topicId'] as int);
      }
      for (final mark in jsonList(existing['attendance'])) {
        _marks[mark['studentId'] as int] = '${mark['attendanceStatus']}';
      }
    }

    _loadForm();
  }

  @override
  void dispose() {
    _remarks.dispose();
    super.dispose();
  }

  Future<void> _loadForm() async {
    try {
      final data = await AttendanceApi.get(
        '/api/Attendance/tutor/groups/${widget.studyGroupId}/class-form',
      );
      if (!mounted) return;
      setState(() {
        _form = Map<String, dynamic>.from(data as Map);
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  /// A saved class keeps its original student list.
  List<Map<String, dynamic>> get _students => _editing
      ? jsonList(widget.existing!['attendance'])
      : jsonList(_form?['students']);

  /// The subject's topics, plus any covered by the saved class that have
  /// been deactivated since.
  List<Map<String, dynamic>> get _topics {
    final topics = jsonList(_form?['topics']);
    final ids = topics.map((t) => t['topicId']).toSet();

    for (final topic in jsonList(widget.existing?['topics'])) {
      if (!ids.contains(topic['topicId'])) topics.add(topic);
    }
    return topics;
  }

  String _classLabel(Map<String, dynamic> item) =>
      '${niceDate(item['classDate'])}, ${timeRange(item)}';

  Future<void> _save() async {
    final slot = _slot;
    final students = _students;

    String? problem;
    if (slot == null) {
      problem = 'Select a class.';
    } else if (_topicIds.isEmpty) {
      problem = 'Select at least one covered topic.';
    } else if (students.any((s) => !_marks.containsKey(s['studentId']))) {
      problem = 'Mark every student.';
    }

    if (slot == null || problem != null) {
      showAttendanceMessage(context, problem!, error: true);
      return;
    }

    setState(() => _saving = true);

    final remarks = _remarks.text.trim();
    final body = {
      'classDate': slot['classDate'],
      'startTime': slot['startTime'],
      'endTime': slot['endTime'],
      'remarks': remarks.isEmpty ? null : remarks,
      'topicIds': _topicIds.toList(),
      'attendance': [
        for (final student in students)
          {
            'studentId': student['studentId'],
            'status': _marks[student['studentId']],
            'remarks': student['remarks'],
          },
      ],
    };

    try {
      final result = _editing
          ? await AttendanceApi.put(
              '/api/Attendance/tutor/classes/'
              '${widget.existing!['groupClassId']}',
              body,
            )
          : await AttendanceApi.post(
              '/api/Attendance/tutor/groups/${widget.studyGroupId}/classes',
              body,
            );
      if (!mounted) return;

      final message = result is Map ? result['message'] : null;
      showAttendanceMessage(context, '${message ?? 'Attendance saved.'}');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAttendanceMessage(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = _form;

    return Scaffold(
      backgroundColor: kAttBackground,
      appBar: attendanceAppBar(
        _editing ? 'Edit Attendance' : 'Mark Attendance',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          if (_editing)
            AttendanceCard(
              children: [CardTitle(_classLabel(widget.existing!))],
            )
          else if (form != null)
            ..._classPicker(form),
          if (_error != null)
            AttendanceCard(
              children: [
                Text(_error!, style: const TextStyle(color: kAttDanger)),
                const SizedBox(height: 10),
                SecondaryButton(label: 'Try again', onPressed: _loadForm),
              ],
            ),
          if (form == null && _error == null)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(color: kAttPrimary),
              ),
            ),
          if (form != null) ..._topicsAndStudents(),
        ],
      ),
    );
  }

  /// The scheduled classes still waiting for attendance.
  List<Widget> _classPicker(Map<String, dynamic> form) {
    final open = jsonList(form['scheduledClasses'])
        .where((c) => c['marked'] != true)
        .toList();
    final nextDate = niceDate(form['nextClassDate']);

    return [
      LabeledDropdown<int>(
        label: 'Class',
        hint: 'Select class',
        value: _slot?['requestId'] as int?,
        items: {
          for (final c in open) c['requestId'] as int: _classLabel(c),
        },
        onChanged: (id) => setState(() {
          _slot = open.firstWhere((c) => c['requestId'] == id);
        }),
      ),
      if (open.isEmpty)
        CardText(
          'No class is waiting for attendance.'
          '${nextDate.isEmpty ? '' : ' The next class is on $nextDate.'}',
        ),
    ];
  }

  List<Widget> _topicsAndStudents() {
    final topics = _topics;
    final students = _students;

    return [
      const SectionTitle('Topics covered'),
      if (topics.isEmpty)
        const CardText('The admin has not added topics for this subject yet.')
      else
        AttendanceCard(
          children: [
            for (final topic in topics)
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: kAttPrimary,
                title: Text('${topic['topicName']}'),
                subtitle: topic['alreadyCovered'] == true
                    ? const Text('Covered in an earlier class')
                    : null,
                value: _topicIds.contains(topic['topicId']),
                onChanged: (checked) => setState(() {
                  checked == true
                      ? _topicIds.add(topic['topicId'] as int)
                      : _topicIds.remove(topic['topicId']);
                }),
              ),
          ],
        ),
      SectionTitle('Students (${students.length})'),
      if (students.isEmpty)
        const EmptyText('This group has no students.')
      else ...[
        SecondaryButton(
          label: 'Mark all Present',
          onPressed: () => setState(() {
            for (final student in students) {
              _marks[student['studentId'] as int] = 'Present';
            }
          }),
        ),
        const SizedBox(height: 10),
      ],
      for (final student in students)
        AttendanceCard(
          children: [
            CardTitle('${student['studentName']}'),
            const SizedBox(height: 8),
            StatusPicker(
              selected: _marks[student['studentId']],
              onSelected: (status) => setState(
                () => _marks[student['studentId'] as int] = status,
              ),
            ),
          ],
        ),
      const SizedBox(height: 4),
      TextField(
        controller: _remarks,
        maxLength: 500,
        decoration: attendanceInput('Remarks (optional)'),
      ),
      const SizedBox(height: 12),
      PrimaryButton(
        label: _editing ? 'Update Attendance' : 'Save Attendance',
        busy: _saving,
        onPressed: students.isEmpty ? null : _save,
      ),
    ];
  }
}
