import 'package:flutter/material.dart';
import 'package:house_of_tutor/services/api_client.dart';

class StudentMyTutor extends StatefulWidget {
  const StudentMyTutor({super.key});

  @override
  State<StudentMyTutor> createState() => _StudentMyTutorState();
}

class _StudentMyTutorState extends State<StudentMyTutor> {
  bool isLoading = true;
  List<dynamic> tutorsList = [];
  String errorMessage = '';

  // ============================================================
  // PROFESSIONAL THEME
  // ============================================================

  static const Color primaryColor = Color(0xFF008F83);
  static const Color darkColor = Color(0xFF173B38);
  static const Color backgroundColor = Color(0xFFF5F8F8);
  static const Color textColor = Color(0xFF263238);
  static const Color secondaryText = Color(0xFF849294);

  @override
  void initState() {
    super.initState();
    fetchMyTutors();
  }

  // ============================================================
  // SAFE CONTROLLER DISPOSE
  // Dispose only AFTER the dialog close animation is finished,
  // and only once. Disposing earlier causes the red error screen.
  // ============================================================

  void _disposeLater(TextEditingController controller) {
    Future.delayed(const Duration(milliseconds: 500), () {
      controller.dispose();
    });
  }

  // ============================================================
  // FETCH MY TUTORS
  // ============================================================

  Future<void> fetchMyTutors() async {
    try {
      if (mounted) {
        setState(() {
          isLoading = true;
          errorMessage = '';
        });
      }

      final response = await ApiClient.get(
        '/api/Student/my-tutors',
      );

      if (response.statusCode == 200) {
        final data = await ApiClient.decodeJson(response);

        if (!mounted) return;

        setState(() {
          tutorsList = data is List ? data : [];
          isLoading = false;
        });
      } else {
        final msg = ApiClient.messageFromBody(response.body) ??
            'Failed to load tutors';

        if (!mounted) return;

        setState(() {
          errorMessage = msg;
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'An error occurred: $e';
        isLoading = false;
      });
    }
  }

  // ============================================================
  // SAVE GRADE
  // ============================================================

  Future<void> saveGrade(int courseId, String grade) async {
    if (grade.trim().isEmpty) {
      _showMessage('Please enter a grade', isError: true);
      return;
    }

    try {
      final response = await ApiClient.post(
        '/api/Student/save-grade',
        {
          'courseId': courseId,
          'grade': grade.trim(),
        },
      );

      if (response.statusCode == 200) {
        await fetchMyTutors();

        if (!mounted) return;

        _showMessage('Grade updated successfully');
      } else {
        final msg = ApiClient.messageFromBody(response.body) ??
            'Failed to save grade';

        if (!mounted) return;

        _showMessage(msg, isError: true);
      }
    } catch (e) {
      if (!mounted) return;

      _showMessage('Error saving grade: $e', isError: true);
    }
  }

  // ============================================================
  // GIVE FEEDBACK
  // ============================================================

  Future<void> giveFeedback(
    int tutorId,
    int courseId,
    int rating,
    String comment,
  ) async {
    try {
      final response = await ApiClient.post(
        '/api/Student/give-feedback',
        {
          'tutorId': tutorId,
          'courseId': courseId,
          'rating': rating,
          'comment': comment.trim(),
        },
      );

      if (response.statusCode == 200) {
        await fetchMyTutors();

        if (!mounted) return;

        _showMessage('Feedback submitted successfully');
      } else {
        final msg = ApiClient.messageFromBody(response.body) ??
            'Failed to submit feedback';

        if (!mounted) return;

        _showMessage(msg, isError: true);
      }
    } catch (e) {
      if (!mounted) return;

      _showMessage('Error: $e', isError: true);
    }
  }

  // ============================================================
  // SNACKBAR
  // ============================================================

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError ? Icons.error_outline : Icons.check_circle_outline,
                color: Colors.white,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: isError ? const Color(0xFFD9534F) : darkColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
  }

  // ============================================================
  // GET INITIALS
  // ============================================================

  String getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.isEmpty || parts.first.isEmpty) return 'T';

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  // ============================================================
  // UPDATE GRADE DIALOG
  // ============================================================

  void showGradeDialog(int courseId, String currentGrade) {
    final controller = TextEditingController(
      text: currentGrade == '-' ? '' : currentGrade,
    );

    showDialog(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _dialogIcon(Icons.school_outlined),
                const SizedBox(height: 20),

                const Text(
                  'Update Grade',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: darkColor,
                  ),
                ),

                const SizedBox(height: 7),

                const Text(
                  'Enter your latest grade for this course.',
                  style: TextStyle(
                    fontSize: 13,
                    color: secondaryText,
                  ),
                ),

                const SizedBox(height: 22),

                _fieldLabel('Your Grade'),

                TextField(
                  controller: controller,
                  textCapitalization: TextCapitalization.characters,
                  decoration: _inputDecoration(
                    hint: 'e.g. A, A+, B',
                    icon: Icons.grade_outlined,
                  ),
                ),

                const SizedBox(height: 24),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          foregroundColor: darkColor,
                          side: const BorderSide(color: Color(0xFFE2EAEA)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          final grade = controller.text.trim();

                          if (grade.isEmpty) {
                            _showMessage(
                              'Please enter a grade',
                              isError: true,
                            );
                            return;
                          }

                          Navigator.pop(dialogContext);

                          saveGrade(courseId, grade);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Save Grade',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ).then((_) {
      _disposeLater(controller);
    });
  }

  // ============================================================
  // FEEDBACK DIALOG
  // ============================================================

  void showFeedbackDialog(int tutorId, int courseId) {
    int rating = 5;

    final commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.white,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 24,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _dialogIcon(Icons.rate_review_outlined),

                    const SizedBox(height: 20),

                    const Text(
                      'Share Your Feedback',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: darkColor,
                      ),
                    ),

                    const SizedBox(height: 7),

                    const Text(
                      'Your feedback helps improve the learning experience.',
                      style: TextStyle(
                        fontSize: 13,
                        color: secondaryText,
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 25),

                    const Text(
                      'How would you rate your tutor?',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Stars: each star is Expanded so the row can
                    // never overflow on small screens.
                    Row(
                      children: List.generate(5, (index) {
                        final starNumber = index + 1;

                        return Expanded(
                          child: IconButton(
                            onPressed: () {
                              setDialogState(() {
                                rating = starNumber;
                              });
                            },
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minHeight: 45,
                            ),
                            icon: Icon(
                              starNumber <= rating
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: const Color(0xFFFFB547),
                              size: 34,
                            ),
                          ),
                        );
                      }),
                    ),

                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF7E9),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          '$rating / 5 Stars',
                          style: const TextStyle(
                            color: Color(0xFFB7791F),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 25),

                    _fieldLabel('Your Comment'),

                    TextField(
                      controller: commentController,
                      maxLines: 4,
                      maxLength: 500,
                      decoration: _inputDecoration(
                        hint: 'Write your experience with this tutor...',
                        icon: Icons.chat_bubble_outline,
                      ).copyWith(
                        alignLabelWithHint: true,
                        counterStyle: const TextStyle(
                          color: secondaryText,
                          fontSize: 11,
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.pop(dialogContext);
                            },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              foregroundColor: darkColor,
                              side: const BorderSide(
                                color: Color(0xFFE2EAEA),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              final comment =
                                  commentController.text.trim();

                              if (comment.isEmpty) {
                                _showMessage(
                                  'Please write a comment',
                                  isError: true,
                                );
                                return;
                              }

                              // Close dialog first, then call API.
                              // Controller is disposed later by .then()
                              Navigator.pop(dialogContext);

                              giveFeedback(
                                tutorId,
                                courseId,
                                rating,
                                comment,
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              minimumSize: const Size(0, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.send_rounded, size: 16),
                                  SizedBox(width: 6),
                                  Text(
                                    'Submit',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).then((_) {
      _disposeLater(commentController);
    });
  }

  // ============================================================
  // DIALOG ICON
  // ============================================================

  Widget _dialogIcon(IconData icon) {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5F3),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Icon(
        icon,
        color: primaryColor,
        size: 27,
      ),
    );
  }

  // ============================================================
  // FIELD LABEL
  // ============================================================

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Text(
        text,
        style: const TextStyle(
          color: textColor,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  // ============================================================
  // INPUT DECORATION
  // ============================================================

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Color(0xFFADB8B8),
        fontSize: 13,
      ),
      prefixIcon: Icon(
        icon,
        color: primaryColor,
        size: 20,
      ),
      filled: true,
      fillColor: const Color(0xFFF7FAFA),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 15,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(
          color: Color(0xFFE5ECEB),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(
          color: primaryColor,
          width: 1.4,
        ),
      ),
    );
  }

  // ============================================================
  // STATUS BADGE
  // ============================================================

  Widget _statusBadge(bool isCompleted) {
    final color = isCompleted
        ? const Color(0xFF269B68)
        : const Color(0xFFD68A32);

    final background = isCompleted
        ? const Color(0xFFEAF7F0)
        : const Color(0xFFFFF5E8);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isCompleted
                ? Icons.check_circle_rounded
                : Icons.access_time_rounded,
            color: color,
            size: 15,
          ),
          const SizedBox(width: 6),
          Text(
            isCompleted ? 'Completed' : 'In Progress',
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // GRADE CONTAINER
  // ============================================================

  Widget _gradeBox(String grade) {
    return Container(
      constraints: const BoxConstraints(
        minWidth: 65,
        maxWidth: 85,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF6F4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFD8EEEA),
        ),
      ),
      child: Column(
        children: [
          const Text(
            'GRADE',
            style: TextStyle(
              color: primaryColor,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            grade,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: darkColor,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TUTOR CARD
  // ============================================================

  Widget _buildTutorCard(dynamic tutor) {
    final String tutorName =
        tutor['tutorName']?.toString() ?? 'Tutor';

    final String courseName =
        tutor['courseName']?.toString() ?? 'Course';

    final String grade =
        tutor['grade']?.toString() ?? '-';

    final bool isCompleted =
        tutor['isCompleted'] == true;

    final bool feedbackGiven =
        tutor['feedbackGiven'] == true;

    final int? courseId =
        int.tryParse(tutor['courseId']?.toString() ?? '');

    final int? tutorId =
        int.tryParse(tutor['tutorId']?.toString() ?? '');

    return Container(
      margin: const EdgeInsets.only(bottom: 17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: const Color(0xFFEDF1F1),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF173B38).withOpacity(0.045),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // TUTOR INFORMATION

            Row(
              children: [
                Container(
                  width: 55,
                  height: 55,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF009688),
                        Color(0xFF17665F),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Center(
                    child: Text(
                      getInitials(tutorName),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 13),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tutorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: darkColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Row(
                        children: [
                          const Icon(
                            Icons.menu_book_rounded,
                            size: 15,
                            color: primaryColor,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              courseName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: secondaryText,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                _gradeBox(grade),
              ],
            ),

            const SizedBox(height: 19),

            const Divider(
              height: 1,
              color: Color(0xFFEDF1F1),
            ),

            const SizedBox(height: 15),

            // COURSE STATUS

            Row(
              children: [
                const Text(
                  'Course Status',
                  style: TextStyle(
                    color: secondaryText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const Spacer(),

                _statusBadge(isCompleted),
              ],
            ),

            const SizedBox(height: 18),

            // ACTION BUTTONS

            LayoutBuilder(
              builder: (context, constraints) {
                final bool compact = constraints.maxWidth < 340;

                return Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: courseId == null
                            ? null
                            : () {
                                showGradeDialog(courseId, grade);
                              },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: primaryColor,
                          side: const BorderSide(
                            color: Color(0xFFB9DDD7),
                          ),
                          minimumSize: const Size(0, 45),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.edit_outlined,
                                size: 17,
                              ),
                              const SizedBox(width: 6),
                              Text(compact ? 'Grade' : 'Update Grade'),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: feedbackGiven
                          ? Container(
                              height: 45,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF6F1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.verified_rounded,
                                      color: Color(0xFF269B68),
                                      size: 17,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'Feedback Given',
                                      style: TextStyle(
                                        color: Color(0xFF269B68),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ElevatedButton(
                              onPressed: tutorId == null ||
                                      courseId == null
                                  ? null
                                  : () {
                                      showFeedbackDialog(
                                        tutorId,
                                        courseId,
                                      );
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                minimumSize: const Size(0, 45),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.star_rounded,
                                      size: 18,
                                    ),
                                    SizedBox(width: 6),
                                    Text('Feedback'),
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // PAGE HEADER
  // ============================================================

  Widget _buildPageHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'My Tutors',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w800,
            color: darkColor,
            letterSpacing: -0.6,
          ),
        ),

        const SizedBox(height: 7),

        const Text(
          'Manage your tutors, track grades and share feedback.',
          style: TextStyle(
            color: secondaryText,
            fontSize: 13,
            height: 1.5,
          ),
        ),

        const SizedBox(height: 19),

        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF087F74),
                Color(0xFF075E57),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(19),
          ),
          child: Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.people_alt_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Your Learning Team',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      '${tutorsList.length} assigned '
                      '${tutorsList.length == 1 ? 'tutor' : 'tutors'}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.auto_awesome_rounded,
                color: Color(0xFFFFD68A),
                size: 23,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 85),

        Center(
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: const Color(0xFFE9F5F3),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Icon(
              Icons.people_outline_rounded,
              color: primaryColor,
              size: 48,
            ),
          ),
        ),

        const SizedBox(height: 23),

        const Center(
          child: Text(
            'No Tutors Yet',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: darkColor,
            ),
          ),
        ),

        const SizedBox(height: 9),

        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 35),
          child: Text(
            'Your assigned tutors will appear here once you have an active course.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: secondaryText,
              fontSize: 13,
              height: 1.6,
            ),
          ),
        ),

        const SizedBox(height: 25),

        Center(
          child: OutlinedButton.icon(
            onPressed: fetchMyTutors,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Refresh'),
            style: OutlinedButton.styleFrom(
              foregroundColor: primaryColor,
              side: const BorderSide(color: primaryColor),
              padding: const EdgeInsets.symmetric(
                horizontal: 22,
                vertical: 12,
              ),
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFFFFEEEE),
                borderRadius: BorderRadius.circular(25),
              ),
              child: const Icon(
                Icons.cloud_off_outlined,
                color: Color(0xFFD9534F),
                size: 38,
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Unable to Load Tutors',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: darkColor,
              ),
            ),

            const SizedBox(height: 9),

            Text(
              errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: secondaryText,
                fontSize: 13,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 22),

            ElevatedButton.icon(
              onPressed: fetchMyTutors,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 25,
                  vertical: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      // APP BAR

      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,

        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: darkColor,
            size: 19,
          ),
        ),

        centerTitle: true,

        title: Image.asset(
          'assets/images/logo.png',
          height: 34,
          errorBuilder: (context, error, stackTrace) {
            return const Text(
              'House of Tutor',
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            );
          },
        ),
      ),

      // BODY

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: primaryColor,
                strokeWidth: 2.8,
              ),
            )
          : errorMessage.isNotEmpty
              ? _buildErrorState()
              : RefreshIndicator(
                  color: primaryColor,
                  onRefresh: fetchMyTutors,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          18,
                          20,
                          18,
                          10,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: _buildPageHeader(),
                        ),
                      ),

                      if (tutorsList.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _buildEmptyState(),
                        )
                      else ...[
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            18,
                            13,
                            18,
                            8,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Row(
                              children: [
                                const Text(
                                  'Assigned Tutors',
                                  style: TextStyle(
                                    color: darkColor,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),

                                const Spacer(),

                                Text(
                                  '${tutorsList.length} ${tutorsList.length == 1 ? 'Tutor' : 'Tutors'}',
                                  style: const TextStyle(
                                    color: secondaryText,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            18,
                            8,
                            18,
                            25,
                          ),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                return _buildTutorCard(
                                  tutorsList[index],
                                );
                              },
                              childCount: tutorsList.length,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }
}























// import 'package:flutter/material.dart';
// import 'package:house_of_tutor/services/api_client.dart';

// class StudentMyTutor extends StatefulWidget {
//   const StudentMyTutor({super.key});

//   @override
//   State<StudentMyTutor> createState() => _StudentMyTutorState();
// }

// class _StudentMyTutorState extends State<StudentMyTutor> {
//   bool isLoading = true;
//   List<dynamic> tutorsList = [];
//   String errorMessage = '';

//   // ============================================================
//   // THEME COLOR
//   // ============================================================
//   final Color primaryColor = const Color(0xff009688);

//   @override
//   void initState() {
//     super.initState();
//     fetchMyTutors();
//   }

//   // ============================================================
//   // FETCH MY TUTORS
//   // ============================================================
//   Future<void> fetchMyTutors() async {
//     try {
//       if (mounted) {
//         setState(() {
//           isLoading = true;
//           errorMessage = '';
//         });
//       }

//       final response = await ApiClient.get(
//         '/api/Student/my-tutors',
//       );

//       if (response.statusCode == 200) {
//         final data = await ApiClient.decodeJson(response);

//         if (!mounted) return;

//         setState(() {
//           tutorsList = data is List ? data : [];
//           isLoading = false;
//         });
//       } else {
//         final msg = ApiClient.messageFromBody(response.body) ??
//             'Failed to load tutors';

//         if (!mounted) return;

//         setState(() {
//           errorMessage = msg;
//           isLoading = false;
//         });
//       }
//     } catch (e) {
//       if (!mounted) return;

//       setState(() {
//         errorMessage = 'An error occurred: $e';
//         isLoading = false;
//       });
//     }
//   }

//   // ============================================================
//   // SAVE GRADE
//   // ============================================================
//   Future<void> saveGrade(int courseId, String grade) async {
//     if (grade.trim().isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text('Please enter a grade'),
//         ),
//       );
//       return;
//     }

//     try {
//       final response = await ApiClient.post(
//         '/api/Student/save-grade',
//         {
//           'courseId': courseId,
//           'grade': grade.trim(),
//         },
//       );

//       if (response.statusCode == 200) {
//         await fetchMyTutors();

//         if (!mounted) return;

//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text('Grade saved successfully'),
//             backgroundColor: Colors.green,
//           ),
//         );
//       } else {
//         final msg = ApiClient.messageFromBody(response.body) ??
//             'Failed to save grade';

//         if (!mounted) return;

//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(msg),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Error saving grade: $e'),
//           backgroundColor: Colors.red,
//         ),
//       );
//     }
//   }

//   // ============================================================
//   // GIVE FEEDBACK
//   // ============================================================
//   Future<void> giveFeedback(
//     int tutorId,
//     int courseId,
//     int rating,
//     String comment,
//   ) async {
//     try {
//       final response = await ApiClient.post(
//         '/api/Student/give-feedback',
//         {
//           'tutorId': tutorId,
//           'courseId': courseId,

//           // IMPORTANT:
//           // Rating selected from 1 to 5 stars
//           'rating': rating,

//           'comment': comment.trim(),
//         },
//       );

//       if (response.statusCode == 200) {
//         await fetchMyTutors();

//         if (!mounted) return;

//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text('Feedback submitted successfully'),
//             backgroundColor: Colors.green,
//           ),
//         );
//       } else {
//         final msg = ApiClient.messageFromBody(response.body) ??
//             'Failed to submit feedback';

//         if (!mounted) return;

//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(msg),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Error: $e'),
//           backgroundColor: Colors.red,
//         ),
//       );
//     }
//   }

//   // ============================================================
//   // UPDATE GRADE DIALOG
//   // ============================================================
//   void showGradeDialog(
//     int courseId,
//     String currentGrade,
//   ) {
//     final TextEditingController gradeController =
//         TextEditingController(text: currentGrade);

//     showDialog(
//       context: context,
//       builder: (dialogContext) {
//         return AlertDialog(
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(16),
//           ),
//           title: const Text(
//             'Update Grade',
//             style: TextStyle(
//               fontWeight: FontWeight.bold,
//               fontSize: 20,
//             ),
//           ),
//           content: TextField(
//             controller: gradeController,
//             textCapitalization: TextCapitalization.characters,
//             decoration: InputDecoration(
//               hintText: 'Enter Grade (e.g. A, B+)',
//               prefixIcon: const Icon(
//                 Icons.school_outlined,
//                 color: Color(0xff009688),
//               ),
//               border: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(10),
//               ),
//             ),
//           ),
//           actions: [
//             TextButton(
//               onPressed: () {
//                 Navigator.pop(dialogContext);
//               },
//               child: const Text('Cancel'),
//             ),
//             ElevatedButton(
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: primaryColor,
//                 foregroundColor: Colors.white,
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//               ),
//               onPressed: () {
//                 final grade = gradeController.text.trim();

//                 Navigator.pop(dialogContext);

//                 saveGrade(courseId, grade);
//               },
//               child: const Text('Save'),
//             ),
//           ],
//         );
//       },
//     );
//   }

//   // ============================================================
//   // FEEDBACK DIALOG WITH STAR RATING
//   // ============================================================
//   void showFeedbackDialog(
//     int tutorId,
//     int courseId,
//   ) {
//     // Default rating = 5 stars
//     int rating = 5;

//     final TextEditingController commentController =
//         TextEditingController();

//     showDialog(
//       context: context,
//       builder: (dialogContext) {
//         return StatefulBuilder(
//           builder: (context, setDialogState) {
//             return AlertDialog(
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(18),
//               ),
//               title: const Row(
//                 children: [
//                   Icon(
//                     Icons.rate_review_outlined,
//                     color: Color(0xff009688),
//                     size: 24,
//                   ),
//                   SizedBox(width: 8),
//                   Text(
//                     'Give Feedback',
//                     style: TextStyle(
//                       fontWeight: FontWeight.bold,
//                       fontSize: 20,
//                     ),
//                   ),
//                 ],
//               ),
//               content: SingleChildScrollView(
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     // ==================================================
//                     // STAR RATING TITLE
//                     // ==================================================
//                     const Text(
//                       'Rate your tutor',
//                       style: TextStyle(
//                         fontWeight: FontWeight.w600,
//                         fontSize: 15,
//                       ),
//                     ),

//                     const SizedBox(height: 8),

//                     // ==================================================
//                     // STAR RATING
//                     // ==================================================
//                     Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: List.generate(
//                         5,
//                         (index) {
//                           final int starNumber = index + 1;

//                           return IconButton(
//                             tooltip: '$starNumber Star',
//                             padding: const EdgeInsets.symmetric(
//                               horizontal: 3,
//                             ),
//                             constraints: const BoxConstraints(
//                               minWidth: 40,
//                               minHeight: 40,
//                             ),
//                             onPressed: () {
//                               setDialogState(() {
//                                 rating = starNumber;
//                               });
//                             },
//                             icon: Icon(
//                               starNumber <= rating
//                                   ? Icons.star
//                                   : Icons.star_border,
//                               color: Colors.amber.shade700,
//                               size: 34,
//                             ),
//                           );
//                         },
//                       ),
//                     ),

//                     const SizedBox(height: 4),

//                     // ==================================================
//                     // RATING TEXT
//                     // ==================================================
//                     Center(
//                       child: Container(
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 12,
//                           vertical: 6,
//                         ),
//                         decoration: BoxDecoration(
//                           color: Colors.amber.shade50,
//                           borderRadius: BorderRadius.circular(20),
//                         ),
//                         child: Text(
//                           '$rating / 5 Stars',
//                           style: TextStyle(
//                             color: Colors.amber.shade800,
//                             fontWeight: FontWeight.bold,
//                             fontSize: 13,
//                           ),
//                         ),
//                       ),
//                     ),

//                     const SizedBox(height: 18),

//                     // ==================================================
//                     // COMMENT
//                     // ==================================================
//                     const Text(
//                       'Your Comment',
//                       style: TextStyle(
//                         fontWeight: FontWeight.w600,
//                         fontSize: 15,
//                       ),
//                     ),

//                     const SizedBox(height: 8),

//                     TextField(
//                       controller: commentController,
//                       maxLines: 4,
//                       textInputAction: TextInputAction.newline,
//                       decoration: InputDecoration(
//                         hintText: 'Write your feedback...',
//                         alignLabelWithHint: true,
//                         prefixIcon: const Padding(
//                           padding: EdgeInsets.only(
//                             bottom: 55,
//                           ),
//                           child: Icon(
//                             Icons.comment_outlined,
//                             color: Color(0xff009688),
//                           ),
//                         ),
//                         border: OutlineInputBorder(
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                         focusedBorder: OutlineInputBorder(
//                           borderRadius: BorderRadius.circular(12),
//                           borderSide: const BorderSide(
//                             color: Color(0xff009688),
//                             width: 1.5,
//                           ),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               actions: [
//                 TextButton(
//                   onPressed: () {
//                     Navigator.pop(dialogContext);
//                   },
//                   child: const Text(
//                     'Cancel',
//                   ),
//                 ),
//                 ElevatedButton.icon(
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: primaryColor,
//                     foregroundColor: Colors.white,
//                     elevation: 0,
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(10),
//                     ),
//                   ),
//                   icon: const Icon(
//                     Icons.send,
//                     size: 17,
//                   ),
//                   label: const Text(
//                     'Submit',
//                   ),
//                   onPressed: () async {
//                     // ==================================================
//                     // COMMENT VALIDATION
//                     // ==================================================
//                     if (commentController.text.trim().isEmpty) {
//                       ScaffoldMessenger.of(context).showSnackBar(
//                         const SnackBar(
//                           content: Text(
//                             'Please write a comment',
//                           ),
//                         ),
//                       );
//                       return;
//                     }

//                     // Close dialog first
//                     Navigator.pop(dialogContext);

//                     // Send selected star rating
//                     await giveFeedback(
//                       tutorId,
//                       courseId,
//                       rating,
//                       commentController.text,
//                     );
//                   },
//                 ),
//               ],
//             );
//           },
//         );
//       },
//     );
//   }

//   // ============================================================
//   // GET INITIALS
//   // ============================================================
//   String getInitials(String name) {
//     if (name.trim().isEmpty) {
//       return 'T';
//     }

//     final parts = name.trim().split(' ');

//     if (parts.length == 1) {
//       return parts[0][0].toUpperCase();
//     }

//     return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
//   }

//   // ============================================================
//   // BUILD
//   // ============================================================
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.grey.shade50,

//       // ============================================================
//       // APP BAR
//       // ============================================================
//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,

//         leading: IconButton(
//           icon: const Icon(
//             Icons.arrow_back_ios,
//             color: Colors.black87,
//             size: 20,
//           ),
//           onPressed: () {
//             Navigator.pop(context);
//           },
//         ),

//         title: Image.asset(
//           'assets/images/logo.png',
//           height: 30,
//           errorBuilder: (
//             context,
//             error,
//             stackTrace,
//           ) {
//             return const Text(
//               'House of Tutor',
//               style: TextStyle(
//                 color: Color(0xff009688),
//                 fontWeight: FontWeight.bold,
//               ),
//             );
//           },
//         ),

//         centerTitle: true,
//       ),

//       // ============================================================
//       // BODY
//       // ============================================================
//       body: isLoading
//           ? Center(
//               child: CircularProgressIndicator(
//                 color: primaryColor,
//               ),
//             )
//           : errorMessage.isNotEmpty
//               ? Center(
//                   child: Padding(
//                     padding: const EdgeInsets.all(20),
//                     child: Column(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         const Icon(
//                           Icons.error_outline,
//                           color: Colors.red,
//                           size: 45,
//                         ),
//                         const SizedBox(height: 10),
//                         Text(
//                           errorMessage,
//                           textAlign: TextAlign.center,
//                           style: const TextStyle(
//                             color: Colors.red,
//                             fontSize: 14,
//                           ),
//                         ),
//                         const SizedBox(height: 15),
//                         ElevatedButton(
//                           onPressed: fetchMyTutors,
//                           style: ElevatedButton.styleFrom(
//                             backgroundColor: primaryColor,
//                             foregroundColor: Colors.white,
//                           ),
//                           child: const Text('Retry'),
//                         ),
//                       ],
//                     ),
//                   ),
//                 )
//               : Padding(
//                   padding: const EdgeInsets.symmetric(
//                     horizontal: 16,
//                     vertical: 10,
//                   ),
//                   child: Column(
//                     crossAxisAlignment:
//                         CrossAxisAlignment.start,
//                     children: [
//                       // ==================================================
//                       // PAGE TITLE
//                       // ==================================================
//                       const Text(
//                         'My Tutors',
//                         style: TextStyle(
//                           fontSize: 25,
//                           fontWeight: FontWeight.bold,
//                           color: Colors.black87,
//                         ),
//                       ),

//                       const SizedBox(height: 4),

//                       Text(
//                         'Track your coursework, grades, and tutor feedback',
//                         style: TextStyle(
//                           fontSize: 13,
//                           color: Colors.grey.shade600,
//                         ),
//                       ),

//                       const SizedBox(height: 15),

//                       // ==================================================
//                       // TUTOR LIST
//                       // ==================================================
//                       Expanded(
//                         child: tutorsList.isEmpty
//                             ? RefreshIndicator(
//                                 color: primaryColor,
//                                 onRefresh: fetchMyTutors,
//                                 child: ListView(
//                                   physics:
//                                       const AlwaysScrollableScrollPhysics(),
//                                   children: const [
//                                     SizedBox(height: 150),
//                                     Center(
//                                       child: Text(
//                                         'No assigned tutors found.',
//                                         style: TextStyle(
//                                           color: Colors.grey,
//                                           fontSize: 15,
//                                         ),
//                                       ),
//                                     ),
//                                   ],
//                                 ),
//                               )
//                             : RefreshIndicator(
//                                 color: primaryColor,
//                                 onRefresh: fetchMyTutors,
//                                 child: ListView.builder(
//                                   physics:
//                                       const AlwaysScrollableScrollPhysics(),
//                                   itemCount: tutorsList.length,
//                                   itemBuilder:
//                                       (context, index) {
//                                     final tutor =
//                                         tutorsList[index];

//                                     final String tutorName =
//                                         tutor['tutorName']
//                                                 ?.toString() ??
//                                             'Tutor';

//                                     final String courseName =
//                                         tutor['courseName']
//                                                 ?.toString() ??
//                                             '';

//                                     final String grade =
//                                         tutor['grade']
//                                                 ?.toString() ??
//                                             '-';

//                                     final bool isCompleted =
//                                         tutor['isCompleted'] ==
//                                             true;

//                                     final bool feedbackGiven =
//                                         tutor['feedbackGiven'] ==
//                                             true;

//                                     return Container(
//                                       margin:
//                                           const EdgeInsets.only(
//                                         bottom: 14,
//                                       ),
//                                       padding:
//                                           const EdgeInsets.all(
//                                         14,
//                                       ),
//                                       decoration: BoxDecoration(
//                                         color: Colors.white,
//                                         borderRadius:
//                                             BorderRadius.circular(
//                                           16,
//                                         ),
//                                         boxShadow: [
//                                           BoxShadow(
//                                             color: Colors.black
//                                                 .withOpacity(
//                                               0.05,
//                                             ),
//                                             blurRadius: 8,
//                                             offset:
//                                                 const Offset(
//                                               0,
//                                               3,
//                                             ),
//                                           ),
//                                         ],
//                                       ),
//                                       child: Column(
//                                         crossAxisAlignment:
//                                             CrossAxisAlignment
//                                                 .start,
//                                         children: [
//                                           // ============================================
//                                           // TUTOR HEADER
//                                           // ============================================
//                                           Row(
//                                             children: [
//                                               Container(
//                                                 width: 48,
//                                                 height: 48,
//                                                 decoration:
//                                                     BoxDecoration(
//                                                   color: Colors
//                                                       .teal
//                                                       .shade50,
//                                                   borderRadius:
//                                                       BorderRadius
//                                                           .circular(
//                                                     12,
//                                                   ),
//                                                 ),
//                                                 child: Center(
//                                                   child: Text(
//                                                     getInitials(
//                                                       tutorName,
//                                                     ),
//                                                     style:
//                                                         const TextStyle(
//                                                       color: Color(
//                                                         0xff009688,
//                                                       ),
//                                                       fontWeight:
//                                                           FontWeight
//                                                               .bold,
//                                                       fontSize:
//                                                           17,
//                                                     ),
//                                                   ),
//                                                 ),
//                                               ),

//                                               const SizedBox(
//                                                 width: 12,
//                                               ),

//                                               // Tutor name + course
//                                               Expanded(
//                                                 child: Column(
//                                                   crossAxisAlignment:
//                                                       CrossAxisAlignment
//                                                           .start,
//                                                   children: [
//                                                     Text(
//                                                       tutorName,
//                                                       maxLines: 1,
//                                                       overflow:
//                                                           TextOverflow
//                                                               .ellipsis,
//                                                       style:
//                                                           const TextStyle(
//                                                         fontSize:
//                                                             17,
//                                                         fontWeight:
//                                                             FontWeight
//                                                                 .bold,
//                                                         color: Colors
//                                                             .black87,
//                                                       ),
//                                                     ),

//                                                     const SizedBox(
//                                                       height: 4,
//                                                     ),

//                                                     Row(
//                                                       children: [
//                                                         const Icon(
//                                                           Icons
//                                                               .book_outlined,
//                                                           size: 14,
//                                                           color: Colors
//                                                               .grey,
//                                                         ),
//                                                         const SizedBox(
//                                                           width: 5,
//                                                         ),
//                                                         Expanded(
//                                                           child:
//                                                               Text(
//                                                             courseName,
//                                                             maxLines:
//                                                                 1,
//                                                             overflow:
//                                                                 TextOverflow
//                                                                     .ellipsis,
//                                                             style:
//                                                                 TextStyle(
//                                                               fontSize:
//                                                                   13,
//                                                               color: Colors
//                                                                   .grey
//                                                                   .shade600,
//                                                             ),
//                                                           ),
//                                                         ),
//                                                       ],
//                                                     ),
//                                                   ],
//                                                 ),
//                                               ),

//                                               const SizedBox(
//                                                 width: 8,
//                                               ),

//                                               // Grade
//                                               Container(
//                                                 padding:
//                                                     const EdgeInsets
//                                                         .symmetric(
//                                                   horizontal: 10,
//                                                   vertical: 7,
//                                                 ),
//                                                 decoration:
//                                                     BoxDecoration(
//                                                   color: Colors
//                                                       .teal
//                                                       .shade50,
//                                                   borderRadius:
//                                                       BorderRadius
//                                                           .circular(
//                                                     10,
//                                                   ),
//                                                   border:
//                                                       Border.all(
//                                                     color: Colors
//                                                         .teal
//                                                         .shade100,
//                                                   ),
//                                                 ),
//                                                 child: Column(
//                                                   children: [
//                                                     const Text(
//                                                       'GRADE',
//                                                       style:
//                                                           TextStyle(
//                                                         fontSize:
//                                                             9,
//                                                         fontWeight:
//                                                             FontWeight
//                                                                 .bold,
//                                                         color: Color(
//                                                           0xff009688,
//                                                         ),
//                                                       ),
//                                                     ),
//                                                     const SizedBox(
//                                                       height: 2,
//                                                     ),
//                                                     Text(
//                                                       grade,
//                                                       style:
//                                                           const TextStyle(
//                                                         fontSize:
//                                                             15,
//                                                         fontWeight:
//                                                             FontWeight
//                                                                 .bold,
//                                                         color: Color(
//                                                           0xff00796B,
//                                                         ),
//                                                       ),
//                                                     ),
//                                                   ],
//                                                 ),
//                                               ),
//                                             ],
//                                           ),

//                                           // ============================================
//                                           // DIVIDER
//                                           // ============================================
//                                           const Padding(
//                                             padding:
//                                                 EdgeInsets.symmetric(
//                                               vertical: 11,
//                                             ),
//                                             child: Divider(
//                                               height: 1,
//                                             ),
//                                           ),

//                                           // ============================================
//                                           // COURSE STATUS
//                                           // ============================================
//                                           Row(
//                                             children: [
//                                               if (isCompleted)
//                                                 Container(
//                                                   padding:
//                                                       const EdgeInsets
//                                                           .symmetric(
//                                                     horizontal: 9,
//                                                     vertical: 5,
//                                                   ),
//                                                   decoration:
//                                                       BoxDecoration(
//                                                     color: Colors
//                                                         .green
//                                                         .shade50,
//                                                     borderRadius:
//                                                         BorderRadius
//                                                             .circular(
//                                                       20,
//                                                     ),
//                                                   ),
//                                                   child:
//                                                       const Row(
//                                                     children: [
//                                                       Icon(
//                                                         Icons
//                                                             .check_circle,
//                                                         color: Colors
//                                                             .green,
//                                                         size: 14,
//                                                       ),
//                                                       SizedBox(
//                                                         width: 4,
//                                                       ),
//                                                       Text(
//                                                         'Course Completed',
//                                                         style:
//                                                             TextStyle(
//                                                           color: Colors
//                                                               .green,
//                                                           fontSize:
//                                                               11,
//                                                           fontWeight:
//                                                               FontWeight
//                                                                   .w600,
//                                                         ),
//                                                       ),
//                                                     ],
//                                                   ),
//                                                 )
//                                               else
//                                                 Container(
//                                                   padding:
//                                                       const EdgeInsets
//                                                           .symmetric(
//                                                     horizontal: 9,
//                                                     vertical: 5,
//                                                   ),
//                                                   decoration:
//                                                       BoxDecoration(
//                                                     color: Colors
//                                                         .orange
//                                                         .shade50,
//                                                     borderRadius:
//                                                         BorderRadius
//                                                             .circular(
//                                                       20,
//                                                     ),
//                                                   ),
//                                                   child:
//                                                       const Row(
//                                                     children: [
//                                                       Icon(
//                                                         Icons
//                                                             .schedule,
//                                                         color: Colors
//                                                             .orange,
//                                                         size: 14,
//                                                       ),
//                                                       SizedBox(
//                                                         width: 4,
//                                                       ),
//                                                       Text(
//                                                         'In Progress',
//                                                         style:
//                                                             TextStyle(
//                                                           color: Colors
//                                                               .orange,
//                                                           fontSize:
//                                                               11,
//                                                           fontWeight:
//                                                               FontWeight
//                                                                   .w600,
//                                                         ),
//                                                       ),
//                                                     ],
//                                                   ),
//                                                 ),
//                                             ],
//                                           ),

//                                           const SizedBox(
//                                             height: 12,
//                                           ),

//                                           // ============================================
//                                           // BUTTONS
//                                           // ============================================
//                                           Row(
//                                             children: [
//                                               // UPDATE GRADE
//                                               Expanded(
//                                                 child:
//                                                     OutlinedButton
//                                                         .icon(
//                                                   style:
//                                                       OutlinedButton
//                                                           .styleFrom(
//                                                     foregroundColor:
//                                                         primaryColor,
//                                                     side:
//                                                         BorderSide(
//                                                       color:
//                                                           primaryColor,
//                                                     ),
//                                                     minimumSize:
//                                                         const Size(
//                                                       0,
//                                                       42,
//                                                     ),
//                                                     padding:
//                                                         const EdgeInsets
//                                                             .symmetric(
//                                                       horizontal: 8,
//                                                     ),
//                                                     shape:
//                                                         RoundedRectangleBorder(
//                                                       borderRadius:
//                                                           BorderRadius
//                                                               .circular(
//                                                         10,
//                                                       ),
//                                                     ),
//                                                   ),
//                                                   icon:
//                                                       const Icon(
//                                                     Icons
//                                                         .edit_outlined,
//                                                     size: 17,
//                                                   ),
//                                                   label:
//                                                       const Text(
//                                                     'Update Grade',
//                                                     style:
//                                                         TextStyle(
//                                                       fontSize: 12,
//                                                     ),
//                                                   ),
//                                                   onPressed: () {
//                                                     showGradeDialog(
//                                                       tutor[
//                                                           'courseId'],
//                                                       grade,
//                                                     );
//                                                   },
//                                                 ),
//                                               ),

//                                               const SizedBox(
//                                                 width: 9,
//                                               ),

//                                               // FEEDBACK
//                                               Expanded(
//                                                 child: feedbackGiven
//                                                     ? Container(
//                                                         height: 42,
//                                                         decoration:
//                                                             BoxDecoration(
//                                                           color: Colors
//                                                               .teal
//                                                               .shade50,
//                                                           borderRadius:
//                                                               BorderRadius
//                                                                   .circular(
//                                                             10,
//                                                           ),
//                                                         ),
//                                                         child:
//                                                             const Row(
//                                                           mainAxisAlignment:
//                                                               MainAxisAlignment
//                                                                   .center,
//                                                           children: [
//                                                             Icon(
//                                                               Icons
//                                                                   .verified,
//                                                               color:
//                                                                   Color(
//                                                                 0xff009688,
//                                                               ),
//                                                               size:
//                                                                   16,
//                                                             ),
//                                                             SizedBox(
//                                                               width:
//                                                                   5,
//                                                             ),
//                                                             Text(
//                                                               'Feedback Given',
//                                                               style:
//                                                                   TextStyle(
//                                                                 color:
//                                                                     Color(
//                                                                   0xff00796B,
//                                                                 ),
//                                                                 fontWeight:
//                                                                     FontWeight
//                                                                         .w600,
//                                                                 fontSize:
//                                                                     11,
//                                                               ),
//                                                             ),
//                                                           ],
//                                                         ),
//                                                       )
//                                                     : ElevatedButton
//                                                         .icon(
//                                                         style:
//                                                             ElevatedButton
//                                                                 .styleFrom(
//                                                           backgroundColor:
//                                                               primaryColor,
//                                                           foregroundColor:
//                                                               Colors
//                                                                   .white,
//                                                           elevation:
//                                                               0,
//                                                           minimumSize:
//                                                               const Size(
//                                                             0,
//                                                             42,
//                                                           ),
//                                                           padding:
//                                                               const EdgeInsets
//                                                                   .symmetric(
//                                                             horizontal:
//                                                                 8,
//                                                           ),
//                                                           shape:
//                                                               RoundedRectangleBorder(
//                                                             borderRadius:
//                                                                 BorderRadius
//                                                                     .circular(
//                                                               10,
//                                                             ),
//                                                           ),
//                                                         ),
//                                                         icon:
//                                                             const Icon(
//                                                           Icons
//                                                               .star_rate_outlined,
//                                                           size:
//                                                               18,
//                                                         ),
//                                                         label:
//                                                             const Text(
//                                                           'Feedback',
//                                                           style:
//                                                               TextStyle(
//                                                             fontSize:
//                                                                 12,
//                                                           ),
//                                                         ),
//                                                         onPressed:
//                                                             () {
//                                                           showFeedbackDialog(
//                                                             tutor[
//                                                                 'tutorId'],
//                                                             tutor[
//                                                                 'courseId'],
//                                                           );
//                                                         },
//                                                       ),
//                                               ),
//                                             ],
//                                           ),
//                                         ],
//                                       ),
//                                     );
//                                   },
//                                 ),
//                               ),
//                       ),
//                     ],
//                   ),
//                 ),
//     );
//   }
// }