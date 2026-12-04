
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:house_of_tutor/services/api_client.dart';

class TutorCourseMarkAsDone extends StatefulWidget {
  const TutorCourseMarkAsDone({super.key});

  @override
  State<TutorCourseMarkAsDone> createState() =>
      _TutorCourseMarkAsDoneState();
}

class _TutorCourseMarkAsDoneState
    extends State<TutorCourseMarkAsDone> {

  // =========================================================
  // COLORS
  // =========================================================

  final Color primaryColor = const Color(0xFF009688);
  final Color backgroundColor = const Color(0xFFF5F7FA);

  // =========================================================
  // STATE VARIABLES
  // =========================================================

  bool isLoading = false;
  bool isSubmitting = false;

  List<dynamic> coursesList = [];

  @override
  void initState() {
    super.initState();
    fetchCoursesForMarkDone();
  }

  // =========================================================
  // SAFE JSON DECODING
  // =========================================================

  dynamic _decodeResponse(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return body;
    }
  }

  // =========================================================
  // GET API MESSAGE
  // =========================================================

  String _getErrorMessage(
    dynamic decoded,
    String fallback,
  ) {
    if (decoded is Map) {
      final message =
          decoded['message'] ??
          decoded['Message'] ??
          decoded['error'] ??
          decoded['title'];

      if (message != null &&
          message.toString().trim().isNotEmpty) {
        return message.toString();
      }

      // Handle ASP.NET validation response.
      final errors = decoded['errors'];

      if (errors is Map) {
        final messages = <String>[];

        for (final value in errors.values) {
          if (value is List) {
            messages.addAll(
              value.map((e) => e.toString()),
            );
          } else {
            messages.add(value.toString());
          }
        }

        if (messages.isNotEmpty) {
          return messages.join('\n');
        }
      }
    }

    if (decoded is String &&
        decoded.trim().isNotEmpty) {
      return decoded;
    }

    return fallback;
  }

  // =========================================================
  // GET INTEGER SAFELY
  // =========================================================

  int _getInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  // =========================================================
  // GET DECIMAL SAFELY
  // =========================================================

  double _getDouble(dynamic value) {
    if (value is num) return value.toDouble();

    return double.tryParse(
          value?.toString() ?? '',
        ) ??
        0.0;
  }

  // =========================================================
  // GET STRING SAFELY
  // =========================================================

  String _getString(
    dynamic value, [
    String fallback = '',
  ]) {
    if (value == null) return fallback;

    return value.toString();
  }

  // =========================================================
  // GET BOOLEAN SAFELY
  // =========================================================

  bool _getBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;

    return value?.toString().toLowerCase() == 'true';
  }

  // =========================================================
  // FETCH COURSES API
  //
  // GET:
  // /api/Tutor/my-courses-for-mark-as-done
  // =========================================================

  Future<void> fetchCoursesForMarkDone() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      final response = await ApiClient.get(
        "/api/Tutor/my-courses-for-mark-as-done",
      );

      debugPrint(
        "COURSES STATUS: ${response.statusCode}",
      );

      debugPrint(
        "COURSES RESPONSE: ${response.body}",
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final decoded = _decodeResponse(
          utf8.decode(response.bodyBytes),
        );

        List<dynamic> result = [];

        if (decoded is List) {
          result = decoded;
        } else if (decoded is Map) {
          final data =
              decoded['data'] ??
              decoded['courses'];

          if (data is List) {
            result = data;
          }
        }

        setState(() {
          coursesList = result;
        });
      } else {
        final decoded = _decodeResponse(
          utf8.decode(response.bodyBytes),
        );

        _showMessage(
          _getErrorMessage(
            decoded,
            "Failed to load courses (${response.statusCode}).",
          ),
          isError: true,
        );
      }
    } catch (e) {
      debugPrint("FETCH COURSES ERROR: $e");

      if (!mounted) return;

      _showMessage(
        "Error loading courses: $e",
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // =========================================================
  // GET STUDENT ID
  // =========================================================

  int _getStudentId(Map item) {
    return _getInt(
      item['student_id'] ??
          item['studentId'] ??
          item['StudentId'],
    );
  }

  // =========================================================
  // GET COURSE ID
  // =========================================================

  int _getCourseId(Map item) {
    return _getInt(
      item['course_id'] ??
          item['courseId'] ??
          item['CourseId'],
    );
  }

  // =========================================================
  // SHOW COURSE COMPLETION DIALOG
  // =========================================================

  Future<void> _showMarkDoneDialog(
    int studentId,
    int courseId,
    String courseName,
  ) async {
    if (isSubmitting) return;

    final TextEditingController gradeController =
        TextEditingController();

    final String? grade = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),

          title: const Text(
            "Finalize Course",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 19,
            ),
          ),

          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                courseName,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 14),

              const Text(
                "Enter the student's final grade.",
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey,
                ),
              ),

              const SizedBox(height: 10),

              TextField(
                controller: gradeController,
                textCapitalization:
                    TextCapitalization.characters,
                decoration: InputDecoration(
                  hintText: "Example: A, B, A+",
                  prefixIcon: const Icon(
                    Icons.grade_outlined,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: primaryColor,
                      width: 1.5,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.orange,
                      size: 19,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "The course can only be finalized after all required classes have been completed.",
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.black87,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text(
                "Cancel",
                style: TextStyle(
                  color: Colors.grey,
                ),
              ),
            ),

            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  gradeController.text.trim(),
                );
              },
              child: const Text(
                "Finalize Course",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );

    gradeController.dispose();

    if (grade == null) return;

    await markCourseDone(
      studentId,
      courseId,
      grade,
    );
  }

  // =========================================================
  // MARK COURSE DONE API
  //
  // POST:
  // /api/Tutor/mark-course-done
  //
  // BODY:
  // {
  //   "studentId": 1,
  //   "courseId": 1,
  //   "grade": "A"
  // }
  // =========================================================

  Future<void> markCourseDone(
    int studentId,
    int courseId,
    String grade,
  ) async {
    if (isSubmitting) return;

    if (studentId <= 0 || courseId <= 0) {
      _showMessage(
        "Invalid student or course information.",
        isError: true,
      );
      return;
    }

    if (!mounted) return;

    setState(() {
      isSubmitting = true;
    });

    try {
      final requestBody = {
        "studentId": studentId,
        "courseId": courseId,
        "grade": grade.trim().toUpperCase(),
      };

      debugPrint(
        "MARK COURSE DONE REQUEST: $requestBody",
      );

      final response = await ApiClient.post(
        "/api/Tutor/mark-course-done",
        requestBody,
      );

      debugPrint(
        "MARK COURSE DONE STATUS: ${response.statusCode}",
      );

      debugPrint(
        "MARK COURSE DONE RESPONSE: ${response.body}",
      );

      if (!mounted) return;

      final decoded = _decodeResponse(
        utf8.decode(response.bodyBytes),
      );

      // =====================================================
      // SUCCESS RESPONSE
      // =====================================================

      if (response.statusCode == 200) {
        final message = _getErrorMessage(
          decoded,
          "Course finalized successfully.",
        );

        // Get fee calculation from backend.
        final Map result = decoded is Map
            ? decoded
            : {};

        final double totalHours = _getDouble(
          result['totalHours'] ??
              result['total_hours'],
        );

        final double hourlyRate = _getDouble(
          result['hourlyRate'] ??
              result['hourly_rate'],
        );

        final double totalFee = _getDouble(
          result['totalFee'] ??
              result['total_fee'],
        );

        final int completedClasses = _getInt(
          result['completed_classes'] ??
              result['completedClasses'],
        );

        final int totalClasses = _getInt(
          result['total_classes'] ??
              result['totalClasses'],
        );

        // Refresh course list after successful completion.
        await fetchCoursesForMarkDone();

        if (!mounted) return;

        // Display successful completion details.
        await _showCompletionResult(
          message: message,
          completedClasses: completedClasses,
          totalClasses: totalClasses,
          totalHours: totalHours,
          hourlyRate: hourlyRate,
          totalFee: totalFee,
        );
      }

      // =====================================================
      // BACKEND VALIDATION ERRORS
      // =====================================================

      else {
        final message = _getErrorMessage(
          decoded,
          "Failed to finalize course (${response.statusCode}).",
        );

        _showBackendValidationError(
          message,
          decoded,
        );
      }
    } catch (e) {
      debugPrint("MARK COURSE DONE ERROR: $e");

      if (!mounted) return;

      _showMessage(
        "Error finalizing course: $e",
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

  // =========================================================
  // BACKEND VALIDATION ERROR DETAILS
  // =========================================================

  void _showBackendValidationError(
    String message,
    dynamic decoded,
  ) {
    String details = message;

    if (decoded is Map) {
      final int completed = _getInt(
        decoded['completed_classes'],
      );

      final int required = _getInt(
        decoded['required_classes'],
      );

      final int remaining = _getInt(
        decoded['remaining_classes'],
      );

      final String planStatus = _getString(
        decoded['plan_status'],
      );

      if (decoded.containsKey('remaining_classes')) {
        details +=
            "\n\nCompleted Classes: $completed"
            "\nRequired Classes: $required"
            "\nRemaining Classes: $remaining";
      } else if (decoded.containsKey('plan_status')) {
        details += "\n\nPlan Status: $planStatus";
      }
    }

    _showMessage(
      details,
      isError: true,
      duration: 6,
    );
  }

  // =========================================================
  // SUCCESS RESULT DIALOG
  // =========================================================

  Future<void> _showCompletionResult({
    required String message,
    required int completedClasses,
    required int totalClasses,
    required double totalHours,
    required double hourlyRate,
    required double totalFee,
  }) async {
    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),

          title: Row(
            children: [
              Icon(
                Icons.check_circle,
                color: primaryColor,
                size: 27,
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  "Course Finalized",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 18),

                _resultRow(
                  "Completed Classes",
                  totalClasses > 0
                      ? "$completedClasses / $totalClasses"
                      : "$completedClasses",
                ),

                const Divider(height: 20),

                _resultRow(
                  "Total Teaching Hours",
                  "${totalHours.toStringAsFixed(2)} hours",
                ),

                const Divider(height: 20),

                _resultRow(
                  "Hourly Rate",
                  "Rs. ${hourlyRate.toStringAsFixed(2)}",
                ),

                const Divider(height: 20),

                _resultRow(
                  "Total Course Fee",
                  "Rs. ${totalFee.toStringAsFixed(2)}",
                  isHighlighted: true,
                ),

                const SizedBox(height: 14),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        color: Color(0xFF00695C),
                        size: 19,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "Your course has been successfully completed.",
                          style: TextStyle(
                            color: Color(0xFF00695C),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text("Done"),
            ),
          ],
        );
      },
    );
  }

  // =========================================================
  // RESULT ROW
  // =========================================================

  Widget _resultRow(
    String title,
    String value, {
    bool isHighlighted = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13,
              color: isHighlighted
                  ? primaryColor
                  : Colors.black87,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  // =========================================================
  // SHOW MESSAGE
  // =========================================================

  void _showMessage(
    String message, {
    required bool isError,
    int duration = 4,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              isError ? Colors.red.shade700 : Colors.green,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: duration),
        ),
      );
  }

  // =========================================================
  // GET STUDENT INITIALS
  // =========================================================

  String _getInitials(String name) {
    if (name.trim().isEmpty) return "S";

    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.length >= 2) {
      return "${parts[0][0]}${parts[1][0]}".toUpperCase();
    }

    return parts[0][0].toUpperCase();
  }

  // =========================================================
  // FORMAT DATE
  // =========================================================

  String _formatDate(String value) {
    if (value.isEmpty || value == "null") {
      return "";
    }

    try {
      final date = DateTime.parse(
        value.length >= 10
            ? value.substring(0, 10)
            : value,
      );

      return "${date.day.toString().padLeft(2, '0')}/"
          "${date.month.toString().padLeft(2, '0')}/"
          "${date.year}";
    } catch (_) {
      return value;
    }
  }

  // =========================================================
  // BUILD COURSE CARD
  // =========================================================

  Widget _buildCourseCard(dynamic data) {
    if (data is! Map) {
      return const SizedBox.shrink();
    }

    final item = data;

    final int studentId = _getStudentId(item);
    final int courseId = _getCourseId(item);

    final String studentName = _getString(
      item['student_name'] ??
          item['studentName'] ??
          item['StudentName'],
      "Student Name",
    );

    final String courseName = _getString(
      item['course_name'] ??
          item['courseName'] ??
          item['CourseName'],
      "Course Name",
    );

    final bool isCompleted = _getBool(
      item['is_completed'] ??
          item['isCompleted'] ??
          item['IsCompleted'],
    );

    final String grade = _getString(
      item['grade'] ??
          item['Grade'],
    );

    final String completedDate = _getString(
      item['completed_date'] ??
          item['completedDate'] ??
          item['CompletedDate'],
    );

    final String formattedDate =
        _formatDate(completedDate);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // STUDENT INFORMATION

          Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: Colors.indigo.shade50,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Center(
                  child: Text(
                    _getInitials(studentName),
                    style: TextStyle(
                      color: Colors.indigo.shade700,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      studentName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Row(
                      children: [
                        Icon(
                          Icons.menu_book_outlined,
                          size: 14,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            courseName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 6),

              _buildStatusBadge(isCompleted),
            ],
          ),

          // COMPLETED COURSE DETAILS

          if (isCompleted &&
              (grade.isNotEmpty ||
                  formattedDate.isNotEmpty)) ...[
            const SizedBox(height: 13),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (grade.isNotEmpty)
                  _buildInfoChip(
                    icon: Icons.star,
                    text: "Grade: $grade",
                    background: Colors.amber.shade50,
                    foreground: Colors.amber.shade800,
                  ),

                if (formattedDate.isNotEmpty)
                  _buildInfoChip(
                    icon: Icons.check_box_outlined,
                    text: "Done: $formattedDate",
                    background: Colors.teal.shade50,
                    foreground: const Color(0xFF00695C),
                  ),
              ],
            ),
          ],

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 13),
            child: Divider(height: 1),
          ),

          // ACTION BUTTON

          SizedBox(
            width: double.infinity,
            child: isCompleted
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.teal.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.teal.shade200,
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          color: Color(0xFF00695C),
                          size: 17,
                        ),
                        SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            "Course Completed Successfully",
                            style: TextStyle(
                              color: Color(0xFF00695C),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      disabledBackgroundColor:
                          Colors.grey.shade400,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),

                    onPressed: isSubmitting ||
                            studentId <= 0 ||
                            courseId <= 0
                        ? null
                        : () => _showMarkDoneDialog(
                              studentId,
                              courseId,
                              courseName,
                            ),

                    child: isSubmitting
                        ? const SizedBox(
                            height: 19,
                            width: 19,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Row(
                            mainAxisAlignment:
                                MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 17,
                              ),
                              SizedBox(width: 7),
                              Text(
                                "Complete Course",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // STATUS BADGE
  // =========================================================

  Widget _buildStatusBadge(bool isCompleted) {
    final Color color = isCompleted
        ? const Color(0xFF00695C)
        : Colors.orange;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: isCompleted
            ? Colors.teal.shade50
            : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isCompleted
                ? Icons.check_circle
                : Icons.hourglass_empty,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            isCompleted ? "Completed" : "Active",
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // INFORMATION CHIP
  // =========================================================

  Widget _buildInfoChip({
    required IconData icon,
    required String text,
    required Color background,
    required Color foreground,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: foreground,
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // EMPTY STATE
  // =========================================================

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 25,
          vertical: 35,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.menu_book_outlined,
              size: 60,
              color: Colors.grey.shade400,
            ),

            const SizedBox(height: 14),

            Text(
              "No courses found",
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 13),

            ElevatedButton.icon(
              onPressed: fetchCoursesForMarkDone,
              icon: const Icon(Icons.refresh),
              label: const Text("Refresh"),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,

        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.black87,
            size: 20,
          ),
          onPressed: () {
            Navigator.pop(context);
          },
        ),

        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 28,
              width: 28,
              decoration: BoxDecoration(
                color: Colors.teal.shade50,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(
                Icons.school,
                color: Color(0xFF00695C),
                size: 18,
              ),
            ),

            const SizedBox(width: 8),

            const Text(
              "House of Tutor",
              style: TextStyle(
                color: Colors.black87,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),

      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER

            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(
                "Mark Course Status",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
              ),
              child: Text(
                "Finalize your courses after completing all required classes.",
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // COURSE LIST

            Expanded(
              child: isLoading
                  ? Center(
                      child: CircularProgressIndicator(
                        color: primaryColor,
                      ),
                    )
                  : coursesList.isEmpty
                      ? RefreshIndicator(
                          color: primaryColor,
                          onRefresh: fetchCoursesForMarkDone,
                          child: ListView(
                            physics:
                                const AlwaysScrollableScrollPhysics(),
                            children: [
                              SizedBox(
                                height:
                                    MediaQuery.of(context).size.height *
                                        0.40,
                                child: _buildEmptyState(),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          color: primaryColor,
                          onRefresh: fetchCoursesForMarkDone,
                          child: ListView.builder(
                            physics:
                                const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            itemCount: coursesList.length,
                            itemBuilder: (context, index) {
                              return _buildCourseCard(
                                coursesList[index],
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
