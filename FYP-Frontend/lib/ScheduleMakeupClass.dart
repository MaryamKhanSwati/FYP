import 'package:flutter/material.dart';

import 'package:house_of_tutor/AttendanceWidgets.dart';
import 'package:house_of_tutor/services/attendance_api.dart';

// =====================================================
// TUTOR: SCHEDULE A MAKE-UP CLASS
//
// Subject -> group -> missed topics -> students who
// missed them -> date, time and room.
// =====================================================

typedef _Options = ({
  List<Map<String, dynamic>> courses,
  List<Map<String, dynamic>> rooms,
});

class ScheduleMakeupClass extends StatefulWidget {
  const ScheduleMakeupClass({super.key});

  @override
  State<ScheduleMakeupClass> createState() => _ScheduleMakeupClassState();
}

class _ScheduleMakeupClassState extends State<ScheduleMakeupClass> {
  int? _courseId;
  int? _groupId;

  List<Map<String, dynamic>>? _topics;
  String? _topicsError;
  final Set<int> _topicIds = {};

  List<Map<String, dynamic>>? _students;
  String? _studentsError;
  final Set<int> _studentIds = {};
  int _studentsRequest = 0;

  DateTime? _date;
  TimeOfDay? _start;
  TimeOfDay? _end;
  int? _roomId;
  final _remarks = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _remarks.dispose();
    super.dispose();
  }

  Future<_Options> _loadOptions() async {
    final results = await Future.wait([
      AttendanceApi.get('/api/MakeupClass/tutor/courses'),
      AttendanceApi.get('/api/MakeupClass/tutor/rooms'),
    ]);
    return (courses: jsonList(results[0]), rooms: jsonList(results[1]));
  }

  void _chooseGroup(int? groupId) {
    setState(() {
      _groupId = groupId;
      _topics = null;
      _topicIds.clear();
      _students = null;
      _studentIds.clear();
    });
    if (groupId != null) _loadTopics();
  }

  Future<void> _loadTopics() async {
    final groupId = _groupId;
    setState(() => _topicsError = null);

    try {
      final data = await AttendanceApi.get(
        '/api/MakeupClass/tutor/groups/$groupId/missed-topics',
      );
      if (!mounted || groupId != _groupId) return;
      setState(() => _topics = jsonList(data));
    } catch (e) {
      if (!mounted || groupId != _groupId) return;
      setState(() => _topicsError = e.toString());
    }
  }

  void _toggleTopic(int topicId, bool selected) {
    setState(() {
      selected ? _topicIds.add(topicId) : _topicIds.remove(topicId);
      _students = null;
    });
    if (_topicIds.isNotEmpty) _loadStudents();
  }

  Future<void> _loadStudents() async {
    // Only the answer to the latest topic selection counts.
    final request = ++_studentsRequest;
    final query = _topicIds.map((id) => 'topicIds=$id').join('&');
    setState(() => _studentsError = null);

    try {
      final data = await AttendanceApi.get(
        '/api/MakeupClass/tutor/groups/$_groupId/missed-students?$query',
      );
      if (!mounted || request != _studentsRequest) return;
      setState(() {
        final students = jsonList(data);
        _students = students;
        _studentIds.retainAll(students.map((s) => s['studentId'] as int));
      });
    } catch (e) {
      if (!mounted || request != _studentsRequest) return;
      setState(() => _studentsError = e.toString());
    }
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: (isStart ? _start : _end ?? _start) ?? TimeOfDay.now(),
    );
    if (picked == null || !mounted) return;
    setState(() => isStart ? _start = picked : _end = picked);
  }

  Future<void> _create() async {
    final date = _date;
    final start = _start;
    final end = _end;

    if (date == null || start == null || end == null) {
      showAttendanceMessage(context, 'Select the date and time.', error: true);
      return;
    }

    setState(() => _saving = true);
    final remarks = _remarks.text.trim();

    try {
      final result = await AttendanceApi.post('/api/MakeupClass/tutor', {
        'studyGroupId': _groupId,
        'classDate': apiDate(date),
        'startTime': apiTime(start),
        'endTime': apiTime(end),
        'ltRoomId': _roomId,
        'remarks': remarks.isEmpty ? null : remarks,
        'topicIds': _topicIds.toList(),
        'studentIds': _studentIds.toList(),
      });
      if (!mounted) return;

      final message = result is Map ? result['message'] : null;
      showAttendanceMessage(
        context,
        '${message ?? 'Make-up class scheduled and students notified.'}',
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAttendanceMessage(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kAttBackground,
      appBar: attendanceAppBar('Schedule Make-Up'),
      body: LoadView<_Options>(
        load: _loadOptions,
        builder: (context, options, reload) => [
          ..._subjectSection(options.courses),
          ..._topicSection(),
          ..._studentSection(),
          if (_studentIds.isNotEmpty && _topicIds.isNotEmpty)
            ..._scheduleSection(options.rooms),
        ],
      ),
    );
  }

  List<Widget> _subjectSection(List<Map<String, dynamic>> courses) {
    final course = courses.where((c) => c['courseId'] == _courseId);
    final groups =
        course.isEmpty ? null : jsonList(course.first['groups']);

    return [
      if (courses.isEmpty) const EmptyText('You have no study groups yet.'),
      LabeledDropdown<int>(
        label: '1. Subject',
        hint: 'Select subject',
        value: course.isEmpty ? null : _courseId,
        items: {
          for (final c in courses) c['courseId'] as int: '${c['courseTitle']}',
        },
        onChanged: (id) {
          _courseId = id;
          final chosen = jsonList(
            courses.firstWhere((c) => c['courseId'] == id)['groups'],
          );
          // With only one group there is nothing to choose.
          _chooseGroup(
            chosen.length == 1 ? chosen.first['studyGroupId'] as int : null,
          );
        },
      ),
      if (groups != null && groups.length > 1)
        LabeledDropdown<int>(
          label: 'Group',
          hint: 'Select group',
          value: _groupId,
          items: {
            for (final g in groups)
              g['studyGroupId'] as int: '${g['groupName']}',
          },
          onChanged: _chooseGroup,
        ),
    ];
  }

  List<Widget> _topicSection() {
    if (_groupId == null) return const [];

    if (_topicsError != null) return [_retry(_topicsError!, _loadTopics)];

    final topics = _topics;
    if (topics == null) return const [_Spinner()];

    if (topics.isEmpty) {
      return const [EmptyText('No missed topics need a make-up class.')];
    }

    return [
      const SectionTitle('2. Missed topics'),
      AttendanceCard(
        children: [
          for (final topic in topics)
            _checkTile(
              title: '${topic['topicName']}',
              subtitle: 'Missed by ${topic['studentCount']} student(s)',
              value: _topicIds.contains(topic['topicId']),
              onChanged: (v) => _toggleTopic(topic['topicId'] as int, v),
            ),
        ],
      ),
    ];
  }

  List<Widget> _studentSection() {
    if (_topicIds.isEmpty) return const [];

    if (_studentsError != null) {
      return [_retry(_studentsError!, _loadStudents)];
    }

    final students = _students;
    if (students == null) return const [_Spinner()];

    return [
      const SectionTitle('3. Students who missed these topics'),
      AttendanceCard(
        children: [
          if (students.isEmpty) const EmptyText('No students to invite.'),
          for (final student in students)
            _checkTile(
              title: '${student['studentName']}',
              subtitle: _missedNote(student),
              value: _studentIds.contains(student['studentId']),
              onChanged: (v) => setState(() {
                final id = student['studentId'] as int;
                v ? _studentIds.add(id) : _studentIds.remove(id);
              }),
            ),
        ],
      ),
    ];
  }

  String _missedNote(Map<String, dynamic> student) {
    final note = 'Missed: ${topicNames(student['missedTopics'])}';
    final scheduled = topicNames(student['alreadyScheduled']);
    return scheduled.isEmpty ? note : '$note\nAlready scheduled: $scheduled';
  }

  List<Widget> _scheduleSection(List<Map<String, dynamic>> rooms) {
    return [
      const SectionTitle('4. Schedule'),
      PickerField(
        label: 'Date',
        value: _date == null ? '' : niceDate(apiDate(_date!)),
        icon: Icons.calendar_today_outlined,
        onTap: _pickDate,
      ),
      Row(
        children: [
          Expanded(
            child: PickerField(
              label: 'Start time',
              value: _start == null ? '' : niceTime(apiTime(_start!)),
              icon: Icons.access_time,
              onTap: () => _pickTime(isStart: true),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: PickerField(
              label: 'End time',
              value: _end == null ? '' : niceTime(apiTime(_end!)),
              icon: Icons.access_time,
              onTap: () => _pickTime(isStart: false),
            ),
          ),
        ],
      ),
      LabeledDropdown<int?>(
        label: 'LT room (optional)',
        hint: 'No room',
        value: _roomId,
        items: {
          null: 'No room',
          for (final room in rooms)
            room['ltRoomId'] as int: '${room['roomName']}',
        },
        onChanged: (id) => setState(() => _roomId = id),
      ),
      TextField(
        controller: _remarks,
        maxLength: 500,
        decoration: attendanceInput('Note for students (optional)'),
      ),
      const SizedBox(height: 12),
      PrimaryButton(
        label: 'Create & Notify Students',
        busy: _saving,
        onPressed: _create,
      ),
    ];
  }

  Widget _checkTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return CheckboxListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: kAttPrimary,
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: (checked) => onChanged(checked ?? false),
    );
  }

  Widget _retry(String message, VoidCallback onRetry) {
    return AttendanceCard(
      children: [
        Text(message, style: const TextStyle(color: kAttDanger)),
        const SizedBox(height: 10),
        SecondaryButton(label: 'Try again', onPressed: onRetry),
      ],
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(20),
      child: Center(child: CircularProgressIndicator(color: kAttPrimary)),
    );
  }
}
