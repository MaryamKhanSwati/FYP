import 'package:flutter/material.dart';

import 'package:house_of_tutor/AttendanceWidgets.dart';
import 'package:house_of_tutor/services/attendance_api.dart';

// =====================================================
// A STUDY GROUP'S SCHEDULED CLASSES
//
// Visible to every member of the group.
// =====================================================

class GroupClassList extends StatefulWidget {
  const GroupClassList({
    super.key,
    required this.studyGroupId,
    required this.groupName,
  });

  final int studyGroupId;
  final String groupName;

  @override
  State<GroupClassList> createState() => _GroupClassListState();
}

class _GroupClassListState extends State<GroupClassList> {
  String _tab = 'Upcoming';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kAttBackground,
      appBar: attendanceAppBar(widget.groupName),
      body: LoadView<List<Map<String, dynamic>>>(
        load: () async => jsonList(
          await AttendanceApi.get(
            '/api/Attendance/student/groups/${widget.studyGroupId}/classes',
          ),
        ),
        builder: (context, classes, reload) {
          final today = apiDate(DateTime.now());

          // Upcoming: today or later and not marked yet. Past: the rest,
          // newest first.
          bool isUpcoming(Map<String, dynamic> c) =>
              '${c['classDate']}'.compareTo(today) >= 0 &&
              c['attendanceStatus'] == null;

          final shown = _tab == 'Upcoming'
              ? classes.where(isUpcoming).toList()
              : classes.where((c) => !isUpcoming(c)).toList().reversed.toList();

          return [
            SegmentTabs(
              tabs: const ['Upcoming', 'Past'],
              selected: _tab,
              onChanged: (tab) => setState(() => _tab = tab),
            ),
            if (shown.isEmpty) EmptyText('No ${_tab.toLowerCase()} classes.'),
            for (final item in shown)
              AttendanceCard(
                children: [
                  CardTitle(
                    niceDate(item['classDate']),
                    badge: item['attendanceStatus'] == null
                        ? null
                        : StatusBadge('${item['attendanceStatus']}'),
                  ),
                  CardText(timeRange(item)),
                ],
              ),
          ];
        },
      ),
    );
  }
}
