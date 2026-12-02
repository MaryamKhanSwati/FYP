
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:house_of_tutor/StudentHome.dart';
import 'package:house_of_tutor/StudentAddCourses.dart';
import 'package:house_of_tutor/StudentCourses.dart';
import 'package:house_of_tutor/StudentDrawer.dart';
import 'package:house_of_tutor/services/api_client.dart';

class StudentAllClasses extends StatefulWidget {
  const StudentAllClasses({super.key});

  @override
  State<StudentAllClasses> createState() => _StudentAllClassesState();
}

class _StudentAllClassesState extends State<StudentAllClasses> {
  // ============================================================
  // COLORS
  // ============================================================

  static const Color primaryColor = Color(0xff009688);
  static const Color backgroundColor = Color(0xffF5F7FA);
  static const Color textColor = Color(0xff263238);

  static const String logoPath = 'assets/images/logo.png';

  // ============================================================
  // VARIABLES
  // ============================================================

  bool isLoading = true;
  bool isSubmitting = false;

  List<dynamic> classesList = [];

  String errorMessage = '';

  final GlobalKey<ScaffoldState> _scaffoldKey =
      GlobalKey<ScaffoldState>();

  int selectedIndex = 3;

  @override
  void initState() {
    super.initState();
    fetchStudentClasses();
  }

  // ============================================================
  // BOTTOM NAVIGATION
  // ============================================================

  void onTapBottom(int index) {
    if (index == selectedIndex) return;

    Widget? screen;

    switch (index) {
      case 0:
        screen = const StudentHome();
        break;

      case 1:
        screen = const StudentAddCourses();
        break;

      case 2:
        screen = const StudentCourses();
        break;

      case 3:
        return;
    }

    if (screen == null) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => screen!),
    );
  }

  // ============================================================
  // HELPER METHODS
  // ============================================================

  String _text(dynamic value, [String fallback = '']) {
    if (value == null) return fallback;

    final String result = value.toString().trim();

    if (result.isEmpty || result.toLowerCase() == 'null') {
      return fallback;
    }

    return result;
  }

  int? _toInt(dynamic value) {
    if (value == null) return null;

    if (value is int) return value;

    if (value is num) return value.toInt();

    return int.tryParse(value.toString());
  }

  String _formatDate(dynamic value) {
    final String date = _text(value);

    if (date.isEmpty) return 'Not scheduled';

    try {
      final DateTime parsed = DateTime.parse(date);

      return '${parsed.day.toString().padLeft(2, '0')} '
          '${_monthName(parsed.month)} ${parsed.year}';
    } catch (_) {
      return date;
    }
  }

  String _monthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr',
      'May', 'Jun', 'Jul', 'Aug',
      'Sep', 'Oct', 'Nov', 'Dec'
    ];

    return months[month - 1];
  }

  String _formatStatus(dynamic value) {
    final String status = _text(value, 'Accepted');

    return status.replaceAllMapped(
      RegExp(r'(?<=[a-z])(?=[A-Z])'),
      (match) => ' ',
    ).toUpperCase();
  }

  String _formatRequestType(dynamic value) {
    final String type = _text(value, 'Normal');

    return type.replaceAllMapped(
      RegExp(r'(?<=[a-z])(?=[A-Z])'),
      (match) => ' ',
    );
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;

    try {
      return DateTime.parse(value.toString()).toLocal();
    } catch (_) {
      return null;
    }
  }

  // ============================================================
  // SNACKBAR
  // ============================================================

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? Colors.red.shade700
            : primaryColor,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ============================================================
  // FETCH STUDENT CLASSES
  //
  // GET /api/Student/all-classes
  // ============================================================

  Future<void> fetchStudentClasses() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      final response = await ApiClient.get(
        '/api/Student/all-classes',
      );

      debugPrint('ALL CLASSES STATUS: ${response.statusCode}');
      debugPrint('ALL CLASSES BODY: ${response.body}');

      if (!mounted) return;

      if (response.statusCode >= 200 &&
          response.statusCode < 300) {
        final dynamic decoded =
            await ApiClient.decodeJson(response);

        if (!mounted) return;

        List<dynamic> items = [];

        if (decoded is Map) {
          if (decoded['data'] is List) {
            items = decoded['data'];
          } else if (decoded['success'] == true) {
            items = [];
          } else {
            errorMessage = _text(
              decoded['message'],
              'Unable to load student classes.',
            );
          }
        } else if (decoded is List) {
          items = decoded;
        }

        setState(() {
          classesList = items;
          isLoading = false;
        });
      } else {
        setState(() {
          classesList = [];
          errorMessage =
              ApiClient.messageFromBody(response.body) ??
              'Failed to load classes.';
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('FETCH CLASSES ERROR: $e');

      if (!mounted) return;

      setState(() {
        classesList = [];
        errorMessage = 'Unable to connect to the server.';
        isLoading = false;
      });
    }
  }

  // ============================================================
  // LOGO
  // ============================================================

  Widget buildLogo() {
    return Image.asset(
      logoPath,
      height: 34,
      width: 34,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: primaryColor.withOpacity(0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.school,
            color: primaryColor,
            size: 21,
          ),
        );
      },
    );
  }

  // ============================================================
  // GET AVAILABLE SLOTS
  //
  // GET:
  // /api/Student/available-slots/{requestId}/{requestType}
  //
  // requestType:
  // Reschedule OR Preschedule
  //
  // RESPONSE:
  // {
  //   "requestId": 1,
  //   "requestType": "Reschedule",
  //   "originalClassDate": "2026-12-10",
  //   "originalDay": "Thursday",
  //   "totalAvailableSlots": 2,
  //   "availableSlots": [
  //     {
  //       "day": "Thursday",
  //       "time": "10:00-11:00 am",
  //       "classDate": "2026-12-17T00:00:00"
  //     }
  //   ]
  // }
  // ============================================================

  Future<void> showActionBottomSheet(
    int requestId,
    String actionType,
  ) async {
    if (isSubmitting) return;

    final String requestType =
        actionType == 'Reschedule'
            ? 'Reschedule'
            : 'Preschedule';

    try {
      _showMessage('Loading available slots...');

      final response = await ApiClient.get(
        '/api/Student/available-slots/$requestId/$requestType',
      );

      debugPrint(
        'AVAILABLE SLOTS STATUS: ${response.statusCode}',
      );

      debugPrint(
        'AVAILABLE SLOTS BODY: ${response.body}',
      );

      if (!mounted) return;

      if (response.statusCode >= 200 &&
          response.statusCode < 300) {
        final dynamic decoded =
            await ApiClient.decodeJson(response);

        if (!mounted) return;

        List<dynamic> slots = [];

        String originalDay = '';
        String originalDate = '';
        int totalAvailableSlots = 0;

        if (decoded is Map) {
          // IMPORTANT:
          // New backend returns availableSlots,
          // NOT data or a direct List.

          if (decoded['availableSlots'] is List) {
            slots = decoded['availableSlots'];
          } else if (decoded['data'] is List) {
            slots = decoded['data'];
          }

          originalDay = _text(decoded['originalDay']);

          originalDate = _formatDate(
            decoded['originalClassDate'],
          );

          totalAvailableSlots =
              _toInt(decoded['totalAvailableSlots']) ??
              slots.length;
        } else if (decoded is List) {
          slots = decoded;
          totalAvailableSlots = slots.length;
        }

        // Keep only valid slot objects with actual dates.
        slots = slots.where((slot) {
          if (slot is! Map) return false;

          return _text(slot['day']).isNotEmpty &&
              _text(slot['time']).isNotEmpty &&
              _parseDate(slot['classDate']) != null;
        }).toList();

        if (!mounted) return;

        ScaffoldMessenger.of(context).hideCurrentSnackBar();

        _showAvailableSlotsSheet(
          requestId: requestId,
          actionType: requestType,
          slots: slots,
          originalDay: originalDay,
          originalDate: originalDate,
          totalAvailableSlots: totalAvailableSlots,
        );
      } else {
        _showMessage(
          ApiClient.messageFromBody(response.body) ??
              'Unable to fetch available slots.',
          isError: true,
        );
      }
    } catch (e) {
      debugPrint('AVAILABLE SLOTS ERROR: $e');

      if (!mounted) return;

      _showMessage(
        'Error loading available slots. Please try again.',
        isError: true,
      );
    }
  }

  // ============================================================
  // AVAILABLE SLOTS BOTTOM SHEET
  //
  // Uses classDate returned by backend.
  // No manual date picker is required.
  // ============================================================

  void _showAvailableSlotsSheet({
    required int requestId,
    required String actionType,
    required List<dynamic> slots,
    required String originalDay,
    required String originalDate,
    required int totalAvailableSlots,
  }) {
    final bool isReschedule = actionType == 'Reschedule';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(26),
                ),
              ),
              child: Column(
                children: [
                  // DRAG HANDLE

                  const SizedBox(height: 12),

                  Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  // HEADER

                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      20, 18, 12, 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          height: 46,
                          width: 46,
                          decoration: BoxDecoration(
                            color: primaryColor.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(
                            isReschedule
                                ? Icons.event_repeat
                                : Icons.event_available,
                            color: primaryColor,
                            size: 24,
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                isReschedule
                                    ? 'Re-Schedule Class'
                                    : 'Pre-Schedule Class',
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),

                              const SizedBox(height: 3),

                              Text(
                                isReschedule
                                    ? 'Choose a later available date.'
                                    : 'Choose an earlier available date.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),

                        IconButton(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                          },
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),

                  // ORIGINAL CLASS INFORMATION

                  if (originalDate.isNotEmpty ||
                      originalDay.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 20,
                      ),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: const Color(0xffF5F7FA),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: Colors.grey.shade200,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_month,
                            color: primaryColor,
                            size: 20,
                          ),

                          const SizedBox(width: 10),

                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Original Class',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                  ),
                                ),

                                const SizedBox(height: 3),

                                Text(
                                  [
                                    if (originalDay.isNotEmpty)
                                      originalDay,
                                    if (originalDate.isNotEmpty)
                                      originalDate,
                                  ].join(' • '),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: textColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  // AVAILABLE COUNT

                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      20, 18, 20, 12,
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Available Time Slots',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                        ),

                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: primaryColor.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$totalAvailableSlots Available',
                            style: const TextStyle(
                              color: primaryColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // SLOT LIST

                  Expanded(
                    child: slots.isEmpty
                        ? _buildNoSlots()
                        : ListView.builder(
                            controller: scrollController,
                            padding: const EdgeInsets.fromLTRB(
                              20, 0, 20, 20,
                            ),
                            itemCount: slots.length,
                            itemBuilder: (context, index) {
                              final Map slot =
                                  slots[index] as Map;

                              final String slotDay =
                                  _text(slot['day']);

                              final String slotTime =
                                  _text(slot['time']);

                              final DateTime? slotDate =
                                  _parseDate(slot['classDate']);

                              if (slotDate == null) {
                                return const SizedBox.shrink();
                              }

                              return _buildAvailableSlotCard(
                                day: slotDay,
                                time: slotTime,
                                date: slotDate,
                                index: index,
                                onSelect: () async {
                                  // Close sheet before submitting.
                                  Navigator.pop(sheetContext);

                                  await submitScheduleRequest(
                                    requestId,
                                    slotDay,
                                    slotTime,
                                    slotDate,
                                    actionType,
                                  );
                                },
                              );
                            },
                          ),
                  ),

                  // BOTTOM CANCEL BUTTON

                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      20, 8, 20, 18,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.grey.shade800,
                          side: BorderSide(
                            color: Colors.grey.shade300,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ============================================================
  // AVAILABLE SLOT CARD
  // ============================================================

  Widget _buildAvailableSlotCard({
    required String day,
    required String time,
    required DateTime date,
    required int index,
    required VoidCallback onSelect,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: primaryColor.withOpacity(0.18),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.09),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.calendar_today,
                  color: primaryColor,
                  size: 22,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      day,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: textColor,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      _formatDate(date.toIso8601String()),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.09),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'AVAILABLE',
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),

          Row(
            children: [
              Icon(
                Icons.access_time,
                size: 18,
                color: Colors.grey.shade600,
              ),

              const SizedBox(width: 7),

              Expanded(
                child: Text(
                  time,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: textColor,
                  ),
                ),
              ),

              SizedBox(
                height: 38,
                child: ElevatedButton(
                  onPressed: onSelect,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Select',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: 5),
                      Icon(
                        Icons.arrow_forward,
                        size: 15,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // NO AVAILABLE SLOTS
  // ============================================================

  Widget _buildNoSlots() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 80,
              width: 80,
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.09),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.event_busy,
                size: 38,
                color: Colors.orange.shade700,
              ),
            ),

            const SizedBox(height: 18),

            const Text(
              'No Available Slots',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'There are currently no common available dates '
              'and times for you and your tutor.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // SUBMIT RE-SCHEDULE / PRE-SCHEDULE
  //
  // POST /api/Student/create-reschedule
  // POST /api/Student/create-preschedule
  //
  // BODY:
  // {
  //   "parentRequestId": 1,
  //   "day": "Thursday",
  //   "time": "10:00-11:00 am",
  //   "newClassDate": "2026-12-17T00:00:00.000"
  // }
  // ============================================================

  Future<void> submitScheduleRequest(
    int parentRequestId,
    String day,
    String time,
    DateTime newDate,
    String actionType,
  ) async {
    if (isSubmitting) return;

    setState(() {
      isSubmitting = true;
    });

    try {
      final bool isReschedule =
          actionType == 'Reschedule';

      final String endpoint = isReschedule
          ? '/api/Student/create-reschedule'
          : '/api/Student/create-preschedule';

      // Send exact date returned by backend.
      // Do not convert it to UTC or change its weekday.

      final String formattedDate =
          '${newDate.year.toString().padLeft(4, '0')}-'
          '${newDate.month.toString().padLeft(2, '0')}-'
          '${newDate.day.toString().padLeft(2, '0')}T00:00:00';

      final Map<String, dynamic> requestBody = {
        'parentRequestId': parentRequestId,
        'day': day,
        'time': time,
        'newClassDate': formattedDate,
      };

      debugPrint('===================================');
      debugPrint('SUBMIT $actionType');
      debugPrint('ENDPOINT: $endpoint');
      debugPrint('REQUEST BODY: ${jsonEncode(requestBody)}');
      debugPrint('===================================');

      final response = await ApiClient.post(
        endpoint,
        requestBody,
      );

      debugPrint(
        '$actionType STATUS: ${response.statusCode}',
      );

      debugPrint(
        '$actionType RESPONSE: ${response.body}',
      );

      if (!mounted) return;

      dynamic decoded;

      try {
        decoded = await ApiClient.decodeJson(response);
      } catch (_) {
        decoded = null;
      }

      if (!mounted) return;

      if (response.statusCode >= 200 &&
          response.statusCode < 300) {
        final String message = decoded is Map
            ? _text(
                decoded['message'],
                isReschedule
                    ? 'Re-Schedule request sent successfully.'
                    : 'Pre-Schedule request sent successfully.',
              )
            : isReschedule
                ? 'Re-Schedule request sent successfully.'
                : 'Pre-Schedule request sent successfully.';

        _showMessage(message);

        // Refresh original class list.
        await fetchStudentClasses();
      } else {
        String message;

        if (decoded is Map) {
          message = _text(
            decoded['message'],
            _text(
              decoded['title'],
              'Unable to submit schedule request.',
            ),
          );
        } else if (decoded is String &&
            decoded.isNotEmpty) {
          message = decoded;
        } else {
          message =
              ApiClient.messageFromBody(response.body) ??
              'Unable to submit schedule request.';
        }

        _showMessage(message, isError: true);
      }
    } catch (e) {
      debugPrint('SUBMIT $actionType ERROR: $e');

      if (!mounted) return;

      _showMessage(
        'Something went wrong while submitting your request.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  // ============================================================
  // CLASS INFORMATION ROW
  // ============================================================

  Widget _buildInfoRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 18,
            color: Colors.grey.shade500,
          ),

          const SizedBox(width: 10),

          SizedBox(
            width: 78,
            child: Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // STATUS BADGE
  // ============================================================

  Widget _buildStatusBadge(String status) {
    final String normalized = status.toLowerCase();

    Color color = Colors.blue;
    Color background = Colors.blue.shade50;

    if (normalized.contains('accepted')) {
      color = Colors.green.shade800;
      background = Colors.green.shade50;
    } else if (normalized.contains('pending') ||
        normalized.contains('requested')) {
      color = Colors.orange.shade800;
      background = Colors.orange.shade50;
    } else if (normalized.contains('reject')) {
      color = Colors.red.shade800;
      background = Colors.red.shade50;
    } else if (normalized.contains('cancel') ||
        normalized.contains('expire')) {
      color = Colors.grey.shade700;
      background = Colors.grey.shade100;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ============================================================
  // ACTION BUTTON
  // ============================================================

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      height: 43,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          backgroundColor: primaryColor.withOpacity(0.055),
          side: BorderSide(
            color: primaryColor.withOpacity(0.25),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        icon: Icon(icon, size: 17),
        label: Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // CLASS CARD
  // ============================================================

  Widget _buildRequestCard(dynamic cls) {
    if (cls is! Map) {
      return const SizedBox.shrink();
    }

    final int? requestId = _toInt(cls['request_id']);

    final String courseName =
        _text(cls['course_name'], 'Course');

    final String tutorName =
        _text(cls['tutor_name'], 'Tutor');

    final String classDate =
        _formatDate(cls['class_date']);

    final String day =
        _text(cls['day']);

    final String time =
        _text(cls['time'], 'Not set');

    final String status =
        _formatStatus(cls['status']);

    final String requestType =
        _formatRequestType(cls['request_type']);

    // Only allow schedule changes for accepted classes.
    final bool canReschedule =
        _text(cls['status']).toLowerCase() == 'accepted' &&
        requestId != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: Colors.grey.shade100,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // COURSE HEADER

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: primaryColor,
                  size: 23,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      courseName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      '$requestType Class',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 6),

              _buildStatusBadge(status),
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 15),
            child: Divider(height: 1),
          ),

          // TUTOR

          _buildInfoRow(
            icon: Icons.person_outline,
            title: 'Tutor',
            value: tutorName,
          ),

          // DATE

          _buildInfoRow(
            icon: Icons.calendar_month_outlined,
            title: 'Date',
            value: day.isEmpty
                ? classDate
                : '$classDate ($day)',
          ),

          // TIME

          _buildInfoRow(
            icon: Icons.access_time_rounded,
            title: 'Time',
            value: time,
          ),

          // REQUEST ID

          if (requestId != null)
            _buildInfoRow(
              icon: Icons.confirmation_number_outlined,
              title: 'Request ID',
              value: '#$requestId',
            ),

          const SizedBox(height: 6),

          // SCHEDULE ACTIONS

          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  icon: Icons.event_repeat,
                  label: 'Re-Schedule',
                  onPressed: canReschedule
                      ? () {
                          showActionBottomSheet(
                            requestId!,
                            'Reschedule',
                          );
                        }
                      : null,
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: _buildActionButton(
                  icon: Icons.event_available,
                  label: 'Pre-Schedule',
                  onPressed: canReschedule
                      ? () {
                          showActionBottomSheet(
                            requestId!,
                            'Preschedule',
                          );
                        }
                      : null,
                ),
              ),
            ],
          ),

          if (!canReschedule)
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Text(
                'Schedule changes are available for accepted classes.',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey.shade500,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 105),

        Icon(
          Icons.calendar_month_outlined,
          size: 65,
          color: Colors.grey.shade300,
        ),

        const SizedBox(height: 18),

        const Center(
          child: Text(
            'No Classes Found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ),

        const SizedBox(height: 8),

        Center(
          child: Text(
            'Your accepted classes will appear here.',
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade500,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // ERROR STATE
  // ============================================================

  Widget _buildErrorState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 105),

        Icon(
          Icons.cloud_off_outlined,
          size: 60,
          color: Colors.grey.shade400,
        ),

        const SizedBox(height: 16),

        const Center(
          child: Text(
            'Unable to Load Classes',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 17,
              color: textColor,
            ),
          ),
        ),

        const SizedBox(height: 8),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 25),
          child: Text(
            errorMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
        ),

        const SizedBox(height: 18),

        Center(
          child: ElevatedButton.icon(
            onPressed: fetchStudentClasses,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // BODY
  // ============================================================

  Widget _buildBody() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: primaryColor,
        ),
      );
    }

    if (errorMessage.isNotEmpty &&
        classesList.isEmpty) {
      return _buildErrorState();
    }

    if (classesList.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 15),
      itemCount: classesList.length,
      itemBuilder: (context, index) {
        return _buildRequestCard(classesList[index]);
      },
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: backgroundColor,

      drawer: const StudentDrawer(),

      // ========================================================
      // APP BAR
      // ========================================================

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,

        leading: IconButton(
          icon: const Icon(
            Icons.menu_rounded,
            color: textColor,
          ),
          onPressed: () {
            _scaffoldKey.currentState?.openDrawer();
          },
        ),

        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            buildLogo(),

            const SizedBox(width: 8),

            const Text(
              'House of Tutor',
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
          ],
        ),

        actions: [
          IconButton(
            onPressed: fetchStudentClasses,
            icon: const Icon(
              Icons.refresh_rounded,
              color: primaryColor,
            ),
            tooltip: 'Refresh',
          ),
        ],
      ),

      // ========================================================
      // BODY
      // ========================================================

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            18, 18, 18, 0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // PAGE HEADER

              const Text(
                'Your Classes',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                'Manage your tutoring sessions and schedules.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),

              const SizedBox(height: 17),

              // CLASS COUNT

              if (!isLoading && classesList.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: Colors.grey.shade100,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.school_outlined,
                        color: primaryColor,
                        size: 21,
                      ),

                      const SizedBox(width: 10),

                      const Expanded(
                        child: Text(
                          'Total Classes',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                      ),

                      Text(
                        '${classesList.length}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 15),

              // CLASSES LIST

              Expanded(
                child: RefreshIndicator(
                  color: primaryColor,
                  onRefresh: fetchStudentClasses,
                  child: _buildBody(),
                ),
              ),
            ],
          ),
        ),
      ),

      // ========================================================
      // BOTTOM NAVIGATION
      // ========================================================

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        elevation: 10,
        selectedItemColor: primaryColor,
        unselectedItemColor: Colors.grey.shade500,
        selectedFontSize: 11,
        unselectedFontSize: 10,
        onTap: onTapBottom,

        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today_outlined),
            activeIcon: Icon(Icons.calendar_today),
            label: 'Schedule',
          ),

          BottomNavigationBarItem(
            icon: Icon(Icons.add_box_outlined),
            activeIcon: Icon(Icons.add_box),
            label: 'Add Courses',
          ),

          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book_outlined),
            activeIcon: Icon(Icons.menu_book),
            label: 'My Courses',
          ),

          BottomNavigationBarItem(
            icon: Icon(Icons.class_outlined),
            activeIcon: Icon(Icons.class_),
            label: 'Classes',
          ),
        ],
      ),
    );
  }
}
