import 'package:flutter/material.dart';

import 'package:house_of_tutor/AttendanceWidgets.dart';
import 'package:house_of_tutor/services/attendance_api.dart';

// =====================================================
// ADMIN: TOPICS OF A SUBJECT
//
// Add, edit, delete and reactivate the topics that
// tutors tick when they mark attendance.
// =====================================================

class AdminCourseTopics extends StatefulWidget {
  const AdminCourseTopics({super.key, required this.courseId});

  final int courseId;

  @override
  State<AdminCourseTopics> createState() => _AdminCourseTopicsState();
}

class _AdminCourseTopicsState extends State<AdminCourseTopics> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  /// Runs a change, then reloads the list. Returns false if it failed.
  Future<bool> _run(
    Future<dynamic> Function() action,
    Future<void> Function() reload,
  ) async {
    setState(() => _busy = true);

    try {
      await action();
      await reload();
      return true;
    } catch (e) {
      if (mounted) {
        showAttendanceMessage(context, e.toString(), error: true);
      }
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add(Future<void> Function() reload) async {
    final description = _description.text.trim();

    final added = await _run(
      () => AttendanceApi.post('/api/Topic/course/${widget.courseId}', {
        'topics': [
          {
            'topicName': _name.text.trim(),
            'description': description.isEmpty ? null : description,
          },
        ],
      }),
      reload,
    );

    if (added && mounted) {
      _name.clear();
      _description.clear();
      setState(() {});
    }
  }

  Future<void> _edit(
    Map<String, dynamic> topic,
    Future<void> Function() reload,
  ) async {
    final changes = await showDialog<({String name, String description})>(
      context: context,
      builder: (_) => _EditTopicDialog(topic: topic),
    );
    if (changes == null || !mounted) return;

    await _run(
      () => _put(
        topic,
        changes.name,
        changes.description,
        attStr(topic['status'], 'Active'),
      ),
      reload,
    );
  }

  Future<dynamic> _put(
    Map<String, dynamic> topic,
    String name,
    String description,
    String status,
  ) {
    return AttendanceApi.put('/api/Topic/${topic['topicId']}', {
      'topicName': name,
      'description': description.isEmpty ? null : description,
      'topicOrder': topic['topicOrder'],
      'status': status,
    });
  }

  Future<void> _remove(
    Map<String, dynamic> topic,
    Future<void> Function() reload,
  ) async {
    final inUse = topic['inUse'] == true;

    final confirmed = await confirmAttendanceAction(
      context,
      title: 'Delete Topic',
      message: inUse
          ? '"${topic['topicName']}" has class records, so it will be '
                'deactivated and kept in history.'
          : 'Delete "${topic['topicName']}"?',
      confirmLabel: inUse ? 'Deactivate' : 'Delete',
    );
    if (!confirmed || !mounted) return;

    await _run(
      () => AttendanceApi.delete('/api/Topic/${topic['topicId']}'),
      reload,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kAttBackground,
      appBar: attendanceAppBar('Topics'),
      body: LoadView<Map<String, dynamic>>(
        load: () async => Map<String, dynamic>.from(
          await AttendanceApi.get('/api/Topic/course/${widget.courseId}')
              as Map,
        ),
        builder: (context, data, reload) {
          final topics = jsonList(data['topics']);

          return [
            AttendanceCard(
              children: [
                CardTitle('${data['courseTitle']}'),
                const SectionTitle('New Topic'),
                TextField(
                  controller: _name,
                  maxLength: 200,
                  decoration: attendanceInput('Topic name'),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _description,
                  maxLength: 500,
                  decoration: attendanceInput('Description (optional)'),
                ),
                const SizedBox(height: 10),
                PrimaryButton(
                  label: 'Add Topic',
                  busy: _busy,
                  onPressed: _name.text.trim().isEmpty
                      ? null
                      : () => _add(reload),
                ),
              ],
            ),
            if (topics.isEmpty) const EmptyText('No topics yet.'),
            for (final topic in topics) _topicCard(topic, reload),
          ];
        },
      ),
    );
  }

  Widget _topicCard(
    Map<String, dynamic> topic,
    Future<void> Function() reload,
  ) {
    final active = topic['status'] == 'Active';

    return AttendanceCard(
      children: [
        CardTitle(
          '${topic['topicName']}',
          badge: active
              ? null
              : const StatusBadge('Cancelled', label: 'Inactive'),
        ),
        if ('${topic['description'] ?? ''}'.isNotEmpty)
          CardText('${topic['description']}'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: 'Edit',
                onPressed: _busy ? null : () => _edit(topic, reload),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: active
                  ? SecondaryButton(
                      label: 'Delete',
                      danger: true,
                      onPressed: _busy ? null : () => _remove(topic, reload),
                    )
                  : SecondaryButton(
                      label: 'Reactivate',
                      onPressed: _busy
                          ? null
                          : () => _run(
                              () => _put(
                                topic,
                                '${topic['topicName']}',
                                '${topic['description'] ?? ''}',
                                'Active',
                              ),
                              reload,
                            ),
                    ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EditTopicDialog extends StatefulWidget {
  const _EditTopicDialog({required this.topic});

  final Map<String, dynamic> topic;

  @override
  State<_EditTopicDialog> createState() => _EditTopicDialogState();
}

class _EditTopicDialogState extends State<_EditTopicDialog> {
  late final _name = TextEditingController(
    text: '${widget.topic['topicName']}',
  );
  late final _description = TextEditingController(
    text: '${widget.topic['description'] ?? ''}',
  );

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Topic'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 4),
            TextField(
              controller: _name,
              maxLength: 200,
              decoration: attendanceInput('Topic name'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _description,
              maxLength: 500,
              decoration: attendanceInput('Description (optional)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: kAttMuted)),
        ),
        TextButton(
          onPressed: _name.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, (
                  name: _name.text.trim(),
                  description: _description.text.trim(),
                )),
          child: const Text('Save Changes'),
        ),
      ],
    );
  }
}

/// Optional topic names inside the "Add Subject" form. The form owns the
/// controllers: it reads them when saving and disposes any remaining ones.
class TopicListInput extends StatefulWidget {
  const TopicListInput({
    super.key,
    required this.controllers,
    this.enabled = true,
    this.decoration = attendanceInput,
  });

  final List<TextEditingController> controllers;
  final bool enabled;
  final InputDecoration Function(String hint) decoration;

  @override
  State<TopicListInput> createState() => _TopicListInputState();
}

class _TopicListInputState extends State<TopicListInput> {
  void _add() {
    setState(() => widget.controllers.add(TextEditingController()));
  }

  void _removeAt(int index) {
    final removed = widget.controllers.removeAt(index);
    setState(() {});
    // Dispose only after its text field has left the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.controllers.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'No topics added yet. Topics can also be added later from '
              'Manage Topics.',
              style: const TextStyle(fontSize: 12.5, color: kAttMuted),
            ),
          ),
        for (var i = 0; i < widget.controllers.length; i++)
          Padding(
            key: ObjectKey(widget.controllers[i]),
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: widget.controllers[i],
                    enabled: widget.enabled,
                    maxLength: 200,
                    decoration: widget.decoration('Topic ${i + 1}'),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Remove topic',
                  color: kAttDanger,
                  onPressed: widget.enabled ? () => _removeAt(i) : null,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
        SecondaryButton(
          label: '+ Add Topic',
          onPressed: widget.enabled ? _add : null,
        ),
      ],
    );
  }
}







































// import 'package:flutter/material.dart';

// import 'package:house_of_tutor/AttendanceWidgets.dart';
// import 'package:house_of_tutor/services/attendance_api.dart';

// // =====================================================
// // ADMIN: TOPICS OF A SUBJECT
// //
// // Add, edit, delete and reactivate the topics that
// // tutors tick when they mark attendance.
// // =====================================================

// class AdminCourseTopics extends StatefulWidget {
//   const AdminCourseTopics({super.key, required this.courseId});

//   final int courseId;

//   @override
//   State<AdminCourseTopics> createState() => _AdminCourseTopicsState();
// }

// class _AdminCourseTopicsState extends State<AdminCourseTopics> {
//   final _name = TextEditingController();
//   final _description = TextEditingController();
//   bool _busy = false;

//   @override
//   void dispose() {
//     _name.dispose();
//     _description.dispose();
//     super.dispose();
//   }

//   /// Runs a change, then reloads the list. Returns false if it failed.
//   Future<bool> _run(
//     Future<dynamic> Function() action,
//     Future<void> Function() reload,
//   ) async {
//     setState(() => _busy = true);

//     try {
//       await action();
//       await reload();
//       return true;
//     } catch (e) {
//       if (mounted) {
//         showAttendanceMessage(context, e.toString(), error: true);
//       }
//       return false;
//     } finally {
//       if (mounted) setState(() => _busy = false);
//     }
//   }

//   Future<void> _add(Future<void> Function() reload) async {
//     final description = _description.text.trim();

//     final added = await _run(
//       () => AttendanceApi.post('/api/Topic/course/${widget.courseId}', {
//         'topics': [
//           {
//             'topicName': _name.text.trim(),
//             'description': description.isEmpty ? null : description,
//           },
//         ],
//       }),
//       reload,
//     );

//     if (added && mounted) {
//       _name.clear();
//       _description.clear();
//       setState(() {});
//     }
//   }

//   Future<void> _edit(
//     Map<String, dynamic> topic,
//     Future<void> Function() reload,
//   ) async {
//     final changes = await showDialog<({String name, String description})>(
//       context: context,
//       builder: (_) => _EditTopicDialog(topic: topic),
//     );
//     if (changes == null || !mounted) return;

//     await _run(
//       () => _put(topic, changes.name, changes.description, '${topic['status']}'),
//       reload,
//     );
//   }

//   Future<dynamic> _put(
//     Map<String, dynamic> topic,
//     String name,
//     String description,
//     String status,
//   ) {
//     return AttendanceApi.put('/api/Topic/${topic['topicId']}', {
//       'topicName': name,
//       'description': description.isEmpty ? null : description,
//       'topicOrder': topic['topicOrder'],
//       'status': status,
//     });
//   }

//   Future<void> _remove(
//     Map<String, dynamic> topic,
//     Future<void> Function() reload,
//   ) async {
//     final inUse = topic['inUse'] == true;

//     final confirmed = await confirmAttendanceAction(
//       context,
//       title: 'Delete Topic',
//       message: inUse
//           ? '"${topic['topicName']}" has class records, so it will be '
//               'deactivated and kept in history.'
//           : 'Delete "${topic['topicName']}"?',
//       confirmLabel: inUse ? 'Deactivate' : 'Delete',
//     );
//     if (!confirmed || !mounted) return;

//     await _run(
//       () => AttendanceApi.delete('/api/Topic/${topic['topicId']}'),
//       reload,
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: kAttBackground,
//       appBar: attendanceAppBar('Topics'),
//       body: LoadView<Map<String, dynamic>>(
//         load: () async => Map<String, dynamic>.from(
//           await AttendanceApi.get('/api/Topic/course/${widget.courseId}')
//               as Map,
//         ),
//         builder: (context, data, reload) {
//           final topics = jsonList(data['topics']);

//           return [
//             AttendanceCard(
//               children: [
//                 CardTitle('${data['courseTitle']}'),
//                 const SectionTitle('New Topic'),
//                 TextField(
//                   controller: _name,
//                   maxLength: 200,
//                   decoration: attendanceInput('Topic name'),
//                   onChanged: (_) => setState(() {}),
//                 ),
//                 const SizedBox(height: 8),
//                 TextField(
//                   controller: _description,
//                   maxLength: 500,
//                   decoration: attendanceInput('Description (optional)'),
//                 ),
//                 const SizedBox(height: 10),
//                 PrimaryButton(
//                   label: 'Add Topic',
//                   busy: _busy,
//                   onPressed:
//                       _name.text.trim().isEmpty ? null : () => _add(reload),
//                 ),
//               ],
//             ),
//             if (topics.isEmpty) const EmptyText('No topics yet.'),
//             for (final topic in topics) _topicCard(topic, reload),
//           ];
//         },
//       ),
//     );
//   }

//   Widget _topicCard(
//     Map<String, dynamic> topic,
//     Future<void> Function() reload,
//   ) {
//     final active = topic['status'] == 'Active';

//     return AttendanceCard(
//       children: [
//         CardTitle(
//           '${topic['topicName']}',
//           badge: active
//               ? null
//               : const StatusBadge('Cancelled', label: 'Inactive'),
//         ),
//         if ('${topic['description'] ?? ''}'.isNotEmpty)
//           CardText('${topic['description']}'),
//         const SizedBox(height: 8),
//         Row(
//           children: [
//             Expanded(
//               child: SecondaryButton(
//                 label: 'Edit',
//                 onPressed: _busy ? null : () => _edit(topic, reload),
//               ),
//             ),
//             const SizedBox(width: 8),
//             Expanded(
//               child: active
//                   ? SecondaryButton(
//                       label: 'Delete',
//                       danger: true,
//                       onPressed: _busy ? null : () => _remove(topic, reload),
//                     )
//                   : SecondaryButton(
//                       label: 'Reactivate',
//                       onPressed: _busy
//                           ? null
//                           : () => _run(
//                                 () => _put(
//                                   topic,
//                                   '${topic['topicName']}',
//                                   '${topic['description'] ?? ''}',
//                                   'Active',
//                                 ),
//                                 reload,
//                               ),
//                     ),
//             ),
//           ],
//         ),
//       ],
//     );
//   }
// }

// class _EditTopicDialog extends StatefulWidget {
//   const _EditTopicDialog({required this.topic});

//   final Map<String, dynamic> topic;

//   @override
//   State<_EditTopicDialog> createState() => _EditTopicDialogState();
// }

// class _EditTopicDialogState extends State<_EditTopicDialog> {
//   late final _name = TextEditingController(
//     text: '${widget.topic['topicName']}',
//   );
//   late final _description = TextEditingController(
//     text: '${widget.topic['description'] ?? ''}',
//   );

//   @override
//   void dispose() {
//     _name.dispose();
//     _description.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return AlertDialog(
//       title: const Text('Edit Topic'),
//       content: SingleChildScrollView(
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             const SizedBox(height: 4),
//             TextField(
//               controller: _name,
//               maxLength: 200,
//               decoration: attendanceInput('Topic name'),
//               onChanged: (_) => setState(() {}),
//             ),
//             const SizedBox(height: 10),
//             TextField(
//               controller: _description,
//               maxLength: 500,
//               decoration: attendanceInput('Description (optional)'),
//             ),
//           ],
//         ),
//       ),
//       actions: [
//         TextButton(
//           onPressed: () => Navigator.pop(context),
//           child: const Text('Cancel', style: TextStyle(color: kAttMuted)),
//         ),
//         TextButton(
//           onPressed: _name.text.trim().isEmpty
//               ? null
//               : () => Navigator.pop(context, (
//                     name: _name.text.trim(),
//                     description: _description.text.trim(),
//                   )),
//           child: const Text('Save Changes'),
//         ),
//       ],
//     );
//   }
// }

// /// Optional topic names inside the "Add Subject" form. The form owns the
// /// controllers: it reads them when saving and disposes them.
// class TopicListInput extends StatefulWidget {
// const TopicListInput({
//     super.key,
//     required this.controllers,
//     this.enabled = true,
//     required InputDecoration Function(String hint) decoration,
//   });
//   final List<TextEditingController> controllers;
//   final bool enabled;

//   @override
//   State<TopicListInput> createState() => _TopicListInputState();
// }

// class _TopicListInputState extends State<TopicListInput> {
//   void _add() {
//     setState(() => widget.controllers.add(TextEditingController()));
//   }

//   void _removeAt(int index) {
//     final removed = widget.controllers[index];
//     setState(() => widget.controllers.removeAt(index));
//     // Dispose only after its text field has left the screen.
//     WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         const SectionTitle('Topics (optional)'),
//         for (var i = 0; i < widget.controllers.length; i++)
//           Padding(
//             key: ObjectKey(widget.controllers[i]),
//             padding: const EdgeInsets.only(bottom: 8),
//             child: Row(
//               children: [
//                 Expanded(
//                   child: TextField(
//                     controller: widget.controllers[i],
//                     enabled: widget.enabled,
//                     maxLength: 200,
//                     decoration: attendanceInput('Topic ${i + 1}'),
//                   ),
//                 ),
//                 IconButton(
//                   tooltip: 'Remove topic',
//                   color: kAttDanger,
//                   onPressed: widget.enabled ? () => _removeAt(i) : null,
//                   icon: const Icon(Icons.close),
//                 ),
//               ],
//             ),
//           ),
//         SecondaryButton(
//           label: '+ Add Topic',
//           onPressed: widget.enabled ? _add : null,
//         ),
//       ],
//     );
//   }
// }
