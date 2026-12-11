import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:house_of_tutor/StudentHome.dart';
import 'package:house_of_tutor/StudentAllClasses.dart';
import 'package:house_of_tutor/StudentCourses.dart';
import 'package:house_of_tutor/StudentDrawer.dart';
import 'package:house_of_tutor/services/api_client.dart';
import 'package:house_of_tutor/services/api_config.dart';
import 'package:url_launcher/url_launcher.dart';

// ============================================================
// COLORS
// ============================================================

const Color primaryColor = Color(0xFF1E8E7E);
const Color pageColor = Color(0xFFF6F8FA);
const Color darkColor = Color(0xFF202C3B);
const Color secondaryTextColor = Color(0xFF718096);
const Color borderColor = Color(0xFFE3E9EE);

// ============================================================
// STUDENT ADD COURSES
// ============================================================

class StudentAddCourses extends StatefulWidget {
  const StudentAddCourses({super.key});

  @override
  State<StudentAddCourses> createState() => _StudentAddCoursesState();
}

class _StudentAddCoursesState extends State<StudentAddCourses> {
  final GlobalKey<ScaffoldState> scaffoldKey =
      GlobalKey<ScaffoldState>();

  final TextEditingController searchController =
      TextEditingController();

  Timer? searchTimer;

  bool isLoading = true;
  bool isMyCoursesLoading = false;
  bool isMyCoursesView = false;

  String searchError = '';
  String myCoursesError = '';

  List<dynamic> catalogCourses = [];
  List<dynamic> myCourses = [];

  final Set<int> addingCourseIds = {};


  int selectedIndex = 1;

  @override
  void initState() {
    super.initState();
    loadInitialData();
  }

  @override
  void dispose() {
    searchTimer?.cancel();
    searchController.dispose();
    super.dispose();
  }

  // ============================================================
  // COMMON HELPERS
  // ============================================================

  int courseIdOf(dynamic course) {
    if (course is! Map) return 0;

    return int.tryParse(
          (course['course_id'] ??
                  course['courseId'] ??
                  course['CourseId'] ??
                  0)
              .toString(),
        ) ??
        0;
  }

  String courseNameOf(dynamic course) {
    if (course is! Map) return 'Unknown Course';

    return (course['course_name'] ??
            course['course_title'] ??
            course['CourseTitle'] ??
            'Unknown Course')
        .toString();
  }

  List<dynamic> extractList(dynamic data) {
    if (data is List) return data;

    if (data is Map) {
      if (data['data'] is List) {
        return data['data'];
      }

      if (data['courses'] is List) {
        return data['courses'];
      }
    }

    return [];
  }

  String responseMessage(dynamic data, String fallback) {
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }

    return fallback;
  }

  void showMessage(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              error ? Colors.red.shade700 : primaryColor,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(12),
          duration: const Duration(seconds: 3),
        ),
      );
  }

  // ============================================================
  // INITIAL DATA
  // ============================================================

  Future<void> loadInitialData() async {
    await Future.wait([
      fetchCatalog(),
      fetchMyCourses(silent: true),
    ]);
  }

  // ============================================================
  // API 1: GET AVAILABLE COURSES
  //
  // GET /api/Student/all-courses?search=
  // ============================================================

  Future<void> fetchCatalog({String search = ''}) async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      searchError = '';
    });

    try {
      String url = '/api/Student/all-courses';

      if (search.trim().isNotEmpty) {
        url += '?search=${Uri.encodeQueryComponent(search.trim())}';
      }

      final response = await ApiClient.get(url);
      final data = await ApiClient.decodeJson(response);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          catalogCourses = extractList(data);
          isLoading = false;
          searchError = '';
        });
      } else {
        setState(() {
          isLoading = false;
          searchError = responseMessage(
            data,
            'Unable to load course catalog.',
          );
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        searchError = 'Error loading courses: $e';
      });
    }
  }

  // ============================================================
  // SEARCH WITH DEBOUNCE
  // ============================================================

  void onSearchChanged(String value) {
    searchTimer?.cancel();

    searchTimer = Timer(
      const Duration(milliseconds: 450),
      () {
        if (!mounted) return;
        fetchCatalog(search: value);
      },
    );
  }

  void clearSearch() {
    searchTimer?.cancel();
    searchController.clear();
    fetchCatalog();
  }

  // ============================================================
  // API 2: GET MY ENROLLED COURSES
  //
  // GET /api/Student/my-courses-for-student-add-courses
  //
  // Backend must return:
  // course_id
  // course_name
  // request_group_id
  // ============================================================

  Future<void> fetchMyCourses({bool silent = false}) async {
    if (!mounted) return;

    if (!silent) {
      setState(() {
        isMyCoursesLoading = true;
        myCoursesError = '';
      });
    }

    try {
      final response = await ApiClient.get(
        '/api/Student/my-courses-for-student-add-courses',
      );

      final data = await ApiClient.decodeJson(response);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          myCourses = extractList(data);
          isMyCoursesLoading = false;
          myCoursesError = '';
        });
      } else {
        setState(() {
          isMyCoursesLoading = false;
          myCoursesError = responseMessage(
            data,
            'Unable to load your courses.',
          );
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isMyCoursesLoading = false;
        myCoursesError = 'Error loading your courses: $e';
      });
    }
  }

  // ============================================================
  // API 3: ADD COURSE
  //
  // POST /api/Student/add-courses
  // BODY: { "courseIds": [1], "planKey": "normal" | "fast8" | "fast4" }
  //
  // INTEGRATION FIX:
  // The updated backend REQUIRES planKey with every enrollment.
  // Without it the API replies 400:
  //   "Choose Normal (16/1), Fast Track (8/2), or Fast Track (4/4)."
  // handleAddCourse() now asks for the plan first (see
  // _showCoursePlanDialog) and passes it here.
  // ============================================================

  Future<String?> addStudentCourse(
    int courseId, {
    required String planKey,
  }) async {
    if (courseId <= 0) {
      return 'Invalid course ID.';
    }

    if (addingCourseIds.contains(courseId)) {
      return 'Please wait.';
    }

    setState(() {
      addingCourseIds.add(courseId);
    });

    try {
      final response = await ApiClient.post(
        '/api/Student/add-courses',
        {
          'courseIds': [courseId],
          'planKey': planKey,
        },
      );

      final data = await ApiClient.decodeJson(response);

      if (!mounted) return 'Screen is no longer available.';

      if (response.statusCode == 200) {
        setState(() {
          catalogCourses.removeWhere(
            (course) => courseIdOf(course) == courseId,
          );
        });

        await fetchMyCourses(silent: true);

        if (mounted) {
          showMessage(
            responseMessage(data, 'Course added successfully.'),
          );
        }

        return null;
      }

      return responseMessage(data, 'Unable to add course.');
    } catch (e) {
      return 'Error adding course: $e';
    } finally {
      if (mounted) {
        setState(() {
          addingCourseIds.remove(courseId);
        });
      }
    }
  }

  Future<void> handleAddCourse(int id) async {
    // INTEGRATION FIX:
    // Ask for the course plan BEFORE enrolling, because the
    // updated backend rejects add-courses without a planKey.
    final planKey = await _showCoursePlanDialog();

    if (planKey == null || !mounted) return; // user cancelled

    final error = await addStudentCourse(
      id,
      planKey: planKey,
    );

    if (!mounted) return;

    if (error != null) {
      showMessage(error, error: true);
    }
  }

  // ============================================================
  // COURSE PLAN PICKER (new backend requirement)
  //
  // planKey values understood by POST /api/Student/add-courses:
  //   normal -> Normal plan,     16 weeks, 1 class per week
  //   fast8  -> Accelerated,      8 weeks, 2 classes per week
  //   fast4  -> Accelerated,      4 weeks, 4 classes per week
  //
  // Returns the chosen planKey, or null when cancelled.
  // ============================================================

  Future<String?> _showCoursePlanDialog() {
    return showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.school,
                color: primaryColor,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Choose Course Plan',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkColor,
                    fontSize: 19,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _planOption(
                dialogContext,
                planKey: 'normal',
                title: 'Normal',
                subtitle: '16 weeks  ·  1 class per week',
              ),
              const SizedBox(height: 10),
              _planOption(
                dialogContext,
                planKey: 'fast8',
                title: 'Fast Track (8 weeks)',
                subtitle: '8 weeks  ·  2 classes per week',
              ),
              const SizedBox(height: 10),
              _planOption(
                dialogContext,
                planKey: 'fast4',
                title: 'Fast Track (4 weeks)',
                subtitle: '4 weeks  ·  4 classes per week',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: secondaryTextColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _planOption(
    BuildContext dialogContext, {
    required String planKey,
    required String title,
    required String subtitle,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () =>
          Navigator.pop(dialogContext, planKey),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFDCE2E9),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: darkColor,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: secondaryTextColor,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.add_circle_outline,
              color: primaryColor,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // COURSE CODE HELPERS
  // ============================================================

  List<dynamic> courseCodesOf(dynamic course) {
    if (course is! Map) return [];

    final codes = course['course_codes'] ??
        course['courseCodes'] ??
        course['CourseCodes'];

    return codes is List ? codes : [];
  }

  String codeOf(dynamic code) {
    if (code is! Map) return '';

    return (code['course_code'] ??
            code['courseCode'] ??
            code['CourseCode1'] ??
            '')
        .toString();
  }

  String instituteOf(dynamic code) {
    if (code is! Map) return '';
    return (code['institute'] ?? '').toString();
  }

  String programOf(dynamic code) {
    if (code is! Map) return '';
    return (code['program'] ?? '').toString();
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
      case 2:
        screen = const StudentCourses();
        break;
      case 3:
        screen = const StudentAllClasses();
        break;
    }

    if (screen == null) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => screen!,
      ),
    );
  }

  // ============================================================
  // UPLOAD COURSE CONTENT
  //
  // POST /api/Student/upload-course-content
  // ============================================================

  Future<void> uploadCourseContent(int courseId) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: [
        'pdf',
        'doc',
        'docx',
        'jpg',
        'jpeg',
        'png',
      ],
    );

    if (result == null) return;

    final selectedFile = result.files.single;

    if (selectedFile.path == null) {
      showMessage(
        'Unable to access selected file.',
        error: true,
      );
      return;
    }

    final file = File(selectedFile.path!);

    if (!await file.exists()) {
      showMessage('Selected file does not exist.', error: true);
      return;
    }

    final fileSize = await file.length();

    if (fileSize <= 0) {
      showMessage('Selected file is empty.', error: true);
      return;
    }

    if (fileSize > 100 * 1024 * 1024) {
      showMessage('Maximum file size is 100 MB.', error: true);
      return;
    }

    final titleController = TextEditingController();
    final descriptionController = TextEditingController();

    final shouldUpload = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Upload Course Content',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: darkColor,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF5F3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.insert_drive_file_outlined,
                        color: primaryColor,
                        size: 28,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          selectedFile.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 17),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Content Title *',
                    hintText: 'Example: Week 1 Notes',
                    prefixIcon: Icon(Icons.title),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 13),
                TextField(
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Enter content description',
                    prefixIcon: Icon(Icons.description_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (titleController.text.trim().isEmpty) {
                  showMessage(
                    'Please enter content title.',
                    error: true,
                  );
                  return;
                }

                Navigator.pop(dialogContext, true);
              },
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );

    if (shouldUpload != true || !mounted) {
      titleController.dispose();
      descriptionController.dispose();
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(25),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: primaryColor),
                SizedBox(height: 15),
                Text('Uploading course content...'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final response = await ApiClient.uploadFile(
        '/api/Student/upload-course-content',
        fields: {
          'course_id': courseId.toString(),
          'title': titleController.text.trim(),
          'description': descriptionController.text.trim(),
        },
        fileFieldName: 'file',
        file: file,
      );

      final data = await ApiClient.decodeJson(response);

      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pop();

      if (response.statusCode == 200) {
        showMessage(
          responseMessage(
            data,
            'Course content uploaded successfully.',
          ),
        );
      } else {
        showMessage(
          responseMessage(
            data,
            'Course content upload failed.',
          ),
          error: true,
        );
      }
    } catch (e) {
      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pop();

      showMessage(
        'Upload failed: $e',
        error: true,
      );
    } finally {
      titleController.dispose();
      descriptionController.dispose();
    }
  }

  // ============================================================
  // OPEN COURSE CONTENT
  // ============================================================

  void openCourseDetails(Map<String, dynamic> course) {
    final id = courseIdOf(course);

    if (id <= 0) {
      showMessage('Invalid course ID.', error: true);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudentCourseContentScreen(
          courseId: id,
          courseName: courseNameOf(course),
        ),
      ),
    );
  }

  // ============================================================
  // HEADER LOGO
  // ============================================================

  Widget buildLogo() {
    return Image.asset(
      'assets/images/logo.png',
      width: 37,
      height: 37,
      errorBuilder: (_, __, ___) {
        return const Icon(
          Icons.school,
          color: primaryColor,
          size: 32,
        );
      },
    );
  }

  // ============================================================
  // APP BAR
  // ============================================================

  PreferredSizeWidget buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 75,
      leading: IconButton(
        onPressed: () {
          scaffoldKey.currentState?.openDrawer();
        },
        icon: Container(
          height: 43,
          width: 43,
          decoration: BoxDecoration(
            color: const Color(0xFFF5F7F8),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.menu,
            color: darkColor,
            size: 25,
          ),
        ),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          buildLogo(),
          const SizedBox(width: 9),
          const Text(
            'House of Tutor',
            style: TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.w800,
              fontSize: 19,
            ),
          ),
        ],
      ),
      centerTitle: true,
    );
  }

  // ============================================================
  // PAGE HEADER
  // ============================================================

  Widget buildPageHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(21, 23, 21, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isMyCoursesView ? 'My Courses' : 'Course Catalog',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: darkColor,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              _roundAction(
                icon: Icons.refresh,
                onTap: () {
                  if (isMyCoursesView) {
                    fetchMyCourses();
                  } else {
                    fetchCatalog(
                      search: searchController.text,
                    );
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            isMyCoursesView
                ? 'Manage your enrolled courses and learning materials.'
                : 'Search by course name or course code',
            style: const TextStyle(
              fontSize: 15,
              color: secondaryTextColor,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 19),

          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFECEFF1),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _viewTab(
                    title: 'Course Catalog',
                    selected: !isMyCoursesView,
                    onTap: () {
                      setState(() {
                        isMyCoursesView = false;
                      });
                    },
                  ),
                ),
                Expanded(
                  child: _viewTab(
                    title: 'My Courses (${myCourses.length})',
                    selected: isMyCoursesView,
                    onTap: () {
                      setState(() {
                        isMyCoursesView = true;
                      });
                      fetchMyCourses(silent: true);
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _viewTab({
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 5,
                  ),
                ]
              : [],
        ),
        child: Center(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight:
                  selected ? FontWeight.bold : FontWeight.w500,
              color: selected ? primaryColor : secondaryTextColor,
            ),
          ),
        ),
      ),
    );
  }

  Widget _roundAction({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xFFEAF5F3),
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: onTap,
        child: SizedBox(
          height: 43,
          width: 43,
          child: Icon(
            icon,
            color: primaryColor,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SEARCH BAR
  // ============================================================

  Widget buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 21),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.025),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: searchController,
              onChanged: onSearchChanged,
              textInputAction: TextInputAction.search,
              onSubmitted: (value) {
                searchTimer?.cancel();
                fetchCatalog(search: value);
              },
              decoration: InputDecoration(
                hintText: 'Search course name or code (e.g. OOP, CS)',
                hintStyle: TextStyle(
                  color: Colors.blueGrey.shade300,
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  color: secondaryTextColor,
                  size: 25,
                ),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: clearSearch,
                        icon: const Icon(
                          Icons.close,
                          color: secondaryTextColor,
                        ),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 18,
                  horizontal: 10,
                ),
              ),
            ),
          ),
          const SizedBox(height: 9),
          const Text(
            'Search supports partial course names and course codes.',
            style: TextStyle(
              fontSize: 12,
              color: secondaryTextColor,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // COURSE CATALOG CARD
  // ============================================================

  Widget buildCatalogCard(dynamic course) {
    final id = courseIdOf(course);
    final name = courseNameOf(course);
    final codes = courseCodesOf(course);
    final isAdding = addingCourseIds.contains(id);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF5FC),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.school_rounded,
                  color: Color(0xFF159AC8),
                  size: 32,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: darkColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Course Content required after adding',
                      style: TextStyle(
                        fontSize: 12,
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 43,
                child: ElevatedButton(
                  onPressed: id <= 0 || isAdding
                      ? null
                      : () => handleAddCourse(id),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    disabledBackgroundColor:
                        primaryColor.withOpacity(0.5),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: isAdding
                      ? const SizedBox(
                          height: 19,
                          width: 19,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add, size: 20),
                            SizedBox(width: 3),
                            Text(
                              'Add',
                              style: TextStyle(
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

          const SizedBox(height: 15),
          const Divider(height: 1, color: Color(0xFFEDF0F2)),
          const SizedBox(height: 13),

          if (codes.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No course code available',
                style: TextStyle(
                  color: secondaryTextColor,
                  fontSize: 13,
                ),
              ),
            )
          else
            ...List.generate(codes.length, (index) {
              final code = codes[index];

              final courseCode = codeOf(code);
              final institute = instituteOf(code);
              final program = programOf(code);

              return Container(
                width: double.infinity,
                margin: EdgeInsets.only(
                  bottom: index == codes.length - 1 ? 0 : 9,
                ),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F9FB),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: const Color(0xFFE5EAEE),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.confirmation_number,
                          size: 17,
                          color: primaryColor,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            courseCode.isEmpty
                                ? 'Course code not available'
                                : courseCode,
                            style: const TextStyle(
                              color: primaryColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (institute.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _metadataRow('Institute', institute),
                    ],
                    if (program.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      _metadataRow('Program', program),
                    ],
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _metadataRow(String label, String value) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          fontSize: 12,
          color: secondaryTextColor,
        ),
        children: [
          TextSpan(
            text: '$label: ',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: darkColor,
            ),
          ),
          TextSpan(text: value),
        ],
      ),
    );
  }

  // ============================================================
  // MY COURSE CARD
  // WITH COURSE CONTENT UPLOAD
  // ============================================================

  Widget buildMyCourseCard(dynamic course) {
    final id = courseIdOf(course);
    final name = courseNameOf(course);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // COURSE INFORMATION
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                if (course is Map) {
                  openCourseDetails(
                    Map<String, dynamic>.from(course),
                  );
                }
              },
              child: Row(
                children: [
                  Container(
                    height: 55,
                    width: 55,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF5F3),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
                      color: primaryColor,
                      size: 29,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: darkColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 7),
                        const Row(
                          children: [
                            Icon(
                              Icons.folder_open_outlined,
                              color: secondaryTextColor,
                              size: 15,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'View course materials',
                              style: TextStyle(
                                fontSize: 12,
                                color: secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: secondaryTextColor,
                    size: 25,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            const Divider(height: 1, color: borderColor),
            const SizedBox(height: 14),

            // UPLOAD COURSE CONTENT
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: id > 0
                    ? () => uploadCourseContent(id)
                    : null,
                icon: const Icon(
                  Icons.cloud_upload_outlined,
                  size: 18,
                ),
                label: const Text(
                  'Upload Content',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryColor,
                  side: const BorderSide(color: primaryColor),
                  padding: const EdgeInsets.symmetric(
                    vertical: 13,
                    horizontal: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget buildEmptyState({
    required IconData icon,
    required String title,
    required String message,
    VoidCallback? onRetry,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 85,
              width: 85,
              decoration: const BoxDecoration(
                color: Color(0xFFEAF5F3),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: primaryColor,
                size: 40,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: darkColor,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: secondaryTextColor,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ============================================================
  // CATALOG BODY
  // ============================================================

  Widget buildCatalogBody() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: primaryColor,
        ),
      );
    }

    if (searchError.isNotEmpty && catalogCourses.isEmpty) {
      return buildEmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Unable to load catalog',
        message: searchError,
        onRetry: () => fetchCatalog(
          search: searchController.text,
        ),
      );
    }

    if (catalogCourses.isEmpty) {
      return buildEmptyState(
        icon: Icons.search_off_rounded,
        title: searchController.text.trim().isEmpty
            ? 'No available courses'
            : 'No matching courses found',
        message: searchController.text.trim().isEmpty
            ? 'All available courses have already been added, or no courses are available.'
            : 'Try another course name or course code.',
        onRetry: clearSearch,
      );
    }

    return RefreshIndicator(
      color: primaryColor,
      onRefresh: () => fetchCatalog(
        search: searchController.text,
      ),
      child: ListView.builder(
        keyboardDismissBehavior:
            ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(21, 18, 21, 25),
        itemCount: catalogCourses.length,
        itemBuilder: (context, index) {
          return buildCatalogCard(catalogCourses[index]);
        },
      ),
    );
  }

  // ============================================================
  // MY COURSES BODY
  // ============================================================

  Widget buildMyCoursesBody() {
    if (isMyCoursesLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: primaryColor,
        ),
      );
    }

    if (myCoursesError.isNotEmpty && myCourses.isEmpty) {
      return buildEmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Unable to load courses',
        message: myCoursesError,
        onRetry: () => fetchMyCourses(),
      );
    }

    if (myCourses.isEmpty) {
      return buildEmptyState(
        icon: Icons.menu_book_outlined,
        title: 'No enrolled courses',
        message: 'Add a course from the Course Catalog to get started.',
        onRetry: () {
          setState(() {
            isMyCoursesView = false;
          });
        },
      );
    }

    return RefreshIndicator(
      color: primaryColor,
      onRefresh: fetchMyCourses,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(21, 18, 21, 25),
        itemCount: myCourses.length,
        itemBuilder: (context, index) {
          return buildMyCourseCard(myCourses[index]);
        },
      ),
    );
  }

  // ============================================================
  // MAIN BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: scaffoldKey,
      backgroundColor: pageColor,
      drawer: const StudentDrawer(),
      appBar: buildAppBar(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildPageHeader(),
                if (!isMyCoursesView) ...[
                  buildSearchBar(),
                  const SizedBox(height: 18),
                ] else
                  const SizedBox(height: 5),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(21, 17, 21, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isMyCoursesView
                      ? 'Your Enrollments'
                      : 'Available Courses',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: darkColor,
                    fontSize: 16,
                  ),
                ),
                Text(
                  isMyCoursesView
                      ? '${myCourses.length} courses'
                      : '${catalogCourses.length} found',
                  style: const TextStyle(
                    color: primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: isMyCoursesView
                ? buildMyCoursesBody()
                : buildCatalogBody(),
          ),
        ],
      ),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        elevation: 10,
        selectedItemColor: primaryColor,
        unselectedItemColor: const Color(0xFF94A3B8),
        selectedLabelStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
        onTap: onTapBottom,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month_outlined),
            activeIcon: Icon(Icons.calendar_month),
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
            icon: Icon(Icons.school_outlined),
            activeIcon: Icon(Icons.school),
            label: 'Classes',
          ),
        ],
      ),
    );
  }
}

// ============================================================
// STUDENT COURSE CONTENT SCREEN
//
// GET /api/Student/my-course-content/{courseId}
// ============================================================

class StudentCourseContentScreen extends StatefulWidget {
  final int courseId;
  final String courseName;

  const StudentCourseContentScreen({
    super.key,
    required this.courseId,
    required this.courseName,
  });

  @override
  State<StudentCourseContentScreen> createState() =>
      _StudentCourseContentScreenState();
}

class _StudentCourseContentScreenState
    extends State<StudentCourseContentScreen> {
  bool isLoading = true;
  String errorMessage = '';

  List<dynamic> courseContents = [];

  @override
  void initState() {
    super.initState();
    fetchCourseContent();
  }

  // ============================================================
  // GET COURSE CONTENT API
  // ============================================================

  Future<void> fetchCourseContent() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      final response = await ApiClient.get(
        '/api/Student/my-course-content/${widget.courseId}',
      );

      final data = await ApiClient.decodeJson(response);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          courseContents =
              data is Map && data['data'] is List
                  ? data['data']
                  : [];
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
          errorMessage = data is Map
              ? (data['message']?.toString() ??
                  'Unable to load course content.')
              : 'Unable to load course content.';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Error loading content: $e';
      });
    }
  }

  // ============================================================
  // FILE URL
  // ============================================================

  String getFileUrl(String path) {
    String cleanPath = path.trim();

    if (cleanPath.isEmpty) return '';

    if (cleanPath.startsWith('http://') ||
        cleanPath.startsWith('https://')) {
      return cleanPath;
    }

    String base = apiBaseUrl.trim();

    while (base.endsWith('/')) {
      base = base.substring(0, base.length - 1);
    }

    if (base.toLowerCase().endsWith('/api')) {
      base = base.substring(0, base.length - 4);
    }

    if (!cleanPath.startsWith('/')) {
      cleanPath = '/$cleanPath';
    }

    return '$base$cleanPath';
  }

  // ============================================================
  // FILE HELPERS
  // ============================================================

  bool isImageFile(String name) {
    final lower = name.toLowerCase();

    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png');
  }

  IconData fileIcon(String name) {
    final lower = name.toLowerCase();

    if (lower.endsWith('.pdf')) {
      return Icons.picture_as_pdf_rounded;
    }

    if (lower.endsWith('.doc') || lower.endsWith('.docx')) {
      return Icons.description_rounded;
    }

    if (isImageFile(lower)) {
      return Icons.image_rounded;
    }

    return Icons.insert_drive_file_rounded;
  }

  String formatDate(dynamic value) {
    if (value == null) return '';

    try {
      final date = DateTime.parse(value.toString()).toLocal();

      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    } catch (_) {
      return value.toString();
    }
  }

  void showMessage(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              error ? Colors.red.shade700 : primaryColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // ============================================================
  // OPEN DOCUMENT
  // ============================================================

  Future<void> openFile(String url) async {
    if (url.isEmpty) {
      showMessage('File URL is not available.', error: true);
      return;
    }

    try {
      final uri = Uri.parse(url);

      final success = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!success && mounted) {
        showMessage('Unable to open file.', error: true);
      }
    } catch (e) {
      if (mounted) {
        showMessage('Unable to open file: $e', error: true);
      }
    }
  }

  // ============================================================
  // IMAGE PREVIEW
  // ============================================================

  Widget buildImage(String url) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: Container(
        constraints: const BoxConstraints(
          maxHeight: 350,
          minHeight: 150,
        ),
        width: double.infinity,
        color: pageColor,
        child: Image.network(
          url,
          fit: BoxFit.contain,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;

            return const SizedBox(
              height: 200,
              child: Center(
                child: CircularProgressIndicator(
                  color: primaryColor,
                ),
              ),
            );
          },
          errorBuilder: (_, __, ___) {
            return const SizedBox(
              height: 180,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.broken_image_outlined,
                      size: 45,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 8),
                    Text('Unable to load image'),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ============================================================
  // DOCUMENT CARD
  // ============================================================

  Widget buildDocument(String name, String url) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: pageColor,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            height: 49,
            width: 49,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF5F3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              fileIcon(name),
              color: primaryColor,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: darkColor,
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => openFile(url),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Open'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CONTENT CARD
  // ============================================================

  Widget buildContentCard(Map<String, dynamic> content) {
    final title =
        (content['title'] ?? 'Course Content').toString();

    final description =
        (content['description'] ?? '').toString();

    final fileName =
        (content['file_name'] ?? '').toString();

    final filePath =
        (content['file_path'] ?? '').toString();

    final uploadedDate = content['uploaded_date'];

    final fileUrl = getFileUrl(filePath);

    final displayName = fileName.trim().isNotEmpty
        ? fileName
        : (filePath.isNotEmpty
            ? filePath.split('/').last
            : 'Course Content');

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF5F3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: primaryColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: darkColor,
                      ),
                    ),
                    if (uploadedDate != null) ...[
                      const SizedBox(height: 5),
                      Text(
                        'Uploaded: ${formatDate(uploadedDate)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: secondaryTextColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          if (description.trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Description',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: darkColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: secondaryTextColor,
              ),
            ),
          ],

          if (fileUrl.isNotEmpty) ...[
            const SizedBox(height: 16),
            if (isImageFile(displayName))
              buildImage(fileUrl)
            else
              buildDocument(displayName, fileUrl),
          ] else ...[
            const SizedBox(height: 12),
            const Text(
              'No file available.',
              style: TextStyle(
                color: secondaryTextColor,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // COURSE CONTENT SCREEN BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: darkColor),
        title: Text(
          widget.courseName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: darkColor,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: fetchCourseContent,
            tooltip: 'Refresh',
            icon: const Icon(
              Icons.refresh,
              color: primaryColor,
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Course Materials',
                  style: TextStyle(
                    color: darkColor,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'View your uploaded notes and learning materials.',
                  style: TextStyle(
                    color: secondaryTextColor,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '${courseContents.length} materials',
                  style: const TextStyle(
                    color: primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: primaryColor,
              onRefresh: fetchCourseContent,
              child: isLoading
                  ? ListView(
                      physics:
                          const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(
                          height: 300,
                          child: Center(
                            child: CircularProgressIndicator(
                              color: primaryColor,
                            ),
                          ),
                        ),
                      ],
                    )
                  : errorMessage.isNotEmpty
                      ? ListView(
                          physics:
                              const AlwaysScrollableScrollPhysics(),
                          children: [
                            SizedBox(
                              height: 350,
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(25),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.cloud_off_outlined,
                                        size: 48,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(height: 15),
                                      Text(
                                        errorMessage,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: secondaryTextColor,
                                        ),
                                      ),
                                      const SizedBox(height: 15),
                                      ElevatedButton(
                                        onPressed: fetchCourseContent,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: primaryColor,
                                          foregroundColor: Colors.white,
                                        ),
                                        child: const Text('Try Again'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : courseContents.isEmpty
                          ? ListView(
                              physics:
                                  const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(
                                  height: 350,
                                  child: Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          height: 85,
                                          width: 85,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFEAF5F3),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.folder_open_outlined,
                                            color: primaryColor,
                                            size: 42,
                                          ),
                                        ),
                                        const SizedBox(height: 17),
                                        const Text(
                                          'No Course Content',
                                          style: TextStyle(
                                            color: darkColor,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 7),
                                        const Text(
                                          'No content has been uploaded\nfor this course yet.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: secondaryTextColor,
                                            height: 1.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : ListView.builder(
                              physics:
                                  const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(20),
                              itemCount: courseContents.length,
                              itemBuilder: (context, index) {
                                final item = courseContents[index];

                                if (item is! Map) {
                                  return const SizedBox.shrink();
                                }

                                return buildContentCard(
                                  Map<String, dynamic>.from(item),
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }
}





































// import 'dart:async';
// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:file_picker/file_picker.dart';
// import 'package:house_of_tutor/StudentHome.dart';
// import 'package:house_of_tutor/StudentAllClasses.dart';
// import 'package:house_of_tutor/StudentCourses.dart';
// import 'package:house_of_tutor/StudentDrawer.dart';
// import 'package:house_of_tutor/services/api_client.dart';
// import 'package:house_of_tutor/services/api_config.dart';
// import 'package:url_launcher/url_launcher.dart';

// // ============================================================
// // COLORS
// // ============================================================

// const Color primaryColor = Color(0xFF1E8E7E);
// const Color pageColor = Color(0xFFF6F8FA);
// const Color darkColor = Color(0xFF202C3B);
// const Color secondaryTextColor = Color(0xFF718096);
// const Color borderColor = Color(0xFFE3E9EE);

// // ============================================================
// // STUDENT ADD COURSES
// // ============================================================

// class StudentAddCourses extends StatefulWidget {
//   const StudentAddCourses({super.key});

//   @override
//   State<StudentAddCourses> createState() => _StudentAddCoursesState();
// }

// class _StudentAddCoursesState extends State<StudentAddCourses> {
//   final GlobalKey<ScaffoldState> scaffoldKey =
//       GlobalKey<ScaffoldState>();

//   final TextEditingController searchController =
//       TextEditingController();

//   Timer? searchTimer;

//   bool isLoading = true;
//   bool isMyCoursesLoading = false;
//   bool isMyCoursesView = false;

//   String searchError = '';
//   String myCoursesError = '';

//   List<dynamic> catalogCourses = [];
//   List<dynamic> myCourses = [];

//   final Set<int> addingCourseIds = {};

//   // Tracks courses currently being withdrawn.
//   final Set<int> leavingCourseGroupIds = {};

//   int selectedIndex = 1;

//   @override
//   void initState() {
//     super.initState();
//     loadInitialData();
//   }

//   @override
//   void dispose() {
//     searchTimer?.cancel();
//     searchController.dispose();
//     super.dispose();
//   }

//   // ============================================================
//   // COMMON HELPERS
//   // ============================================================

//   int courseIdOf(dynamic course) {
//     if (course is! Map) return 0;

//     return int.tryParse(
//           (course['course_id'] ??
//                   course['courseId'] ??
//                   course['CourseId'] ??
//                   0)
//               .toString(),
//         ) ??
//         0;
//   }

//   String courseNameOf(dynamic course) {
//     if (course is! Map) return 'Unknown Course';

//     return (course['course_name'] ??
//             course['course_title'] ??
//             course['CourseTitle'] ??
//             'Unknown Course')
//         .toString();
//   }

//   // IMPORTANT:
//   // Leave Course API requires RequestGroupId, NOT CourseId.
//   int requestGroupIdOf(dynamic course) {
//     if (course is! Map) return 0;

//     final value = course['request_group_id'] ??
//         course['requestGroupId'] ??
//         course['RequestGroupId'];

//     return int.tryParse(value?.toString() ?? '') ?? 0;
//   }

//   List<dynamic> extractList(dynamic data) {
//     if (data is List) return data;

//     if (data is Map) {
//       if (data['data'] is List) {
//         return data['data'];
//       }

//       if (data['courses'] is List) {
//         return data['courses'];
//       }
//     }

//     return [];
//   }

//   String responseMessage(dynamic data, String fallback) {
//     if (data is Map && data['message'] != null) {
//       return data['message'].toString();
//     }

//     return fallback;
//   }

//   void showMessage(String message, {bool error = false}) {
//     if (!mounted) return;

//     ScaffoldMessenger.of(context)
//       ..hideCurrentSnackBar()
//       ..showSnackBar(
//         SnackBar(
//           content: Text(message),
//           backgroundColor:
//               error ? Colors.red.shade700 : primaryColor,
//           behavior: SnackBarBehavior.floating,
//           margin: const EdgeInsets.all(12),
//           duration: const Duration(seconds: 3),
//         ),
//       );
//   }

//   // ============================================================
//   // INITIAL DATA
//   // ============================================================

//   Future<void> loadInitialData() async {
//     await Future.wait([
//       fetchCatalog(),
//       fetchMyCourses(silent: true),
//     ]);
//   }

//   // ============================================================
//   // API 1: GET AVAILABLE COURSES
//   //
//   // GET /api/Student/all-courses?search=
//   // ============================================================

//   Future<void> fetchCatalog({String search = ''}) async {
//     if (!mounted) return;

//     setState(() {
//       isLoading = true;
//       searchError = '';
//     });

//     try {
//       String url = '/api/Student/all-courses';

//       if (search.trim().isNotEmpty) {
//         url += '?search=${Uri.encodeQueryComponent(search.trim())}';
//       }

//       final response = await ApiClient.get(url);
//       final data = await ApiClient.decodeJson(response);

//       if (!mounted) return;

//       if (response.statusCode == 200) {
//         setState(() {
//           catalogCourses = extractList(data);
//           isLoading = false;
//           searchError = '';
//         });
//       } else {
//         setState(() {
//           isLoading = false;
//           searchError = responseMessage(
//             data,
//             'Unable to load course catalog.',
//           );
//         });
//       }
//     } catch (e) {
//       if (!mounted) return;

//       setState(() {
//         isLoading = false;
//         searchError = 'Error loading courses: $e';
//       });
//     }
//   }

//   // ============================================================
//   // SEARCH WITH DEBOUNCE
//   // ============================================================

//   void onSearchChanged(String value) {
//     searchTimer?.cancel();

//     searchTimer = Timer(
//       const Duration(milliseconds: 450),
//       () {
//         if (!mounted) return;
//         fetchCatalog(search: value);
//       },
//     );
//   }

//   void clearSearch() {
//     searchTimer?.cancel();
//     searchController.clear();
//     fetchCatalog();
//   }

//   // ============================================================
//   // API 2: GET MY ENROLLED COURSES
//   //
//   // GET /api/Student/my-courses-for-student-add-courses
//   //
//   // Backend must return:
//   // course_id
//   // course_name
//   // request_group_id
//   // ============================================================

//   Future<void> fetchMyCourses({bool silent = false}) async {
//     if (!mounted) return;

//     if (!silent) {
//       setState(() {
//         isMyCoursesLoading = true;
//         myCoursesError = '';
//       });
//     }

//     try {
//       final response = await ApiClient.get(
//         '/api/Student/my-courses-for-student-add-courses',
//       );

//       final data = await ApiClient.decodeJson(response);

//       if (!mounted) return;

//       if (response.statusCode == 200) {
//         setState(() {
//           myCourses = extractList(data);
//           isMyCoursesLoading = false;
//           myCoursesError = '';
//         });
//       } else {
//         setState(() {
//           isMyCoursesLoading = false;
//           myCoursesError = responseMessage(
//             data,
//             'Unable to load your courses.',
//           );
//         });
//       }
//     } catch (e) {
//       if (!mounted) return;

//       setState(() {
//         isMyCoursesLoading = false;
//         myCoursesError = 'Error loading your courses: $e';
//       });
//     }
//   }

//   // ============================================================
//   // API 3: ADD COURSE
//   //
//   // POST /api/Student/add-courses
//   // BODY: { "courseIds": [1], "planKey": "normal" | "fast8" | "fast4" }
//   //
//   // INTEGRATION FIX:
//   // The updated backend REQUIRES planKey with every enrollment.
//   // Without it the API replies 400:
//   //   "Choose Normal (16/1), Fast Track (8/2), or Fast Track (4/4)."
//   // handleAddCourse() now asks for the plan first (see
//   // _showCoursePlanDialog) and passes it here.
//   // ============================================================

//   Future<String?> addStudentCourse(
//     int courseId, {
//     required String planKey,
//   }) async {
//     if (courseId <= 0) {
//       return 'Invalid course ID.';
//     }

//     if (addingCourseIds.contains(courseId)) {
//       return 'Please wait.';
//     }

//     setState(() {
//       addingCourseIds.add(courseId);
//     });

//     try {
//       final response = await ApiClient.post(
//         '/api/Student/add-courses',
//         {
//           'courseIds': [courseId],
//           'planKey': planKey,
//         },
//       );

//       final data = await ApiClient.decodeJson(response);

//       if (!mounted) return 'Screen is no longer available.';

//       if (response.statusCode == 200) {
//         setState(() {
//           catalogCourses.removeWhere(
//             (course) => courseIdOf(course) == courseId,
//           );
//         });

//         await fetchMyCourses(silent: true);

//         if (mounted) {
//           showMessage(
//             responseMessage(data, 'Course added successfully.'),
//           );
//         }

//         return null;
//       }

//       return responseMessage(data, 'Unable to add course.');
//     } catch (e) {
//       return 'Error adding course: $e';
//     } finally {
//       if (mounted) {
//         setState(() {
//           addingCourseIds.remove(courseId);
//         });
//       }
//     }
//   }

//   Future<void> handleAddCourse(int id) async {
//     // INTEGRATION FIX:
//     // Ask for the course plan BEFORE enrolling, because the
//     // updated backend rejects add-courses without a planKey.
//     final planKey = await _showCoursePlanDialog();

//     if (planKey == null || !mounted) return; // user cancelled

//     final error = await addStudentCourse(
//       id,
//       planKey: planKey,
//     );

//     if (!mounted) return;

//     if (error != null) {
//       showMessage(error, error: true);
//     }
//   }

//   // ============================================================
//   // COURSE PLAN PICKER (new backend requirement)
//   //
//   // planKey values understood by POST /api/Student/add-courses:
//   //   normal -> Normal plan,     16 weeks, 1 class per week
//   //   fast8  -> Accelerated,      8 weeks, 2 classes per week
//   //   fast4  -> Accelerated,      4 weeks, 4 classes per week
//   //
//   // Returns the chosen planKey, or null when cancelled.
//   // ============================================================

//   Future<String?> _showCoursePlanDialog() {
//     return showDialog<String>(
//       context: context,
//       builder: (dialogContext) {
//         return AlertDialog(
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(20),
//           ),
//           title: Row(
//             children: [
//               const Icon(
//                 Icons.school,
//                 color: primaryColor,
//               ),
//               const SizedBox(width: 10),
//               const Expanded(
//                 child: Text(
//                   'Choose Course Plan',
//                   style: TextStyle(
//                     fontWeight: FontWeight.bold,
//                     color: darkColor,
//                     fontSize: 19,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           content: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               _planOption(
//                 dialogContext,
//                 planKey: 'normal',
//                 title: 'Normal',
//                 subtitle: '16 weeks  ·  1 class per week',
//               ),
//               const SizedBox(height: 10),
//               _planOption(
//                 dialogContext,
//                 planKey: 'fast8',
//                 title: 'Fast Track (8 weeks)',
//                 subtitle: '8 weeks  ·  2 classes per week',
//               ),
//               const SizedBox(height: 10),
//               _planOption(
//                 dialogContext,
//                 planKey: 'fast4',
//                 title: 'Fast Track (4 weeks)',
//                 subtitle: '4 weeks  ·  4 classes per week',
//               ),
//             ],
//           ),
//           actions: [
//             TextButton(
//               onPressed: () =>
//                   Navigator.pop(dialogContext),
//               child: const Text(
//                 'Cancel',
//                 style: TextStyle(
//                   color: secondaryTextColor,
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//             ),
//           ],
//         );
//       },
//     );
//   }

//   Widget _planOption(
//     BuildContext dialogContext, {
//     required String planKey,
//     required String title,
//     required String subtitle,
//   }) {
//     return InkWell(
//       borderRadius: BorderRadius.circular(12),
//       onTap: () =>
//           Navigator.pop(dialogContext, planKey),
//       child: Container(
//         width: double.infinity,
//         padding: const EdgeInsets.all(14),
//         decoration: BoxDecoration(
//           color: const Color(0xFFF8FAFC),
//           borderRadius: BorderRadius.circular(12),
//           border: Border.all(
//             color: const Color(0xFFDCE2E9),
//           ),
//         ),
//         child: Row(
//           children: [
//             Expanded(
//               child: Column(
//                 crossAxisAlignment:
//                     CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     title,
//                     style: const TextStyle(
//                       fontWeight: FontWeight.bold,
//                       color: darkColor,
//                       fontSize: 15,
//                     ),
//                   ),
//                   const SizedBox(height: 3),
//                   Text(
//                     subtitle,
//                     style: const TextStyle(
//                       color: secondaryTextColor,
//                       fontSize: 12.5,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//             const Icon(
//               Icons.add_circle_outline,
//               color: primaryColor,
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // API 4: LEAVE COURSE
//   //
//   // POST /api/Student/leave-course/{courseId}
//   //
//   // INTEGRATION FIX:
//   // The updated backend does NOT return request_group_id from
//   // "my-courses-for-student-add-courses", and the leave-course
//   // route is keyed by CourseId, so this call now passes the
//   // course id (which the backend DOES return).
//   //
//   // NOTE: The matching "leave-course/{courseId}" endpoint must
//   // exist in StudentController.cs — see INTEGRATION_FIXES.md
//   // (Part B) for the small backend method to add.
//   // ============================================================

//   Future<void> leaveCourse(int courseId) async {
//     if (courseId <= 0) {
//       showMessage(
//         'Course ID is missing. Please refresh and try again.',
//         error: true,
//       );
//       return;
//     }

//     if (leavingCourseGroupIds.contains(courseId)) {
//       return;
//     }

//     // Confirmation popup.
//     final bool? confirmed = await showDialog<bool>(
//       context: context,
//       builder: (dialogContext) {
//         return AlertDialog(
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(20),
//           ),
//           title: Row(
//             children: [
//               Icon(
//                 Icons.warning_amber_rounded,
//                 color: Colors.red.shade600,
//                 size: 28,
//               ),
//               const SizedBox(width: 10),
//               const Expanded(
//                 child: Text(
//                   'Leave Course?',
//                   style: TextStyle(
//                     fontWeight: FontWeight.bold,
//                     color: darkColor,
//                     fontSize: 19,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           content: const Text(
//             'Are you sure you want to leave this course?\n\n'
//             'Your future classes will be cancelled. '
//             'Your completed classes and payment records will be preserved.\n\n'
//             'You cannot undo this action.',
//             style: TextStyle(
//               fontSize: 14,
//               height: 1.5,
//               color: secondaryTextColor,
//             ),
//           ),
//           actions: [
//             TextButton(
//               onPressed: () {
//                 Navigator.pop(dialogContext, false);
//               },
//               child: const Text(
//                 'Keep Course',
//                 style: TextStyle(
//                   color: secondaryTextColor,
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//             ),
//             ElevatedButton(
//               onPressed: () {
//                 Navigator.pop(dialogContext, true);
//               },
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: Colors.red.shade600,
//                 foregroundColor: Colors.white,
//                 elevation: 0,
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//               ),
//               child: const Text(
//                 'Yes, Leave',
//                 style: TextStyle(fontWeight: FontWeight.bold),
//               ),
//             ),
//           ],
//         );
//       },
//     );

//     if (confirmed != true || !mounted) return;

//     setState(() {
//       leavingCourseGroupIds.add(courseId);
//     });

//     try {
//       final response = await ApiClient.post(
//         '/api/Student/leave-course/$courseId',
//         {},
//       );

//       final data = await ApiClient.decodeJson(response);

//       if (!mounted) return;

//       if (response.statusCode == 200) {
//         showMessage(
//           responseMessage(
//             data,
//             'You have successfully left the course.',
//           ),
//         );

//         // Refresh the course list.
//         await fetchMyCourses(silent: true);
//       } else {
//         showMessage(
//           responseMessage(
//             data,
//             'Unable to leave this course.',
//           ),
//           error: true,
//         );
//       }
//     } catch (e) {
//       if (mounted) {
//         showMessage(
//           'Error leaving course: $e',
//           error: true,
//         );
//       }
//     } finally {
//       if (mounted) {
//         setState(() {
//           leavingCourseGroupIds.remove(courseId);
//         });
//       }
//     }
//   }

//   // ============================================================
//   // COURSE CODE HELPERS
//   // ============================================================

//   List<dynamic> courseCodesOf(dynamic course) {
//     if (course is! Map) return [];

//     final codes = course['course_codes'] ??
//         course['courseCodes'] ??
//         course['CourseCodes'];

//     return codes is List ? codes : [];
//   }

//   String codeOf(dynamic code) {
//     if (code is! Map) return '';

//     return (code['course_code'] ??
//             code['courseCode'] ??
//             code['CourseCode1'] ??
//             '')
//         .toString();
//   }

//   String instituteOf(dynamic code) {
//     if (code is! Map) return '';
//     return (code['institute'] ?? '').toString();
//   }

//   String programOf(dynamic code) {
//     if (code is! Map) return '';
//     return (code['program'] ?? '').toString();
//   }

//   // ============================================================
//   // BOTTOM NAVIGATION
//   // ============================================================

//   void onTapBottom(int index) {
//     if (index == selectedIndex) return;

//     Widget? screen;

//     switch (index) {
//       case 0:
//         screen = const StudentHome();
//         break;
//       case 2:
//         screen = const StudentCourses();
//         break;
//       case 3:
//         screen = const StudentAllClasses();
//         break;
//     }

//     if (screen == null) return;

//     Navigator.pushReplacement(
//       context,
//       MaterialPageRoute(
//         builder: (_) => screen!,
//       ),
//     );
//   }

//   // ============================================================
//   // UPLOAD COURSE CONTENT
//   //
//   // POST /api/Student/upload-course-content
//   // ============================================================

//   Future<void> uploadCourseContent(int courseId) async {
//     final result = await FilePicker.platform.pickFiles(
//       type: FileType.custom,
//       allowedExtensions: [
//         'pdf',
//         'doc',
//         'docx',
//         'jpg',
//         'jpeg',
//         'png',
//       ],
//     );

//     if (result == null) return;

//     final selectedFile = result.files.single;

//     if (selectedFile.path == null) {
//       showMessage(
//         'Unable to access selected file.',
//         error: true,
//       );
//       return;
//     }

//     final file = File(selectedFile.path!);

//     if (!await file.exists()) {
//       showMessage('Selected file does not exist.', error: true);
//       return;
//     }

//     final fileSize = await file.length();

//     if (fileSize <= 0) {
//       showMessage('Selected file is empty.', error: true);
//       return;
//     }

//     if (fileSize > 100 * 1024 * 1024) {
//       showMessage('Maximum file size is 100 MB.', error: true);
//       return;
//     }

//     final titleController = TextEditingController();
//     final descriptionController = TextEditingController();

//     final shouldUpload = await showDialog<bool>(
//       context: context,
//       builder: (dialogContext) {
//         return AlertDialog(
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(20),
//           ),
//           title: const Text(
//             'Upload Course Content',
//             style: TextStyle(
//               fontWeight: FontWeight.bold,
//               color: darkColor,
//             ),
//           ),
//           content: SingleChildScrollView(
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: const Color(0xFFEAF5F3),
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                   child: Row(
//                     children: [
//                       const Icon(
//                         Icons.insert_drive_file_outlined,
//                         color: primaryColor,
//                         size: 28,
//                       ),
//                       const SizedBox(width: 10),
//                       Expanded(
//                         child: Text(
//                           selectedFile.name,
//                           maxLines: 2,
//                           overflow: TextOverflow.ellipsis,
//                           style: const TextStyle(fontSize: 12),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(height: 17),
//                 TextField(
//                   controller: titleController,
//                   decoration: const InputDecoration(
//                     labelText: 'Content Title *',
//                     hintText: 'Example: Week 1 Notes',
//                     prefixIcon: Icon(Icons.title),
//                     border: OutlineInputBorder(),
//                   ),
//                 ),
//                 const SizedBox(height: 13),
//                 TextField(
//                   controller: descriptionController,
//                   maxLines: 3,
//                   decoration: const InputDecoration(
//                     labelText: 'Description',
//                     hintText: 'Enter content description',
//                     prefixIcon: Icon(Icons.description_outlined),
//                     border: OutlineInputBorder(),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           actions: [
//             TextButton(
//               onPressed: () {
//                 Navigator.pop(dialogContext, false);
//               },
//               child: const Text('Cancel'),
//             ),
//             ElevatedButton(
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: primaryColor,
//                 foregroundColor: Colors.white,
//               ),
//               onPressed: () {
//                 if (titleController.text.trim().isEmpty) {
//                   showMessage(
//                     'Please enter content title.',
//                     error: true,
//                   );
//                   return;
//                 }

//                 Navigator.pop(dialogContext, true);
//               },
//               child: const Text('Continue'),
//             ),
//           ],
//         );
//       },
//     );

//     if (shouldUpload != true || !mounted) {
//       titleController.dispose();
//       descriptionController.dispose();
//       return;
//     }

//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (_) => const Center(
//         child: Card(
//           child: Padding(
//             padding: EdgeInsets.all(25),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 CircularProgressIndicator(color: primaryColor),
//                 SizedBox(height: 15),
//                 Text('Uploading course content...'),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );

//     try {
//       final response = await ApiClient.uploadFile(
//         '/api/Student/upload-course-content',
//         fields: {
//           'course_id': courseId.toString(),
//           'title': titleController.text.trim(),
//           'description': descriptionController.text.trim(),
//         },
//         fileFieldName: 'file',
//         file: file,
//       );

//       final data = await ApiClient.decodeJson(response);

//       if (!mounted) return;

//       Navigator.of(context, rootNavigator: true).pop();

//       if (response.statusCode == 200) {
//         showMessage(
//           responseMessage(
//             data,
//             'Course content uploaded successfully.',
//           ),
//         );
//       } else {
//         showMessage(
//           responseMessage(
//             data,
//             'Course content upload failed.',
//           ),
//           error: true,
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;

//       Navigator.of(context, rootNavigator: true).pop();

//       showMessage(
//         'Upload failed: $e',
//         error: true,
//       );
//     } finally {
//       titleController.dispose();
//       descriptionController.dispose();
//     }
//   }

//   // ============================================================
//   // OPEN COURSE CONTENT
//   // ============================================================

//   void openCourseDetails(Map<String, dynamic> course) {
//     final id = courseIdOf(course);

//     if (id <= 0) {
//       showMessage('Invalid course ID.', error: true);
//       return;
//     }

//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (_) => StudentCourseContentScreen(
//           courseId: id,
//           courseName: courseNameOf(course),
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // HEADER LOGO
//   // ============================================================

//   Widget buildLogo() {
//     return Image.asset(
//       'assets/images/logo.png',
//       width: 37,
//       height: 37,
//       errorBuilder: (_, __, ___) {
//         return const Icon(
//           Icons.school,
//           color: primaryColor,
//           size: 32,
//         );
//       },
//     );
//   }

//   // ============================================================
//   // APP BAR
//   // ============================================================

//   PreferredSizeWidget buildAppBar() {
//     return AppBar(
//       backgroundColor: Colors.white,
//       elevation: 0,
//       scrolledUnderElevation: 0,
//       toolbarHeight: 75,
//       leading: IconButton(
//         onPressed: () {
//           scaffoldKey.currentState?.openDrawer();
//         },
//         icon: Container(
//           height: 43,
//           width: 43,
//           decoration: BoxDecoration(
//             color: const Color(0xFFF5F7F8),
//             borderRadius: BorderRadius.circular(13),
//           ),
//           child: const Icon(
//             Icons.menu,
//             color: darkColor,
//             size: 25,
//           ),
//         ),
//       ),
//       title: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           buildLogo(),
//           const SizedBox(width: 9),
//           const Text(
//             'House of Tutor',
//             style: TextStyle(
//               color: primaryColor,
//               fontWeight: FontWeight.w800,
//               fontSize: 19,
//             ),
//           ),
//         ],
//       ),
//       centerTitle: true,
//     );
//   }

//   // ============================================================
//   // PAGE HEADER
//   // ============================================================

//   Widget buildPageHeader() {
//     return Padding(
//       padding: const EdgeInsets.fromLTRB(21, 23, 21, 18),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Expanded(
//                 child: Text(
//                   isMyCoursesView ? 'My Courses' : 'Course Catalog',
//                   style: const TextStyle(
//                     fontSize: 26,
//                     fontWeight: FontWeight.w800,
//                     color: darkColor,
//                     letterSpacing: -0.5,
//                   ),
//                 ),
//               ),
//               _roundAction(
//                 icon: Icons.refresh,
//                 onTap: () {
//                   if (isMyCoursesView) {
//                     fetchMyCourses();
//                   } else {
//                     fetchCatalog(
//                       search: searchController.text,
//                     );
//                   }
//                 },
//               ),
//             ],
//           ),
//           const SizedBox(height: 7),
//           Text(
//             isMyCoursesView
//                 ? 'Manage your enrolled courses and learning materials.'
//                 : 'Search by course name or course code',
//             style: const TextStyle(
//               fontSize: 15,
//               color: secondaryTextColor,
//               height: 1.4,
//             ),
//           ),
//           const SizedBox(height: 19),

//           Container(
//             padding: const EdgeInsets.all(4),
//             decoration: BoxDecoration(
//               color: const Color(0xFFECEFF1),
//               borderRadius: BorderRadius.circular(13),
//             ),
//             child: Row(
//               children: [
//                 Expanded(
//                   child: _viewTab(
//                     title: 'Course Catalog',
//                     selected: !isMyCoursesView,
//                     onTap: () {
//                       setState(() {
//                         isMyCoursesView = false;
//                       });
//                     },
//                   ),
//                 ),
//                 Expanded(
//                   child: _viewTab(
//                     title: 'My Courses (${myCourses.length})',
//                     selected: isMyCoursesView,
//                     onTap: () {
//                       setState(() {
//                         isMyCoursesView = true;
//                       });
//                       fetchMyCourses(silent: true);
//                     },
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _viewTab({
//     required String title,
//     required bool selected,
//     required VoidCallback onTap,
//   }) {
//     return GestureDetector(
//       onTap: onTap,
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 180),
//         padding: const EdgeInsets.symmetric(vertical: 12),
//         decoration: BoxDecoration(
//           color: selected ? Colors.white : Colors.transparent,
//           borderRadius: BorderRadius.circular(10),
//           boxShadow: selected
//               ? [
//                   BoxShadow(
//                     color: Colors.black.withOpacity(0.05),
//                     blurRadius: 5,
//                   ),
//                 ]
//               : [],
//         ),
//         child: Center(
//           child: Text(
//             title,
//             style: TextStyle(
//               fontSize: 12,
//               fontWeight:
//                   selected ? FontWeight.bold : FontWeight.w500,
//               color: selected ? primaryColor : secondaryTextColor,
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _roundAction({
//     required IconData icon,
//     required VoidCallback onTap,
//   }) {
//     return Material(
//       color: const Color(0xFFEAF5F3),
//       borderRadius: BorderRadius.circular(30),
//       child: InkWell(
//         borderRadius: BorderRadius.circular(30),
//         onTap: onTap,
//         child: SizedBox(
//           height: 43,
//           width: 43,
//           child: Icon(
//             icon,
//             color: primaryColor,
//           ),
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // SEARCH BAR
//   // ============================================================

//   Widget buildSearchBar() {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 21),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Container(
//             height: 58,
//             decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.circular(15),
//               border: Border.all(color: borderColor),
//               boxShadow: [
//                 BoxShadow(
//                   color: Colors.black.withOpacity(0.025),
//                   blurRadius: 8,
//                   offset: const Offset(0, 2),
//                 ),
//               ],
//             ),
//             child: TextField(
//               controller: searchController,
//               onChanged: onSearchChanged,
//               textInputAction: TextInputAction.search,
//               onSubmitted: (value) {
//                 searchTimer?.cancel();
//                 fetchCatalog(search: value);
//               },
//               decoration: InputDecoration(
//                 hintText: 'Search course name or code (e.g. OOP, CS)',
//                 hintStyle: TextStyle(
//                   color: Colors.blueGrey.shade300,
//                   fontSize: 13,
//                 ),
//                 prefixIcon: const Icon(
//                   Icons.search,
//                   color: secondaryTextColor,
//                   size: 25,
//                 ),
//                 suffixIcon: searchController.text.isNotEmpty
//                     ? IconButton(
//                         onPressed: clearSearch,
//                         icon: const Icon(
//                           Icons.close,
//                           color: secondaryTextColor,
//                         ),
//                       )
//                     : null,
//                 border: InputBorder.none,
//                 contentPadding: const EdgeInsets.symmetric(
//                   vertical: 18,
//                   horizontal: 10,
//                 ),
//               ),
//             ),
//           ),
//           const SizedBox(height: 9),
//           const Text(
//             'Search supports partial course names and course codes.',
//             style: TextStyle(
//               fontSize: 12,
//               color: secondaryTextColor,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ============================================================
//   // COURSE CATALOG CARD
//   // ============================================================

//   Widget buildCatalogCard(dynamic course) {
//     final id = courseIdOf(course);
//     final name = courseNameOf(course);
//     final codes = courseCodesOf(course);
//     final isAdding = addingCourseIds.contains(id);

//     return Container(
//       margin: const EdgeInsets.only(bottom: 14),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(19),
//         border: Border.all(color: borderColor),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.025),
//             blurRadius: 10,
//             offset: const Offset(0, 3),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             crossAxisAlignment: CrossAxisAlignment.center,
//             children: [
//               Container(
//                 width: 58,
//                 height: 58,
//                 decoration: BoxDecoration(
//                   color: const Color(0xFFEAF5FC),
//                   borderRadius: BorderRadius.circular(15),
//                 ),
//                 child: const Icon(
//                   Icons.school_rounded,
//                   color: Color(0xFF159AC8),
//                   size: 32,
//                 ),
//               ),
//               const SizedBox(width: 13),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       name,
//                       maxLines: 2,
//                       overflow: TextOverflow.ellipsis,
//                       style: const TextStyle(
//                         fontSize: 16,
//                         fontWeight: FontWeight.w800,
//                         color: darkColor,
//                       ),
//                     ),
//                     const SizedBox(height: 6),
//                     const Text(
//                       'Course Content required after adding',
//                       style: TextStyle(
//                         fontSize: 12,
//                         color: secondaryTextColor,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               const SizedBox(width: 8),
//               SizedBox(
//                 height: 43,
//                 child: ElevatedButton(
//                   onPressed: id <= 0 || isAdding
//                       ? null
//                       : () => handleAddCourse(id),
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: primaryColor,
//                     disabledBackgroundColor:
//                         primaryColor.withOpacity(0.5),
//                     foregroundColor: Colors.white,
//                     elevation: 0,
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 14,
//                     ),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                   ),
//                   child: isAdding
//                       ? const SizedBox(
//                           height: 19,
//                           width: 19,
//                           child: CircularProgressIndicator(
//                             color: Colors.white,
//                             strokeWidth: 2,
//                           ),
//                         )
//                       : const Row(
//                           mainAxisSize: MainAxisSize.min,
//                           children: [
//                             Icon(Icons.add, size: 20),
//                             SizedBox(width: 3),
//                             Text(
//                               'Add',
//                               style: TextStyle(
//                                 fontWeight: FontWeight.bold,
//                                 fontSize: 13,
//                               ),
//                             ),
//                           ],
//                         ),
//                 ),
//               ),
//             ],
//           ),

//           const SizedBox(height: 15),
//           const Divider(height: 1, color: Color(0xFFEDF0F2)),
//           const SizedBox(height: 13),

//           if (codes.isEmpty)
//             const Padding(
//               padding: EdgeInsets.symmetric(vertical: 8),
//               child: Text(
//                 'No course code available',
//                 style: TextStyle(
//                   color: secondaryTextColor,
//                   fontSize: 13,
//                 ),
//               ),
//             )
//           else
//             ...List.generate(codes.length, (index) {
//               final code = codes[index];

//               final courseCode = codeOf(code);
//               final institute = instituteOf(code);
//               final program = programOf(code);

//               return Container(
//                 width: double.infinity,
//                 margin: EdgeInsets.only(
//                   bottom: index == codes.length - 1 ? 0 : 9,
//                 ),
//                 padding: const EdgeInsets.all(12),
//                 decoration: BoxDecoration(
//                   color: const Color(0xFFF7F9FB),
//                   borderRadius: BorderRadius.circular(13),
//                   border: Border.all(
//                     color: const Color(0xFFE5EAEE),
//                   ),
//                 ),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Row(
//                       children: [
//                         const Icon(
//                           Icons.confirmation_number,
//                           size: 17,
//                           color: primaryColor,
//                         ),
//                         const SizedBox(width: 7),
//                         Expanded(
//                           child: Text(
//                             courseCode.isEmpty
//                                 ? 'Course code not available'
//                                 : courseCode,
//                             style: const TextStyle(
//                               color: primaryColor,
//                               fontWeight: FontWeight.w800,
//                               fontSize: 14,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                     if (institute.isNotEmpty) ...[
//                       const SizedBox(height: 8),
//                       _metadataRow('Institute', institute),
//                     ],
//                     if (program.isNotEmpty) ...[
//                       const SizedBox(height: 6),
//                       _metadataRow('Program', program),
//                     ],
//                   ],
//                 ),
//               );
//             }),
//         ],
//       ),
//     );
//   }

//   Widget _metadataRow(String label, String value) {
//     return RichText(
//       text: TextSpan(
//         style: const TextStyle(
//           fontSize: 12,
//           color: secondaryTextColor,
//         ),
//         children: [
//           TextSpan(
//             text: '$label: ',
//             style: const TextStyle(
//               fontWeight: FontWeight.w600,
//               color: darkColor,
//             ),
//           ),
//           TextSpan(text: value),
//         ],
//       ),
//     );
//   }

//   // ============================================================
//   // MY COURSE CARD
//   // WITH UPLOAD CONTENT AND LEAVE COURSE BUTTONS
//   // ============================================================

//   Widget buildMyCourseCard(dynamic course) {
//     final id = courseIdOf(course);
//     final name = courseNameOf(course);

//     // INTEGRATION FIX:
//     // The updated backend no longer exposes request_group_id,
//     // so "Leave Course" is keyed by CourseId instead.
//     final groupId = courseIdOf(course);

//     final isLeaving =
//         leavingCourseGroupIds.contains(groupId);

//     return Container(
//       margin: const EdgeInsets.only(bottom: 16),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(19),
//         border: Border.all(color: borderColor),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.035),
//             blurRadius: 12,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // COURSE INFORMATION
//             InkWell(
//               borderRadius: BorderRadius.circular(12),
//               onTap: () {
//                 if (course is Map) {
//                   openCourseDetails(
//                     Map<String, dynamic>.from(course),
//                   );
//                 }
//               },
//               child: Row(
//                 children: [
//                   Container(
//                     height: 55,
//                     width: 55,
//                     decoration: BoxDecoration(
//                       color: const Color(0xFFEAF5F3),
//                       borderRadius: BorderRadius.circular(15),
//                     ),
//                     child: const Icon(
//                       Icons.menu_book_rounded,
//                       color: primaryColor,
//                       size: 29,
//                     ),
//                   ),
//                   const SizedBox(width: 13),
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(
//                           name,
//                           maxLines: 2,
//                           overflow: TextOverflow.ellipsis,
//                           style: const TextStyle(
//                             color: darkColor,
//                             fontWeight: FontWeight.w800,
//                             fontSize: 16,
//                           ),
//                         ),
//                         const SizedBox(height: 7),
//                         const Row(
//                           children: [
//                             Icon(
//                               Icons.folder_open_outlined,
//                               color: secondaryTextColor,
//                               size: 15,
//                             ),
//                             SizedBox(width: 5),
//                             Text(
//                               'View course materials',
//                               style: TextStyle(
//                                 fontSize: 12,
//                                 color: secondaryTextColor,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),
//                   ),
//                   const Icon(
//                     Icons.chevron_right_rounded,
//                     color: secondaryTextColor,
//                     size: 25,
//                   ),
//                 ],
//               ),
//             ),

//             const SizedBox(height: 16),
//             const Divider(height: 1, color: borderColor),
//             const SizedBox(height: 14),

//             // COURSE ACTION BUTTONS
//             Row(
//               children: [
//                 // UPLOAD CONTENT
//                 Expanded(
//                   child: OutlinedButton.icon(
//                     onPressed: id > 0
//                         ? () => uploadCourseContent(id)
//                         : null,
//                     icon: const Icon(
//                       Icons.cloud_upload_outlined,
//                       size: 18,
//                     ),
//                     label: const Text(
//                       'Upload Content',
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                     style: OutlinedButton.styleFrom(
//                       foregroundColor: primaryColor,
//                       side: const BorderSide(
//                         color: primaryColor,
//                       ),
//                       padding: const EdgeInsets.symmetric(
//                         vertical: 12,
//                         horizontal: 8,
//                       ),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(11),
//                       ),
//                       textStyle: const TextStyle(
//                         fontSize: 12,
//                         fontWeight: FontWeight.w700,
//                       ),
//                     ),
//                   ),
//                 ),

//                 const SizedBox(width: 10),

//                 // LEAVE COURSE
//                 Expanded(
//                   child: ElevatedButton.icon(
//                     onPressed: groupId <= 0 || isLeaving
//                         ? null
//                         : () => leaveCourse(groupId),
//                     icon: isLeaving
//                         ? const SizedBox(
//                             height: 16,
//                             width: 16,
//                             child: CircularProgressIndicator(
//                               color: Colors.white,
//                               strokeWidth: 2,
//                             ),
//                           )
//                         : const Icon(
//                             Icons.logout_rounded,
//                             size: 17,
//                           ),
//                     label: Text(
//                       isLeaving ? 'Leaving...' : 'Leave Course',
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: Colors.red.shade600,
//                       disabledBackgroundColor: Colors.red.shade200,
//                       foregroundColor: Colors.white,
//                       disabledForegroundColor: Colors.white,
//                       elevation: 0,
//                       padding: const EdgeInsets.symmetric(
//                         vertical: 12,
//                         horizontal: 8,
//                       ),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(11),
//                       ),
//                       textStyle: const TextStyle(
//                         fontSize: 12,
//                         fontWeight: FontWeight.w700,
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             ),

//             // Missing group ID warning.
//             if (groupId <= 0) ...[
//               const SizedBox(height: 9),
//               Text(
//                 'Leave Course is unavailable because the course group ID was not returned by the API.',
//                 style: TextStyle(
//                   color: Colors.orange.shade800,
//                   fontSize: 11,
//                 ),
//               ),
//             ],
//           ],
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // EMPTY STATE
//   // ============================================================

//   Widget buildEmptyState({
//     required IconData icon,
//     required String title,
//     required String message,
//     VoidCallback? onRetry,
//   }) {
//     return Center(
//       child: SingleChildScrollView(
//         padding: const EdgeInsets.all(28),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Container(
//               height: 85,
//               width: 85,
//               decoration: const BoxDecoration(
//                 color: Color(0xFFEAF5F3),
//                 shape: BoxShape.circle,
//               ),
//               child: Icon(
//                 icon,
//                 color: primaryColor,
//                 size: 40,
//               ),
//             ),
//             const SizedBox(height: 18),
//             Text(
//               title,
//               textAlign: TextAlign.center,
//               style: const TextStyle(
//                 color: darkColor,
//                 fontSize: 18,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//             const SizedBox(height: 8),
//             Text(
//               message,
//               textAlign: TextAlign.center,
//               style: const TextStyle(
//                 color: secondaryTextColor,
//                 fontSize: 13,
//                 height: 1.5,
//               ),
//             ),
//             if (onRetry != null) ...[
//               const SizedBox(height: 18),
//               ElevatedButton.icon(
//                 onPressed: onRetry,
//                 icon: const Icon(Icons.refresh),
//                 label: const Text('Try Again'),
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: primaryColor,
//                   foregroundColor: Colors.white,
//                 ),
//               ),
//             ],
//           ],
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // CATALOG BODY
//   // ============================================================

//   Widget buildCatalogBody() {
//     if (isLoading) {
//       return const Center(
//         child: CircularProgressIndicator(
//           color: primaryColor,
//         ),
//       );
//     }

//     if (searchError.isNotEmpty && catalogCourses.isEmpty) {
//       return buildEmptyState(
//         icon: Icons.cloud_off_outlined,
//         title: 'Unable to load catalog',
//         message: searchError,
//         onRetry: () => fetchCatalog(
//           search: searchController.text,
//         ),
//       );
//     }

//     if (catalogCourses.isEmpty) {
//       return buildEmptyState(
//         icon: Icons.search_off_rounded,
//         title: searchController.text.trim().isEmpty
//             ? 'No available courses'
//             : 'No matching courses found',
//         message: searchController.text.trim().isEmpty
//             ? 'All available courses have already been added, or no courses are available.'
//             : 'Try another course name or course code.',
//         onRetry: clearSearch,
//       );
//     }

//     return RefreshIndicator(
//       color: primaryColor,
//       onRefresh: () => fetchCatalog(
//         search: searchController.text,
//       ),
//       child: ListView.builder(
//         keyboardDismissBehavior:
//             ScrollViewKeyboardDismissBehavior.onDrag,
//         physics: const AlwaysScrollableScrollPhysics(),
//         padding: const EdgeInsets.fromLTRB(21, 18, 21, 25),
//         itemCount: catalogCourses.length,
//         itemBuilder: (context, index) {
//           return buildCatalogCard(catalogCourses[index]);
//         },
//       ),
//     );
//   }

//   // ============================================================
//   // MY COURSES BODY
//   // ============================================================

//   Widget buildMyCoursesBody() {
//     if (isMyCoursesLoading) {
//       return const Center(
//         child: CircularProgressIndicator(
//           color: primaryColor,
//         ),
//       );
//     }

//     if (myCoursesError.isNotEmpty && myCourses.isEmpty) {
//       return buildEmptyState(
//         icon: Icons.cloud_off_outlined,
//         title: 'Unable to load courses',
//         message: myCoursesError,
//         onRetry: () => fetchMyCourses(),
//       );
//     }

//     if (myCourses.isEmpty) {
//       return buildEmptyState(
//         icon: Icons.menu_book_outlined,
//         title: 'No enrolled courses',
//         message: 'Add a course from the Course Catalog to get started.',
//         onRetry: () {
//           setState(() {
//             isMyCoursesView = false;
//           });
//         },
//       );
//     }

//     return RefreshIndicator(
//       color: primaryColor,
//       onRefresh: fetchMyCourses,
//       child: ListView.builder(
//         physics: const AlwaysScrollableScrollPhysics(),
//         padding: const EdgeInsets.fromLTRB(21, 18, 21, 25),
//         itemCount: myCourses.length,
//         itemBuilder: (context, index) {
//           return buildMyCourseCard(myCourses[index]);
//         },
//       ),
//     );
//   }

//   // ============================================================
//   // MAIN BUILD
//   // ============================================================

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       key: scaffoldKey,
//       backgroundColor: pageColor,
//       drawer: const StudentDrawer(),
//       appBar: buildAppBar(),
//       body: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Container(
//             width: double.infinity,
//             color: Colors.white,
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 buildPageHeader(),
//                 if (!isMyCoursesView) ...[
//                   buildSearchBar(),
//                   const SizedBox(height: 18),
//                 ] else
//                   const SizedBox(height: 5),
//               ],
//             ),
//           ),

//           Padding(
//             padding: const EdgeInsets.fromLTRB(21, 17, 21, 0),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 Text(
//                   isMyCoursesView
//                       ? 'Your Enrollments'
//                       : 'Available Courses',
//                   style: const TextStyle(
//                     fontWeight: FontWeight.w800,
//                     color: darkColor,
//                     fontSize: 16,
//                   ),
//                 ),
//                 Text(
//                   isMyCoursesView
//                       ? '${myCourses.length} courses'
//                       : '${catalogCourses.length} found',
//                   style: const TextStyle(
//                     color: primaryColor,
//                     fontSize: 12,
//                     fontWeight: FontWeight.w700,
//                   ),
//                 ),
//               ],
//             ),
//           ),

//           Expanded(
//             child: isMyCoursesView
//                 ? buildMyCoursesBody()
//                 : buildCatalogBody(),
//           ),
//         ],
//       ),

//       bottomNavigationBar: BottomNavigationBar(
//         currentIndex: selectedIndex,
//         type: BottomNavigationBarType.fixed,
//         backgroundColor: Colors.white,
//         elevation: 10,
//         selectedItemColor: primaryColor,
//         unselectedItemColor: const Color(0xFF94A3B8),
//         selectedLabelStyle: const TextStyle(
//           fontSize: 11,
//           fontWeight: FontWeight.w700,
//         ),
//         unselectedLabelStyle: const TextStyle(
//           fontSize: 11,
//           fontWeight: FontWeight.w500,
//         ),
//         onTap: onTapBottom,
//         items: const [
//           BottomNavigationBarItem(
//             icon: Icon(Icons.calendar_month_outlined),
//             activeIcon: Icon(Icons.calendar_month),
//             label: 'Schedule',
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.add_box_outlined),
//             activeIcon: Icon(Icons.add_box),
//             label: 'Add Courses',
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.menu_book_outlined),
//             activeIcon: Icon(Icons.menu_book),
//             label: 'My Courses',
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.school_outlined),
//             activeIcon: Icon(Icons.school),
//             label: 'Classes',
//           ),
//         ],
//       ),
//     );
//   }
// }

// // ============================================================
// // STUDENT COURSE CONTENT SCREEN
// //
// // GET /api/Student/my-course-content/{courseId}
// // ============================================================

// class StudentCourseContentScreen extends StatefulWidget {
//   final int courseId;
//   final String courseName;

//   const StudentCourseContentScreen({
//     super.key,
//     required this.courseId,
//     required this.courseName,
//   });

//   @override
//   State<StudentCourseContentScreen> createState() =>
//       _StudentCourseContentScreenState();
// }

// class _StudentCourseContentScreenState
//     extends State<StudentCourseContentScreen> {
//   bool isLoading = true;
//   String errorMessage = '';

//   List<dynamic> courseContents = [];

//   @override
//   void initState() {
//     super.initState();
//     fetchCourseContent();
//   }

//   // ============================================================
//   // GET COURSE CONTENT API
//   // ============================================================

//   Future<void> fetchCourseContent() async {
//     if (!mounted) return;

//     setState(() {
//       isLoading = true;
//       errorMessage = '';
//     });

//     try {
//       final response = await ApiClient.get(
//         '/api/Student/my-course-content/${widget.courseId}',
//       );

//       final data = await ApiClient.decodeJson(response);

//       if (!mounted) return;

//       if (response.statusCode == 200) {
//         setState(() {
//           courseContents =
//               data is Map && data['data'] is List
//                   ? data['data']
//                   : [];
//           isLoading = false;
//         });
//       } else {
//         setState(() {
//           isLoading = false;
//           errorMessage = data is Map
//               ? (data['message']?.toString() ??
//                   'Unable to load course content.')
//               : 'Unable to load course content.';
//         });
//       }
//     } catch (e) {
//       if (!mounted) return;

//       setState(() {
//         isLoading = false;
//         errorMessage = 'Error loading content: $e';
//       });
//     }
//   }

//   // ============================================================
//   // FILE URL
//   // ============================================================

//   String getFileUrl(String path) {
//     String cleanPath = path.trim();

//     if (cleanPath.isEmpty) return '';

//     if (cleanPath.startsWith('http://') ||
//         cleanPath.startsWith('https://')) {
//       return cleanPath;
//     }

//     String base = apiBaseUrl.trim();

//     while (base.endsWith('/')) {
//       base = base.substring(0, base.length - 1);
//     }

//     if (base.toLowerCase().endsWith('/api')) {
//       base = base.substring(0, base.length - 4);
//     }

//     if (!cleanPath.startsWith('/')) {
//       cleanPath = '/$cleanPath';
//     }

//     return '$base$cleanPath';
//   }

//   // ============================================================
//   // FILE HELPERS
//   // ============================================================

//   bool isImageFile(String name) {
//     final lower = name.toLowerCase();

//     return lower.endsWith('.jpg') ||
//         lower.endsWith('.jpeg') ||
//         lower.endsWith('.png');
//   }

//   IconData fileIcon(String name) {
//     final lower = name.toLowerCase();

//     if (lower.endsWith('.pdf')) {
//       return Icons.picture_as_pdf_rounded;
//     }

//     if (lower.endsWith('.doc') || lower.endsWith('.docx')) {
//       return Icons.description_rounded;
//     }

//     if (isImageFile(lower)) {
//       return Icons.image_rounded;
//     }

//     return Icons.insert_drive_file_rounded;
//   }

//   String formatDate(dynamic value) {
//     if (value == null) return '';

//     try {
//       final date = DateTime.parse(value.toString()).toLocal();

//       return '${date.day.toString().padLeft(2, '0')}/'
//           '${date.month.toString().padLeft(2, '0')}/'
//           '${date.year}';
//     } catch (_) {
//       return value.toString();
//     }
//   }

//   void showMessage(String message, {bool error = false}) {
//     if (!mounted) return;

//     ScaffoldMessenger.of(context)
//       ..hideCurrentSnackBar()
//       ..showSnackBar(
//         SnackBar(
//           content: Text(message),
//           backgroundColor:
//               error ? Colors.red.shade700 : primaryColor,
//           behavior: SnackBarBehavior.floating,
//         ),
//       );
//   }

//   // ============================================================
//   // OPEN DOCUMENT
//   // ============================================================

//   Future<void> openFile(String url) async {
//     if (url.isEmpty) {
//       showMessage('File URL is not available.', error: true);
//       return;
//     }

//     try {
//       final uri = Uri.parse(url);

//       final success = await launchUrl(
//         uri,
//         mode: LaunchMode.externalApplication,
//       );

//       if (!success && mounted) {
//         showMessage('Unable to open file.', error: true);
//       }
//     } catch (e) {
//       if (mounted) {
//         showMessage('Unable to open file: $e', error: true);
//       }
//     }
//   }

//   // ============================================================
//   // IMAGE PREVIEW
//   // ============================================================

//   Widget buildImage(String url) {
//     return ClipRRect(
//       borderRadius: BorderRadius.circular(13),
//       child: Container(
//         constraints: const BoxConstraints(
//           maxHeight: 350,
//           minHeight: 150,
//         ),
//         width: double.infinity,
//         color: pageColor,
//         child: Image.network(
//           url,
//           fit: BoxFit.contain,
//           loadingBuilder: (context, child, progress) {
//             if (progress == null) return child;

//             return const SizedBox(
//               height: 200,
//               child: Center(
//                 child: CircularProgressIndicator(
//                   color: primaryColor,
//                 ),
//               ),
//             );
//           },
//           errorBuilder: (_, __, ___) {
//             return const SizedBox(
//               height: 180,
//               child: Center(
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Icon(
//                       Icons.broken_image_outlined,
//                       size: 45,
//                       color: Colors.grey,
//                     ),
//                     SizedBox(height: 8),
//                     Text('Unable to load image'),
//                   ],
//                 ),
//               ),
//             );
//           },
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // DOCUMENT CARD
//   // ============================================================

//   Widget buildDocument(String name, String url) {
//     return Container(
//       padding: const EdgeInsets.all(13),
//       decoration: BoxDecoration(
//         color: pageColor,
//         borderRadius: BorderRadius.circular(13),
//         border: Border.all(color: borderColor),
//       ),
//       child: Row(
//         children: [
//           Container(
//             height: 49,
//             width: 49,
//             decoration: BoxDecoration(
//               color: const Color(0xFFEAF5F3),
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: Icon(
//               fileIcon(name),
//               color: primaryColor,
//               size: 26,
//             ),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Text(
//               name,
//               maxLines: 2,
//               overflow: TextOverflow.ellipsis,
//               style: const TextStyle(
//                 fontWeight: FontWeight.w600,
//                 fontSize: 13,
//                 color: darkColor,
//               ),
//             ),
//           ),
//           const SizedBox(width: 8),
//           ElevatedButton(
//             onPressed: () => openFile(url),
//             style: ElevatedButton.styleFrom(
//               backgroundColor: primaryColor,
//               foregroundColor: Colors.white,
//               elevation: 0,
//               padding: const EdgeInsets.symmetric(
//                 horizontal: 12,
//                 vertical: 10,
//               ),
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(10),
//               ),
//             ),
//             child: const Text('Open'),
//           ),
//         ],
//       ),
//     );
//   }

//   // ============================================================
//   // CONTENT CARD
//   // ============================================================

//   Widget buildContentCard(Map<String, dynamic> content) {
//     final title =
//         (content['title'] ?? 'Course Content').toString();

//     final description =
//         (content['description'] ?? '').toString();

//     final fileName =
//         (content['file_name'] ?? '').toString();

//     final filePath =
//         (content['file_path'] ?? '').toString();

//     final uploadedDate = content['uploaded_date'];

//     final fileUrl = getFileUrl(filePath);

//     final displayName = fileName.trim().isNotEmpty
//         ? fileName
//         : (filePath.isNotEmpty
//             ? filePath.split('/').last
//             : 'Course Content');

//     return Container(
//       margin: const EdgeInsets.only(bottom: 16),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(18),
//         border: Border.all(color: borderColor),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.025),
//             blurRadius: 10,
//             offset: const Offset(0, 3),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Container(
//                 height: 46,
//                 width: 46,
//                 decoration: BoxDecoration(
//                   color: const Color(0xFFEAF5F3),
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 child: const Icon(
//                   Icons.menu_book_rounded,
//                   color: primaryColor,
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       title,
//                       style: const TextStyle(
//                         fontSize: 15,
//                         fontWeight: FontWeight.w800,
//                         color: darkColor,
//                       ),
//                     ),
//                     if (uploadedDate != null) ...[
//                       const SizedBox(height: 5),
//                       Text(
//                         'Uploaded: ${formatDate(uploadedDate)}',
//                         style: const TextStyle(
//                           fontSize: 11,
//                           color: secondaryTextColor,
//                         ),
//                       ),
//                     ],
//                   ],
//                 ),
//               ),
//             ],
//           ),

//           if (description.trim().isNotEmpty) ...[
//             const SizedBox(height: 16),
//             const Text(
//               'Description',
//               style: TextStyle(
//                 fontSize: 13,
//                 fontWeight: FontWeight.bold,
//                 color: darkColor,
//               ),
//             ),
//             const SizedBox(height: 6),
//             Text(
//               description,
//               style: const TextStyle(
//                 fontSize: 13,
//                 height: 1.5,
//                 color: secondaryTextColor,
//               ),
//             ),
//           ],

//           if (fileUrl.isNotEmpty) ...[
//             const SizedBox(height: 16),
//             if (isImageFile(displayName))
//               buildImage(fileUrl)
//             else
//               buildDocument(displayName, fileUrl),
//           ] else ...[
//             const SizedBox(height: 12),
//             const Text(
//               'No file available.',
//               style: TextStyle(
//                 color: secondaryTextColor,
//                 fontSize: 12,
//               ),
//             ),
//           ],
//         ],
//       ),
//     );
//   }

//   // ============================================================
//   // COURSE CONTENT SCREEN BUILD
//   // ============================================================

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: pageColor,
//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         scrolledUnderElevation: 0,
//         iconTheme: const IconThemeData(color: darkColor),
//         title: Text(
//           widget.courseName,
//           maxLines: 1,
//           overflow: TextOverflow.ellipsis,
//           style: const TextStyle(
//             color: darkColor,
//             fontSize: 17,
//             fontWeight: FontWeight.bold,
//           ),
//         ),
//         actions: [
//           IconButton(
//             onPressed: fetchCourseContent,
//             tooltip: 'Refresh',
//             icon: const Icon(
//               Icons.refresh,
//               color: primaryColor,
//             ),
//           ),
//         ],
//       ),
//       body: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Container(
//             width: double.infinity,
//             color: Colors.white,
//             padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 const Text(
//                   'Course Materials',
//                   style: TextStyle(
//                     color: darkColor,
//                     fontSize: 22,
//                     fontWeight: FontWeight.w800,
//                   ),
//                 ),
//                 const SizedBox(height: 5),
//                 const Text(
//                   'View your uploaded notes and learning materials.',
//                   style: TextStyle(
//                     color: secondaryTextColor,
//                     fontSize: 13,
//                   ),
//                 ),
//                 const SizedBox(height: 12),
//                 Text(
//                   '${courseContents.length} materials',
//                   style: const TextStyle(
//                     color: primaryColor,
//                     fontSize: 12,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           Expanded(
//             child: RefreshIndicator(
//               color: primaryColor,
//               onRefresh: fetchCourseContent,
//               child: isLoading
//                   ? ListView(
//                       physics:
//                           const AlwaysScrollableScrollPhysics(),
//                       children: const [
//                         SizedBox(
//                           height: 300,
//                           child: Center(
//                             child: CircularProgressIndicator(
//                               color: primaryColor,
//                             ),
//                           ),
//                         ),
//                       ],
//                     )
//                   : errorMessage.isNotEmpty
//                       ? ListView(
//                           physics:
//                               const AlwaysScrollableScrollPhysics(),
//                           children: [
//                             SizedBox(
//                               height: 350,
//                               child: Center(
//                                 child: Padding(
//                                   padding: const EdgeInsets.all(25),
//                                   child: Column(
//                                     mainAxisSize: MainAxisSize.min,
//                                     children: [
//                                       const Icon(
//                                         Icons.cloud_off_outlined,
//                                         size: 48,
//                                         color: Colors.grey,
//                                       ),
//                                       const SizedBox(height: 15),
//                                       Text(
//                                         errorMessage,
//                                         textAlign: TextAlign.center,
//                                         style: const TextStyle(
//                                           color: secondaryTextColor,
//                                         ),
//                                       ),
//                                       const SizedBox(height: 15),
//                                       ElevatedButton(
//                                         onPressed: fetchCourseContent,
//                                         style: ElevatedButton.styleFrom(
//                                           backgroundColor: primaryColor,
//                                           foregroundColor: Colors.white,
//                                         ),
//                                         child: const Text('Try Again'),
//                                       ),
//                                     ],
//                                   ),
//                                 ),
//                               ),
//                             ),
//                           ],
//                         )
//                       : courseContents.isEmpty
//                           ? ListView(
//                               physics:
//                                   const AlwaysScrollableScrollPhysics(),
//                               children: [
//                                 SizedBox(
//                                   height: 350,
//                                   child: Center(
//                                     child: Column(
//                                       mainAxisSize: MainAxisSize.min,
//                                       children: [
//                                         Container(
//                                           height: 85,
//                                           width: 85,
//                                           decoration: const BoxDecoration(
//                                             color: Color(0xFFEAF5F3),
//                                             shape: BoxShape.circle,
//                                           ),
//                                           child: const Icon(
//                                             Icons.folder_open_outlined,
//                                             color: primaryColor,
//                                             size: 42,
//                                           ),
//                                         ),
//                                         const SizedBox(height: 17),
//                                         const Text(
//                                           'No Course Content',
//                                           style: TextStyle(
//                                             color: darkColor,
//                                             fontSize: 18,
//                                             fontWeight: FontWeight.bold,
//                                           ),
//                                         ),
//                                         const SizedBox(height: 7),
//                                         const Text(
//                                           'No content has been uploaded\nfor this course yet.',
//                                           textAlign: TextAlign.center,
//                                           style: TextStyle(
//                                             color: secondaryTextColor,
//                                             height: 1.5,
//                                           ),
//                                         ),
//                                       ],
//                                     ),
//                                   ),
//                                 ),
//                               ],
//                             )
//                           : ListView.builder(
//                               physics:
//                                   const AlwaysScrollableScrollPhysics(),
//                               padding: const EdgeInsets.all(20),
//                               itemCount: courseContents.length,
//                               itemBuilder: (context, index) {
//                                 final item = courseContents[index];

//                                 if (item is! Map) {
//                                   return const SizedBox.shrink();
//                                 }

//                                 return buildContentCard(
//                                   Map<String, dynamic>.from(item),
//                                 );
//                               },
//                             ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }









































































// import 'dart:async';
// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:file_picker/file_picker.dart';
// import 'package:house_of_tutor/StudentHome.dart';
// import 'package:house_of_tutor/StudentAllClasses.dart';
// import 'package:house_of_tutor/StudentCourses.dart';
// import 'package:house_of_tutor/StudentDrawer.dart';
// import 'package:house_of_tutor/services/api_client.dart';
// import 'package:house_of_tutor/services/api_config.dart';
// import 'package:url_launcher/url_launcher.dart';

// // ============================================================
// // COLORS
// // ============================================================

// const Color primaryColor = Color(0xFF1E8E7E);
// const Color pageColor = Color(0xFFF6F8FA);
// const Color darkColor = Color(0xFF202C3B);
// const Color secondaryTextColor = Color(0xFF718096);
// const Color borderColor = Color(0xFFE3E9EE);

// // ============================================================
// // STUDENT ADD COURSES
// // ============================================================

// class StudentAddCourses extends StatefulWidget {
//   const StudentAddCourses({super.key});

//   @override
//   State<StudentAddCourses> createState() => _StudentAddCoursesState();
// }

// class _StudentAddCoursesState extends State<StudentAddCourses> {
//   final GlobalKey<ScaffoldState> scaffoldKey =
//       GlobalKey<ScaffoldState>();

//   final TextEditingController searchController =
//       TextEditingController();

//   Timer? searchTimer;

//   bool isLoading = true;
//   bool isMyCoursesLoading = false;
//   bool isMyCoursesView = false;

//   String searchError = '';
//   String myCoursesError = '';

//   List<dynamic> catalogCourses = [];
//   List<dynamic> myCourses = [];

//   final Set<int> addingCourseIds = {};

//   // Tracks courses currently being withdrawn.
//   final Set<int> leavingCourseGroupIds = {};

//   int selectedIndex = 1;

//   @override
//   void initState() {
//     super.initState();
//     loadInitialData();
//   }

//   @override
//   void dispose() {
//     searchTimer?.cancel();
//     searchController.dispose();
//     super.dispose();
//   }

//   // ============================================================
//   // COMMON HELPERS
//   // ============================================================

//   int courseIdOf(dynamic course) {
//     if (course is! Map) return 0;

//     return int.tryParse(
//           (course['course_id'] ??
//                   course['courseId'] ??
//                   course['CourseId'] ??
//                   0)
//               .toString(),
//         ) ??
//         0;
//   }

//   String courseNameOf(dynamic course) {
//     if (course is! Map) return 'Unknown Course';

//     return (course['course_name'] ??
//             course['course_title'] ??
//             course['CourseTitle'] ??
//             'Unknown Course')
//         .toString();
//   }

//   // IMPORTANT:
//   // Leave Course API requires RequestGroupId, NOT CourseId.
//   int requestGroupIdOf(dynamic course) {
//     if (course is! Map) return 0;

//     final value = course['request_group_id'] ??
//         course['requestGroupId'] ??
//         course['RequestGroupId'];

//     return int.tryParse(value?.toString() ?? '') ?? 0;
//   }

//   List<dynamic> extractList(dynamic data) {
//     if (data is List) return data;

//     if (data is Map) {
//       if (data['data'] is List) {
//         return data['data'];
//       }

//       if (data['courses'] is List) {
//         return data['courses'];
//       }
//     }

//     return [];
//   }

//   String responseMessage(dynamic data, String fallback) {
//     if (data is Map && data['message'] != null) {
//       return data['message'].toString();
//     }

//     return fallback;
//   }

//   void showMessage(String message, {bool error = false}) {
//     if (!mounted) return;

//     ScaffoldMessenger.of(context)
//       ..hideCurrentSnackBar()
//       ..showSnackBar(
//         SnackBar(
//           content: Text(message),
//           backgroundColor:
//               error ? Colors.red.shade700 : primaryColor,
//           behavior: SnackBarBehavior.floating,
//           margin: const EdgeInsets.all(12),
//           duration: const Duration(seconds: 3),
//         ),
//       );
//   }

//   // ============================================================
//   // INITIAL DATA
//   // ============================================================

//   Future<void> loadInitialData() async {
//     await Future.wait([
//       fetchCatalog(),
//       fetchMyCourses(silent: true),
//     ]);
//   }

//   // ============================================================
//   // API 1: GET AVAILABLE COURSES
//   //
//   // GET /api/Student/all-courses?search=
//   // ============================================================

//   Future<void> fetchCatalog({String search = ''}) async {
//     if (!mounted) return;

//     setState(() {
//       isLoading = true;
//       searchError = '';
//     });

//     try {
//       String url = '/api/Student/all-courses';

//       if (search.trim().isNotEmpty) {
//         url += '?search=${Uri.encodeQueryComponent(search.trim())}';
//       }

//       final response = await ApiClient.get(url);
//       final data = await ApiClient.decodeJson(response);

//       if (!mounted) return;

//       if (response.statusCode == 200) {
//         setState(() {
//           catalogCourses = extractList(data);
//           isLoading = false;
//           searchError = '';
//         });
//       } else {
//         setState(() {
//           isLoading = false;
//           searchError = responseMessage(
//             data,
//             'Unable to load course catalog.',
//           );
//         });
//       }
//     } catch (e) {
//       if (!mounted) return;

//       setState(() {
//         isLoading = false;
//         searchError = 'Error loading courses: $e';
//       });
//     }
//   }

//   // ============================================================
//   // SEARCH WITH DEBOUNCE
//   // ============================================================

//   void onSearchChanged(String value) {
//     searchTimer?.cancel();

//     searchTimer = Timer(
//       const Duration(milliseconds: 450),
//       () {
//         if (!mounted) return;
//         fetchCatalog(search: value);
//       },
//     );
//   }

//   void clearSearch() {
//     searchTimer?.cancel();
//     searchController.clear();
//     fetchCatalog();
//   }

//   // ============================================================
//   // API 2: GET MY ENROLLED COURSES
//   //
//   // GET /api/Student/my-courses-for-student-add-courses
//   //
//   // Backend must return:
//   // course_id
//   // course_name
//   // request_group_id
//   // ============================================================

//   Future<void> fetchMyCourses({bool silent = false}) async {
//     if (!mounted) return;

//     if (!silent) {
//       setState(() {
//         isMyCoursesLoading = true;
//         myCoursesError = '';
//       });
//     }

//     try {
//       final response = await ApiClient.get(
//         '/api/Student/my-courses-for-student-add-courses',
//       );

//       final data = await ApiClient.decodeJson(response);

//       if (!mounted) return;

//       if (response.statusCode == 200) {
//         setState(() {
//           myCourses = extractList(data);
//           isMyCoursesLoading = false;
//           myCoursesError = '';
//         });
//       } else {
//         setState(() {
//           isMyCoursesLoading = false;
//           myCoursesError = responseMessage(
//             data,
//             'Unable to load your courses.',
//           );
//         });
//       }
//     } catch (e) {
//       if (!mounted) return;

//       setState(() {
//         isMyCoursesLoading = false;
//         myCoursesError = 'Error loading your courses: $e';
//       });
//     }
//   }

//   // ============================================================
//   // API 3: ADD COURSE
//   //
//   // POST /api/Student/add-courses
//   // BODY: { "courseIds": [1] }
//   // ============================================================

//   Future<String?> addStudentCourse(int courseId) async {
//     if (courseId <= 0) {
//       return 'Invalid course ID.';
//     }

//     if (addingCourseIds.contains(courseId)) {
//       return 'Please wait.';
//     }

//     setState(() {
//       addingCourseIds.add(courseId);
//     });

//     try {
//       final response = await ApiClient.post(
//         '/api/Student/add-courses',
//         {
//           'courseIds': [courseId],
//         },
//       );

//       final data = await ApiClient.decodeJson(response);

//       if (!mounted) return 'Screen is no longer available.';

//       if (response.statusCode == 200) {
//         setState(() {
//           catalogCourses.removeWhere(
//             (course) => courseIdOf(course) == courseId,
//           );
//         });

//         await fetchMyCourses(silent: true);

//         if (mounted) {
//           showMessage(
//             responseMessage(data, 'Course added successfully.'),
//           );
//         }

//         return null;
//       }

//       return responseMessage(data, 'Unable to add course.');
//     } catch (e) {
//       return 'Error adding course: $e';
//     } finally {
//       if (mounted) {
//         setState(() {
//           addingCourseIds.remove(courseId);
//         });
//       }
//     }
//   }

//   Future<void> handleAddCourse(int id) async {
//     final error = await addStudentCourse(id);

//     if (!mounted) return;

//     if (error != null) {
//       showMessage(error, error: true);
//     }
//   }

//   // ============================================================
//   // API 4: LEAVE COURSE
//   //
//   // POST /api/Student/leave-course/{requestGroupId}
//   //
//   // IMPORTANT:
//   // This API receives RequestGroupId, NOT CourseId.
//   // ============================================================

//   Future<void> leaveCourse(int requestGroupId) async {
//     if (requestGroupId <= 0) {
//       showMessage(
//         'Request Group ID is missing. Please check your backend response.',
//         error: true,
//       );
//       return;
//     }

//     if (leavingCourseGroupIds.contains(requestGroupId)) {
//       return;
//     }

//     // Confirmation popup.
//     final bool? confirmed = await showDialog<bool>(
//       context: context,
//       builder: (dialogContext) {
//         return AlertDialog(
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(20),
//           ),
//           title: Row(
//             children: [
//               Icon(
//                 Icons.warning_amber_rounded,
//                 color: Colors.red.shade600,
//                 size: 28,
//               ),
//               const SizedBox(width: 10),
//               const Expanded(
//                 child: Text(
//                   'Leave Course?',
//                   style: TextStyle(
//                     fontWeight: FontWeight.bold,
//                     color: darkColor,
//                     fontSize: 19,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           content: const Text(
//             'Are you sure you want to leave this course?\n\n'
//             'Your future classes will be cancelled. '
//             'Your completed classes and payment records will be preserved.\n\n'
//             'You cannot undo this action.',
//             style: TextStyle(
//               fontSize: 14,
//               height: 1.5,
//               color: secondaryTextColor,
//             ),
//           ),
//           actions: [
//             TextButton(
//               onPressed: () {
//                 Navigator.pop(dialogContext, false);
//               },
//               child: const Text(
//                 'Keep Course',
//                 style: TextStyle(
//                   color: secondaryTextColor,
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//             ),
//             ElevatedButton(
//               onPressed: () {
//                 Navigator.pop(dialogContext, true);
//               },
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: Colors.red.shade600,
//                 foregroundColor: Colors.white,
//                 elevation: 0,
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//               ),
//               child: const Text(
//                 'Yes, Leave',
//                 style: TextStyle(fontWeight: FontWeight.bold),
//               ),
//             ),
//           ],
//         );
//       },
//     );

//     if (confirmed != true || !mounted) return;

//     setState(() {
//       leavingCourseGroupIds.add(requestGroupId);
//     });

//     try {
//       final response = await ApiClient.post(
//         '/api/Student/leave-course/$requestGroupId',
//         {},
//       );

//       final data = await ApiClient.decodeJson(response);

//       if (!mounted) return;

//       if (response.statusCode == 200) {
//         showMessage(
//           responseMessage(
//             data,
//             'You have successfully left the course.',
//           ),
//         );

//         // Refresh the course list.
//         await fetchMyCourses(silent: true);
//       } else {
//         showMessage(
//           responseMessage(
//             data,
//             'Unable to leave this course.',
//           ),
//           error: true,
//         );
//       }
//     } catch (e) {
//       if (mounted) {
//         showMessage(
//           'Error leaving course: $e',
//           error: true,
//         );
//       }
//     } finally {
//       if (mounted) {
//         setState(() {
//           leavingCourseGroupIds.remove(requestGroupId);
//         });
//       }
//     }
//   }

//   // ============================================================
//   // COURSE CODE HELPERS
//   // ============================================================

//   List<dynamic> courseCodesOf(dynamic course) {
//     if (course is! Map) return [];

//     final codes = course['course_codes'] ??
//         course['courseCodes'] ??
//         course['CourseCodes'];

//     return codes is List ? codes : [];
//   }

//   String codeOf(dynamic code) {
//     if (code is! Map) return '';

//     return (code['course_code'] ??
//             code['courseCode'] ??
//             code['CourseCode1'] ??
//             '')
//         .toString();
//   }

//   String instituteOf(dynamic code) {
//     if (code is! Map) return '';
//     return (code['institute'] ?? '').toString();
//   }

//   String programOf(dynamic code) {
//     if (code is! Map) return '';
//     return (code['program'] ?? '').toString();
//   }

//   // ============================================================
//   // BOTTOM NAVIGATION
//   // ============================================================

//   void onTapBottom(int index) {
//     if (index == selectedIndex) return;

//     Widget? screen;

//     switch (index) {
//       case 0:
//         screen = const StudentHome();
//         break;
//       case 2:
//         screen = const StudentCourses();
//         break;
//       case 3:
//         screen = const StudentAllClasses();
//         break;
//     }

//     if (screen == null) return;

//     Navigator.pushReplacement(
//       context,
//       MaterialPageRoute(
//         builder: (_) => screen!,
//       ),
//     );
//   }

//   // ============================================================
//   // UPLOAD COURSE CONTENT
//   //
//   // POST /api/Student/upload-course-content
//   // ============================================================

//   Future<void> uploadCourseContent(int courseId) async {
//     final result = await FilePicker.platform.pickFiles(
//       type: FileType.custom,
//       allowedExtensions: [
//         'pdf',
//         'doc',
//         'docx',
//         'jpg',
//         'jpeg',
//         'png',
//       ],
//     );

//     if (result == null) return;

//     final selectedFile = result.files.single;

//     if (selectedFile.path == null) {
//       showMessage(
//         'Unable to access selected file.',
//         error: true,
//       );
//       return;
//     }

//     final file = File(selectedFile.path!);

//     if (!await file.exists()) {
//       showMessage('Selected file does not exist.', error: true);
//       return;
//     }

//     final fileSize = await file.length();

//     if (fileSize <= 0) {
//       showMessage('Selected file is empty.', error: true);
//       return;
//     }

//     if (fileSize > 100 * 1024 * 1024) {
//       showMessage('Maximum file size is 100 MB.', error: true);
//       return;
//     }

//     final titleController = TextEditingController();
//     final descriptionController = TextEditingController();

//     final shouldUpload = await showDialog<bool>(
//       context: context,
//       builder: (dialogContext) {
//         return AlertDialog(
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(20),
//           ),
//           title: const Text(
//             'Upload Course Content',
//             style: TextStyle(
//               fontWeight: FontWeight.bold,
//               color: darkColor,
//             ),
//           ),
//           content: SingleChildScrollView(
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: const Color(0xFFEAF5F3),
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                   child: Row(
//                     children: [
//                       const Icon(
//                         Icons.insert_drive_file_outlined,
//                         color: primaryColor,
//                         size: 28,
//                       ),
//                       const SizedBox(width: 10),
//                       Expanded(
//                         child: Text(
//                           selectedFile.name,
//                           maxLines: 2,
//                           overflow: TextOverflow.ellipsis,
//                           style: const TextStyle(fontSize: 12),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(height: 17),
//                 TextField(
//                   controller: titleController,
//                   decoration: const InputDecoration(
//                     labelText: 'Content Title *',
//                     hintText: 'Example: Week 1 Notes',
//                     prefixIcon: Icon(Icons.title),
//                     border: OutlineInputBorder(),
//                   ),
//                 ),
//                 const SizedBox(height: 13),
//                 TextField(
//                   controller: descriptionController,
//                   maxLines: 3,
//                   decoration: const InputDecoration(
//                     labelText: 'Description',
//                     hintText: 'Enter content description',
//                     prefixIcon: Icon(Icons.description_outlined),
//                     border: OutlineInputBorder(),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           actions: [
//             TextButton(
//               onPressed: () {
//                 Navigator.pop(dialogContext, false);
//               },
//               child: const Text('Cancel'),
//             ),
//             ElevatedButton(
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: primaryColor,
//                 foregroundColor: Colors.white,
//               ),
//               onPressed: () {
//                 if (titleController.text.trim().isEmpty) {
//                   showMessage(
//                     'Please enter content title.',
//                     error: true,
//                   );
//                   return;
//                 }

//                 Navigator.pop(dialogContext, true);
//               },
//               child: const Text('Continue'),
//             ),
//           ],
//         );
//       },
//     );

//     if (shouldUpload != true || !mounted) {
//       titleController.dispose();
//       descriptionController.dispose();
//       return;
//     }

//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (_) => const Center(
//         child: Card(
//           child: Padding(
//             padding: EdgeInsets.all(25),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 CircularProgressIndicator(color: primaryColor),
//                 SizedBox(height: 15),
//                 Text('Uploading course content...'),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );

//     try {
//       final response = await ApiClient.uploadFile(
//         '/api/Student/upload-course-content',
//         fields: {
//           'course_id': courseId.toString(),
//           'title': titleController.text.trim(),
//           'description': descriptionController.text.trim(),
//         },
//         fileFieldName: 'file',
//         file: file,
//       );

//       final data = await ApiClient.decodeJson(response);

//       if (!mounted) return;

//       Navigator.of(context, rootNavigator: true).pop();

//       if (response.statusCode == 200) {
//         showMessage(
//           responseMessage(
//             data,
//             'Course content uploaded successfully.',
//           ),
//         );
//       } else {
//         showMessage(
//           responseMessage(
//             data,
//             'Course content upload failed.',
//           ),
//           error: true,
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;

//       Navigator.of(context, rootNavigator: true).pop();

//       showMessage(
//         'Upload failed: $e',
//         error: true,
//       );
//     } finally {
//       titleController.dispose();
//       descriptionController.dispose();
//     }
//   }

//   // ============================================================
//   // OPEN COURSE CONTENT
//   // ============================================================

//   void openCourseDetails(Map<String, dynamic> course) {
//     final id = courseIdOf(course);

//     if (id <= 0) {
//       showMessage('Invalid course ID.', error: true);
//       return;
//     }

//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (_) => StudentCourseContentScreen(
//           courseId: id,
//           courseName: courseNameOf(course),
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // HEADER LOGO
//   // ============================================================

//   Widget buildLogo() {
//     return Image.asset(
//       'assets/images/logo.png',
//       width: 37,
//       height: 37,
//       errorBuilder: (_, __, ___) {
//         return const Icon(
//           Icons.school,
//           color: primaryColor,
//           size: 32,
//         );
//       },
//     );
//   }

//   // ============================================================
//   // APP BAR
//   // ============================================================

//   PreferredSizeWidget buildAppBar() {
//     return AppBar(
//       backgroundColor: Colors.white,
//       elevation: 0,
//       scrolledUnderElevation: 0,
//       toolbarHeight: 75,
//       leading: IconButton(
//         onPressed: () {
//           scaffoldKey.currentState?.openDrawer();
//         },
//         icon: Container(
//           height: 43,
//           width: 43,
//           decoration: BoxDecoration(
//             color: const Color(0xFFF5F7F8),
//             borderRadius: BorderRadius.circular(13),
//           ),
//           child: const Icon(
//             Icons.menu,
//             color: darkColor,
//             size: 25,
//           ),
//         ),
//       ),
//       title: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           buildLogo(),
//           const SizedBox(width: 9),
//           const Text(
//             'House of Tutor',
//             style: TextStyle(
//               color: primaryColor,
//               fontWeight: FontWeight.w800,
//               fontSize: 19,
//             ),
//           ),
//         ],
//       ),
//       centerTitle: true,
//     );
//   }

//   // ============================================================
//   // PAGE HEADER
//   // ============================================================

//   Widget buildPageHeader() {
//     return Padding(
//       padding: const EdgeInsets.fromLTRB(21, 23, 21, 18),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Expanded(
//                 child: Text(
//                   isMyCoursesView ? 'My Courses' : 'Course Catalog',
//                   style: const TextStyle(
//                     fontSize: 26,
//                     fontWeight: FontWeight.w800,
//                     color: darkColor,
//                     letterSpacing: -0.5,
//                   ),
//                 ),
//               ),
//               _roundAction(
//                 icon: Icons.refresh,
//                 onTap: () {
//                   if (isMyCoursesView) {
//                     fetchMyCourses();
//                   } else {
//                     fetchCatalog(
//                       search: searchController.text,
//                     );
//                   }
//                 },
//               ),
//             ],
//           ),
//           const SizedBox(height: 7),
//           Text(
//             isMyCoursesView
//                 ? 'Manage your enrolled courses and learning materials.'
//                 : 'Search by course name or course code',
//             style: const TextStyle(
//               fontSize: 15,
//               color: secondaryTextColor,
//               height: 1.4,
//             ),
//           ),
//           const SizedBox(height: 19),

//           Container(
//             padding: const EdgeInsets.all(4),
//             decoration: BoxDecoration(
//               color: const Color(0xFFECEFF1),
//               borderRadius: BorderRadius.circular(13),
//             ),
//             child: Row(
//               children: [
//                 Expanded(
//                   child: _viewTab(
//                     title: 'Course Catalog',
//                     selected: !isMyCoursesView,
//                     onTap: () {
//                       setState(() {
//                         isMyCoursesView = false;
//                       });
//                     },
//                   ),
//                 ),
//                 Expanded(
//                   child: _viewTab(
//                     title: 'My Courses (${myCourses.length})',
//                     selected: isMyCoursesView,
//                     onTap: () {
//                       setState(() {
//                         isMyCoursesView = true;
//                       });
//                       fetchMyCourses(silent: true);
//                     },
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _viewTab({
//     required String title,
//     required bool selected,
//     required VoidCallback onTap,
//   }) {
//     return GestureDetector(
//       onTap: onTap,
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 180),
//         padding: const EdgeInsets.symmetric(vertical: 12),
//         decoration: BoxDecoration(
//           color: selected ? Colors.white : Colors.transparent,
//           borderRadius: BorderRadius.circular(10),
//           boxShadow: selected
//               ? [
//                   BoxShadow(
//                     color: Colors.black.withOpacity(0.05),
//                     blurRadius: 5,
//                   ),
//                 ]
//               : [],
//         ),
//         child: Center(
//           child: Text(
//             title,
//             style: TextStyle(
//               fontSize: 12,
//               fontWeight:
//                   selected ? FontWeight.bold : FontWeight.w500,
//               color: selected ? primaryColor : secondaryTextColor,
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _roundAction({
//     required IconData icon,
//     required VoidCallback onTap,
//   }) {
//     return Material(
//       color: const Color(0xFFEAF5F3),
//       borderRadius: BorderRadius.circular(30),
//       child: InkWell(
//         borderRadius: BorderRadius.circular(30),
//         onTap: onTap,
//         child: SizedBox(
//           height: 43,
//           width: 43,
//           child: Icon(
//             icon,
//             color: primaryColor,
//           ),
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // SEARCH BAR
//   // ============================================================

//   Widget buildSearchBar() {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 21),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Container(
//             height: 58,
//             decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.circular(15),
//               border: Border.all(color: borderColor),
//               boxShadow: [
//                 BoxShadow(
//                   color: Colors.black.withOpacity(0.025),
//                   blurRadius: 8,
//                   offset: const Offset(0, 2),
//                 ),
//               ],
//             ),
//             child: TextField(
//               controller: searchController,
//               onChanged: onSearchChanged,
//               textInputAction: TextInputAction.search,
//               onSubmitted: (value) {
//                 searchTimer?.cancel();
//                 fetchCatalog(search: value);
//               },
//               decoration: InputDecoration(
//                 hintText: 'Search course name or code (e.g. OOP, CS)',
//                 hintStyle: TextStyle(
//                   color: Colors.blueGrey.shade300,
//                   fontSize: 13,
//                 ),
//                 prefixIcon: const Icon(
//                   Icons.search,
//                   color: secondaryTextColor,
//                   size: 25,
//                 ),
//                 suffixIcon: searchController.text.isNotEmpty
//                     ? IconButton(
//                         onPressed: clearSearch,
//                         icon: const Icon(
//                           Icons.close,
//                           color: secondaryTextColor,
//                         ),
//                       )
//                     : null,
//                 border: InputBorder.none,
//                 contentPadding: const EdgeInsets.symmetric(
//                   vertical: 18,
//                   horizontal: 10,
//                 ),
//               ),
//             ),
//           ),
//           const SizedBox(height: 9),
//           const Text(
//             'Search supports partial course names and course codes.',
//             style: TextStyle(
//               fontSize: 12,
//               color: secondaryTextColor,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ============================================================
//   // COURSE CATALOG CARD
//   // ============================================================

//   Widget buildCatalogCard(dynamic course) {
//     final id = courseIdOf(course);
//     final name = courseNameOf(course);
//     final codes = courseCodesOf(course);
//     final isAdding = addingCourseIds.contains(id);

//     return Container(
//       margin: const EdgeInsets.only(bottom: 14),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(19),
//         border: Border.all(color: borderColor),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.025),
//             blurRadius: 10,
//             offset: const Offset(0, 3),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             crossAxisAlignment: CrossAxisAlignment.center,
//             children: [
//               Container(
//                 width: 58,
//                 height: 58,
//                 decoration: BoxDecoration(
//                   color: const Color(0xFFEAF5FC),
//                   borderRadius: BorderRadius.circular(15),
//                 ),
//                 child: const Icon(
//                   Icons.school_rounded,
//                   color: Color(0xFF159AC8),
//                   size: 32,
//                 ),
//               ),
//               const SizedBox(width: 13),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       name,
//                       maxLines: 2,
//                       overflow: TextOverflow.ellipsis,
//                       style: const TextStyle(
//                         fontSize: 16,
//                         fontWeight: FontWeight.w800,
//                         color: darkColor,
//                       ),
//                     ),
//                     const SizedBox(height: 6),
//                     const Text(
//                       'Course Content required after adding',
//                       style: TextStyle(
//                         fontSize: 12,
//                         color: secondaryTextColor,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               const SizedBox(width: 8),
//               SizedBox(
//                 height: 43,
//                 child: ElevatedButton(
//                   onPressed: id <= 0 || isAdding
//                       ? null
//                       : () => handleAddCourse(id),
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: primaryColor,
//                     disabledBackgroundColor:
//                         primaryColor.withOpacity(0.5),
//                     foregroundColor: Colors.white,
//                     elevation: 0,
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 14,
//                     ),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                   ),
//                   child: isAdding
//                       ? const SizedBox(
//                           height: 19,
//                           width: 19,
//                           child: CircularProgressIndicator(
//                             color: Colors.white,
//                             strokeWidth: 2,
//                           ),
//                         )
//                       : const Row(
//                           mainAxisSize: MainAxisSize.min,
//                           children: [
//                             Icon(Icons.add, size: 20),
//                             SizedBox(width: 3),
//                             Text(
//                               'Add',
//                               style: TextStyle(
//                                 fontWeight: FontWeight.bold,
//                                 fontSize: 13,
//                               ),
//                             ),
//                           ],
//                         ),
//                 ),
//               ),
//             ],
//           ),

//           const SizedBox(height: 15),
//           const Divider(height: 1, color: Color(0xFFEDF0F2)),
//           const SizedBox(height: 13),

//           if (codes.isEmpty)
//             const Padding(
//               padding: EdgeInsets.symmetric(vertical: 8),
//               child: Text(
//                 'No course code available',
//                 style: TextStyle(
//                   color: secondaryTextColor,
//                   fontSize: 13,
//                 ),
//               ),
//             )
//           else
//             ...List.generate(codes.length, (index) {
//               final code = codes[index];

//               final courseCode = codeOf(code);
//               final institute = instituteOf(code);
//               final program = programOf(code);

//               return Container(
//                 width: double.infinity,
//                 margin: EdgeInsets.only(
//                   bottom: index == codes.length - 1 ? 0 : 9,
//                 ),
//                 padding: const EdgeInsets.all(12),
//                 decoration: BoxDecoration(
//                   color: const Color(0xFFF7F9FB),
//                   borderRadius: BorderRadius.circular(13),
//                   border: Border.all(
//                     color: const Color(0xFFE5EAEE),
//                   ),
//                 ),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Row(
//                       children: [
//                         const Icon(
//                           Icons.confirmation_number,
//                           size: 17,
//                           color: primaryColor,
//                         ),
//                         const SizedBox(width: 7),
//                         Expanded(
//                           child: Text(
//                             courseCode.isEmpty
//                                 ? 'Course code not available'
//                                 : courseCode,
//                             style: const TextStyle(
//                               color: primaryColor,
//                               fontWeight: FontWeight.w800,
//                               fontSize: 14,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                     if (institute.isNotEmpty) ...[
//                       const SizedBox(height: 8),
//                       _metadataRow('Institute', institute),
//                     ],
//                     if (program.isNotEmpty) ...[
//                       const SizedBox(height: 6),
//                       _metadataRow('Program', program),
//                     ],
//                   ],
//                 ),
//               );
//             }),
//         ],
//       ),
//     );
//   }

//   Widget _metadataRow(String label, String value) {
//     return RichText(
//       text: TextSpan(
//         style: const TextStyle(
//           fontSize: 12,
//           color: secondaryTextColor,
//         ),
//         children: [
//           TextSpan(
//             text: '$label: ',
//             style: const TextStyle(
//               fontWeight: FontWeight.w600,
//               color: darkColor,
//             ),
//           ),
//           TextSpan(text: value),
//         ],
//       ),
//     );
//   }

//   // ============================================================
//   // MY COURSE CARD
//   // WITH UPLOAD CONTENT AND LEAVE COURSE BUTTONS
//   // ============================================================

//   Widget buildMyCourseCard(dynamic course) {
//     final id = courseIdOf(course);
//     final name = courseNameOf(course);
//     final groupId = requestGroupIdOf(course);

//     final isLeaving =
//         leavingCourseGroupIds.contains(groupId);

//     return Container(
//       margin: const EdgeInsets.only(bottom: 16),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(19),
//         border: Border.all(color: borderColor),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.035),
//             blurRadius: 12,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // COURSE INFORMATION
//             InkWell(
//               borderRadius: BorderRadius.circular(12),
//               onTap: () {
//                 if (course is Map) {
//                   openCourseDetails(
//                     Map<String, dynamic>.from(course),
//                   );
//                 }
//               },
//               child: Row(
//                 children: [
//                   Container(
//                     height: 55,
//                     width: 55,
//                     decoration: BoxDecoration(
//                       color: const Color(0xFFEAF5F3),
//                       borderRadius: BorderRadius.circular(15),
//                     ),
//                     child: const Icon(
//                       Icons.menu_book_rounded,
//                       color: primaryColor,
//                       size: 29,
//                     ),
//                   ),
//                   const SizedBox(width: 13),
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(
//                           name,
//                           maxLines: 2,
//                           overflow: TextOverflow.ellipsis,
//                           style: const TextStyle(
//                             color: darkColor,
//                             fontWeight: FontWeight.w800,
//                             fontSize: 16,
//                           ),
//                         ),
//                         const SizedBox(height: 7),
//                         const Row(
//                           children: [
//                             Icon(
//                               Icons.folder_open_outlined,
//                               color: secondaryTextColor,
//                               size: 15,
//                             ),
//                             SizedBox(width: 5),
//                             Text(
//                               'View course materials',
//                               style: TextStyle(
//                                 fontSize: 12,
//                                 color: secondaryTextColor,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),
//                   ),
//                   const Icon(
//                     Icons.chevron_right_rounded,
//                     color: secondaryTextColor,
//                     size: 25,
//                   ),
//                 ],
//               ),
//             ),

//             const SizedBox(height: 16),
//             const Divider(height: 1, color: borderColor),
//             const SizedBox(height: 14),

//             // COURSE ACTION BUTTONS
//             Row(
//               children: [
//                 // UPLOAD CONTENT
//                 Expanded(
//                   child: OutlinedButton.icon(
//                     onPressed: id > 0
//                         ? () => uploadCourseContent(id)
//                         : null,
//                     icon: const Icon(
//                       Icons.cloud_upload_outlined,
//                       size: 18,
//                     ),
//                     label: const Text(
//                       'Upload Content',
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                     style: OutlinedButton.styleFrom(
//                       foregroundColor: primaryColor,
//                       side: const BorderSide(
//                         color: primaryColor,
//                       ),
//                       padding: const EdgeInsets.symmetric(
//                         vertical: 12,
//                         horizontal: 8,
//                       ),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(11),
//                       ),
//                       textStyle: const TextStyle(
//                         fontSize: 12,
//                         fontWeight: FontWeight.w700,
//                       ),
//                     ),
//                   ),
//                 ),

//                 const SizedBox(width: 10),

//                 // LEAVE COURSE
//                 Expanded(
//                   child: ElevatedButton.icon(
//                     onPressed: groupId <= 0 || isLeaving
//                         ? null
//                         : () => leaveCourse(groupId),
//                     icon: isLeaving
//                         ? const SizedBox(
//                             height: 16,
//                             width: 16,
//                             child: CircularProgressIndicator(
//                               color: Colors.white,
//                               strokeWidth: 2,
//                             ),
//                           )
//                         : const Icon(
//                             Icons.logout_rounded,
//                             size: 17,
//                           ),
//                     label: Text(
//                       isLeaving ? 'Leaving...' : 'Leave Course',
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: Colors.red.shade600,
//                       disabledBackgroundColor: Colors.red.shade200,
//                       foregroundColor: Colors.white,
//                       disabledForegroundColor: Colors.white,
//                       elevation: 0,
//                       padding: const EdgeInsets.symmetric(
//                         vertical: 12,
//                         horizontal: 8,
//                       ),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(11),
//                       ),
//                       textStyle: const TextStyle(
//                         fontSize: 12,
//                         fontWeight: FontWeight.w700,
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             ),

//             // Missing group ID warning.
//             if (groupId <= 0) ...[
//               const SizedBox(height: 9),
//               Text(
//                 'Leave Course is unavailable because the course group ID was not returned by the API.',
//                 style: TextStyle(
//                   color: Colors.orange.shade800,
//                   fontSize: 11,
//                 ),
//               ),
//             ],
//           ],
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // EMPTY STATE
//   // ============================================================

//   Widget buildEmptyState({
//     required IconData icon,
//     required String title,
//     required String message,
//     VoidCallback? onRetry,
//   }) {
//     return Center(
//       child: SingleChildScrollView(
//         padding: const EdgeInsets.all(28),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Container(
//               height: 85,
//               width: 85,
//               decoration: const BoxDecoration(
//                 color: Color(0xFFEAF5F3),
//                 shape: BoxShape.circle,
//               ),
//               child: Icon(
//                 icon,
//                 color: primaryColor,
//                 size: 40,
//               ),
//             ),
//             const SizedBox(height: 18),
//             Text(
//               title,
//               textAlign: TextAlign.center,
//               style: const TextStyle(
//                 color: darkColor,
//                 fontSize: 18,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//             const SizedBox(height: 8),
//             Text(
//               message,
//               textAlign: TextAlign.center,
//               style: const TextStyle(
//                 color: secondaryTextColor,
//                 fontSize: 13,
//                 height: 1.5,
//               ),
//             ),
//             if (onRetry != null) ...[
//               const SizedBox(height: 18),
//               ElevatedButton.icon(
//                 onPressed: onRetry,
//                 icon: const Icon(Icons.refresh),
//                 label: const Text('Try Again'),
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: primaryColor,
//                   foregroundColor: Colors.white,
//                 ),
//               ),
//             ],
//           ],
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // CATALOG BODY
//   // ============================================================

//   Widget buildCatalogBody() {
//     if (isLoading) {
//       return const Center(
//         child: CircularProgressIndicator(
//           color: primaryColor,
//         ),
//       );
//     }

//     if (searchError.isNotEmpty && catalogCourses.isEmpty) {
//       return buildEmptyState(
//         icon: Icons.cloud_off_outlined,
//         title: 'Unable to load catalog',
//         message: searchError,
//         onRetry: () => fetchCatalog(
//           search: searchController.text,
//         ),
//       );
//     }

//     if (catalogCourses.isEmpty) {
//       return buildEmptyState(
//         icon: Icons.search_off_rounded,
//         title: searchController.text.trim().isEmpty
//             ? 'No available courses'
//             : 'No matching courses found',
//         message: searchController.text.trim().isEmpty
//             ? 'All available courses have already been added, or no courses are available.'
//             : 'Try another course name or course code.',
//         onRetry: clearSearch,
//       );
//     }

//     return RefreshIndicator(
//       color: primaryColor,
//       onRefresh: () => fetchCatalog(
//         search: searchController.text,
//       ),
//       child: ListView.builder(
//         keyboardDismissBehavior:
//             ScrollViewKeyboardDismissBehavior.onDrag,
//         physics: const AlwaysScrollableScrollPhysics(),
//         padding: const EdgeInsets.fromLTRB(21, 18, 21, 25),
//         itemCount: catalogCourses.length,
//         itemBuilder: (context, index) {
//           return buildCatalogCard(catalogCourses[index]);
//         },
//       ),
//     );
//   }

//   // ============================================================
//   // MY COURSES BODY
//   // ============================================================

//   Widget buildMyCoursesBody() {
//     if (isMyCoursesLoading) {
//       return const Center(
//         child: CircularProgressIndicator(
//           color: primaryColor,
//         ),
//       );
//     }

//     if (myCoursesError.isNotEmpty && myCourses.isEmpty) {
//       return buildEmptyState(
//         icon: Icons.cloud_off_outlined,
//         title: 'Unable to load courses',
//         message: myCoursesError,
//         onRetry: () => fetchMyCourses(),
//       );
//     }

//     if (myCourses.isEmpty) {
//       return buildEmptyState(
//         icon: Icons.menu_book_outlined,
//         title: 'No enrolled courses',
//         message: 'Add a course from the Course Catalog to get started.',
//         onRetry: () {
//           setState(() {
//             isMyCoursesView = false;
//           });
//         },
//       );
//     }

//     return RefreshIndicator(
//       color: primaryColor,
//       onRefresh: fetchMyCourses,
//       child: ListView.builder(
//         physics: const AlwaysScrollableScrollPhysics(),
//         padding: const EdgeInsets.fromLTRB(21, 18, 21, 25),
//         itemCount: myCourses.length,
//         itemBuilder: (context, index) {
//           return buildMyCourseCard(myCourses[index]);
//         },
//       ),
//     );
//   }

//   // ============================================================
//   // MAIN BUILD
//   // ============================================================

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       key: scaffoldKey,
//       backgroundColor: pageColor,
//       drawer: const StudentDrawer(),
//       appBar: buildAppBar(),
//       body: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Container(
//             width: double.infinity,
//             color: Colors.white,
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 buildPageHeader(),
//                 if (!isMyCoursesView) ...[
//                   buildSearchBar(),
//                   const SizedBox(height: 18),
//                 ] else
//                   const SizedBox(height: 5),
//               ],
//             ),
//           ),

//           Padding(
//             padding: const EdgeInsets.fromLTRB(21, 17, 21, 0),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 Text(
//                   isMyCoursesView
//                       ? 'Your Enrollments'
//                       : 'Available Courses',
//                   style: const TextStyle(
//                     fontWeight: FontWeight.w800,
//                     color: darkColor,
//                     fontSize: 16,
//                   ),
//                 ),
//                 Text(
//                   isMyCoursesView
//                       ? '${myCourses.length} courses'
//                       : '${catalogCourses.length} found',
//                   style: const TextStyle(
//                     color: primaryColor,
//                     fontSize: 12,
//                     fontWeight: FontWeight.w700,
//                   ),
//                 ),
//               ],
//             ),
//           ),

//           Expanded(
//             child: isMyCoursesView
//                 ? buildMyCoursesBody()
//                 : buildCatalogBody(),
//           ),
//         ],
//       ),

//       bottomNavigationBar: BottomNavigationBar(
//         currentIndex: selectedIndex,
//         type: BottomNavigationBarType.fixed,
//         backgroundColor: Colors.white,
//         elevation: 10,
//         selectedItemColor: primaryColor,
//         unselectedItemColor: const Color(0xFF94A3B8),
//         selectedLabelStyle: const TextStyle(
//           fontSize: 11,
//           fontWeight: FontWeight.w700,
//         ),
//         unselectedLabelStyle: const TextStyle(
//           fontSize: 11,
//           fontWeight: FontWeight.w500,
//         ),
//         onTap: onTapBottom,
//         items: const [
//           BottomNavigationBarItem(
//             icon: Icon(Icons.calendar_month_outlined),
//             activeIcon: Icon(Icons.calendar_month),
//             label: 'Schedule',
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.add_box_outlined),
//             activeIcon: Icon(Icons.add_box),
//             label: 'Add Courses',
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.menu_book_outlined),
//             activeIcon: Icon(Icons.menu_book),
//             label: 'My Courses',
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.school_outlined),
//             activeIcon: Icon(Icons.school),
//             label: 'Classes',
//           ),
//         ],
//       ),
//     );
//   }
// }

// // ============================================================
// // STUDENT COURSE CONTENT SCREEN
// //
// // GET /api/Student/my-course-content/{courseId}
// // ============================================================

// class StudentCourseContentScreen extends StatefulWidget {
//   final int courseId;
//   final String courseName;

//   const StudentCourseContentScreen({
//     super.key,
//     required this.courseId,
//     required this.courseName,
//   });

//   @override
//   State<StudentCourseContentScreen> createState() =>
//       _StudentCourseContentScreenState();
// }

// class _StudentCourseContentScreenState
//     extends State<StudentCourseContentScreen> {
//   bool isLoading = true;
//   String errorMessage = '';

//   List<dynamic> courseContents = [];

//   @override
//   void initState() {
//     super.initState();
//     fetchCourseContent();
//   }

//   // ============================================================
//   // GET COURSE CONTENT API
//   // ============================================================

//   Future<void> fetchCourseContent() async {
//     if (!mounted) return;

//     setState(() {
//       isLoading = true;
//       errorMessage = '';
//     });

//     try {
//       final response = await ApiClient.get(
//         '/api/Student/my-course-content/${widget.courseId}',
//       );

//       final data = await ApiClient.decodeJson(response);

//       if (!mounted) return;

//       if (response.statusCode == 200) {
//         setState(() {
//           courseContents =
//               data is Map && data['data'] is List
//                   ? data['data']
//                   : [];
//           isLoading = false;
//         });
//       } else {
//         setState(() {
//           isLoading = false;
//           errorMessage = data is Map
//               ? (data['message']?.toString() ??
//                   'Unable to load course content.')
//               : 'Unable to load course content.';
//         });
//       }
//     } catch (e) {
//       if (!mounted) return;

//       setState(() {
//         isLoading = false;
//         errorMessage = 'Error loading content: $e';
//       });
//     }
//   }

//   // ============================================================
//   // FILE URL
//   // ============================================================

//   String getFileUrl(String path) {
//     String cleanPath = path.trim();

//     if (cleanPath.isEmpty) return '';

//     if (cleanPath.startsWith('http://') ||
//         cleanPath.startsWith('https://')) {
//       return cleanPath;
//     }

//     String base = apiBaseUrl.trim();

//     while (base.endsWith('/')) {
//       base = base.substring(0, base.length - 1);
//     }

//     if (base.toLowerCase().endsWith('/api')) {
//       base = base.substring(0, base.length - 4);
//     }

//     if (!cleanPath.startsWith('/')) {
//       cleanPath = '/$cleanPath';
//     }

//     return '$base$cleanPath';
//   }

//   // ============================================================
//   // FILE HELPERS
//   // ============================================================

//   bool isImageFile(String name) {
//     final lower = name.toLowerCase();

//     return lower.endsWith('.jpg') ||
//         lower.endsWith('.jpeg') ||
//         lower.endsWith('.png');
//   }

//   IconData fileIcon(String name) {
//     final lower = name.toLowerCase();

//     if (lower.endsWith('.pdf')) {
//       return Icons.picture_as_pdf_rounded;
//     }

//     if (lower.endsWith('.doc') || lower.endsWith('.docx')) {
//       return Icons.description_rounded;
//     }

//     if (isImageFile(lower)) {
//       return Icons.image_rounded;
//     }

//     return Icons.insert_drive_file_rounded;
//   }

//   String formatDate(dynamic value) {
//     if (value == null) return '';

//     try {
//       final date = DateTime.parse(value.toString()).toLocal();

//       return '${date.day.toString().padLeft(2, '0')}/'
//           '${date.month.toString().padLeft(2, '0')}/'
//           '${date.year}';
//     } catch (_) {
//       return value.toString();
//     }
//   }

//   void showMessage(String message, {bool error = false}) {
//     if (!mounted) return;

//     ScaffoldMessenger.of(context)
//       ..hideCurrentSnackBar()
//       ..showSnackBar(
//         SnackBar(
//           content: Text(message),
//           backgroundColor:
//               error ? Colors.red.shade700 : primaryColor,
//           behavior: SnackBarBehavior.floating,
//         ),
//       );
//   }

//   // ============================================================
//   // OPEN DOCUMENT
//   // ============================================================

//   Future<void> openFile(String url) async {
//     if (url.isEmpty) {
//       showMessage('File URL is not available.', error: true);
//       return;
//     }

//     try {
//       final uri = Uri.parse(url);

//       final success = await launchUrl(
//         uri,
//         mode: LaunchMode.externalApplication,
//       );

//       if (!success && mounted) {
//         showMessage('Unable to open file.', error: true);
//       }
//     } catch (e) {
//       if (mounted) {
//         showMessage('Unable to open file: $e', error: true);
//       }
//     }
//   }

//   // ============================================================
//   // IMAGE PREVIEW
//   // ============================================================

//   Widget buildImage(String url) {
//     return ClipRRect(
//       borderRadius: BorderRadius.circular(13),
//       child: Container(
//         constraints: const BoxConstraints(
//           maxHeight: 350,
//           minHeight: 150,
//         ),
//         width: double.infinity,
//         color: pageColor,
//         child: Image.network(
//           url,
//           fit: BoxFit.contain,
//           loadingBuilder: (context, child, progress) {
//             if (progress == null) return child;

//             return const SizedBox(
//               height: 200,
//               child: Center(
//                 child: CircularProgressIndicator(
//                   color: primaryColor,
//                 ),
//               ),
//             );
//           },
//           errorBuilder: (_, __, ___) {
//             return const SizedBox(
//               height: 180,
//               child: Center(
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Icon(
//                       Icons.broken_image_outlined,
//                       size: 45,
//                       color: Colors.grey,
//                     ),
//                     SizedBox(height: 8),
//                     Text('Unable to load image'),
//                   ],
//                 ),
//               ),
//             );
//           },
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // DOCUMENT CARD
//   // ============================================================

//   Widget buildDocument(String name, String url) {
//     return Container(
//       padding: const EdgeInsets.all(13),
//       decoration: BoxDecoration(
//         color: pageColor,
//         borderRadius: BorderRadius.circular(13),
//         border: Border.all(color: borderColor),
//       ),
//       child: Row(
//         children: [
//           Container(
//             height: 49,
//             width: 49,
//             decoration: BoxDecoration(
//               color: const Color(0xFFEAF5F3),
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: Icon(
//               fileIcon(name),
//               color: primaryColor,
//               size: 26,
//             ),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Text(
//               name,
//               maxLines: 2,
//               overflow: TextOverflow.ellipsis,
//               style: const TextStyle(
//                 fontWeight: FontWeight.w600,
//                 fontSize: 13,
//                 color: darkColor,
//               ),
//             ),
//           ),
//           const SizedBox(width: 8),
//           ElevatedButton(
//             onPressed: () => openFile(url),
//             style: ElevatedButton.styleFrom(
//               backgroundColor: primaryColor,
//               foregroundColor: Colors.white,
//               elevation: 0,
//               padding: const EdgeInsets.symmetric(
//                 horizontal: 12,
//                 vertical: 10,
//               ),
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(10),
//               ),
//             ),
//             child: const Text('Open'),
//           ),
//         ],
//       ),
//     );
//   }

//   // ============================================================
//   // CONTENT CARD
//   // ============================================================

//   Widget buildContentCard(Map<String, dynamic> content) {
//     final title =
//         (content['title'] ?? 'Course Content').toString();

//     final description =
//         (content['description'] ?? '').toString();

//     final fileName =
//         (content['file_name'] ?? '').toString();

//     final filePath =
//         (content['file_path'] ?? '').toString();

//     final uploadedDate = content['uploaded_date'];

//     final fileUrl = getFileUrl(filePath);

//     final displayName = fileName.trim().isNotEmpty
//         ? fileName
//         : (filePath.isNotEmpty
//             ? filePath.split('/').last
//             : 'Course Content');

//     return Container(
//       margin: const EdgeInsets.only(bottom: 16),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(18),
//         border: Border.all(color: borderColor),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.025),
//             blurRadius: 10,
//             offset: const Offset(0, 3),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Container(
//                 height: 46,
//                 width: 46,
//                 decoration: BoxDecoration(
//                   color: const Color(0xFFEAF5F3),
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 child: const Icon(
//                   Icons.menu_book_rounded,
//                   color: primaryColor,
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       title,
//                       style: const TextStyle(
//                         fontSize: 15,
//                         fontWeight: FontWeight.w800,
//                         color: darkColor,
//                       ),
//                     ),
//                     if (uploadedDate != null) ...[
//                       const SizedBox(height: 5),
//                       Text(
//                         'Uploaded: ${formatDate(uploadedDate)}',
//                         style: const TextStyle(
//                           fontSize: 11,
//                           color: secondaryTextColor,
//                         ),
//                       ),
//                     ],
//                   ],
//                 ),
//               ),
//             ],
//           ),

//           if (description.trim().isNotEmpty) ...[
//             const SizedBox(height: 16),
//             const Text(
//               'Description',
//               style: TextStyle(
//                 fontSize: 13,
//                 fontWeight: FontWeight.bold,
//                 color: darkColor,
//               ),
//             ),
//             const SizedBox(height: 6),
//             Text(
//               description,
//               style: const TextStyle(
//                 fontSize: 13,
//                 height: 1.5,
//                 color: secondaryTextColor,
//               ),
//             ),
//           ],

//           if (fileUrl.isNotEmpty) ...[
//             const SizedBox(height: 16),
//             if (isImageFile(displayName))
//               buildImage(fileUrl)
//             else
//               buildDocument(displayName, fileUrl),
//           ] else ...[
//             const SizedBox(height: 12),
//             const Text(
//               'No file available.',
//               style: TextStyle(
//                 color: secondaryTextColor,
//                 fontSize: 12,
//               ),
//             ),
//           ],
//         ],
//       ),
//     );
//   }

//   // ============================================================
//   // COURSE CONTENT SCREEN BUILD
//   // ============================================================

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: pageColor,
//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         scrolledUnderElevation: 0,
//         iconTheme: const IconThemeData(color: darkColor),
//         title: Text(
//           widget.courseName,
//           maxLines: 1,
//           overflow: TextOverflow.ellipsis,
//           style: const TextStyle(
//             color: darkColor,
//             fontSize: 17,
//             fontWeight: FontWeight.bold,
//           ),
//         ),
//         actions: [
//           IconButton(
//             onPressed: fetchCourseContent,
//             tooltip: 'Refresh',
//             icon: const Icon(
//               Icons.refresh,
//               color: primaryColor,
//             ),
//           ),
//         ],
//       ),
//       body: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Container(
//             width: double.infinity,
//             color: Colors.white,
//             padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 const Text(
//                   'Course Materials',
//                   style: TextStyle(
//                     color: darkColor,
//                     fontSize: 22,
//                     fontWeight: FontWeight.w800,
//                   ),
//                 ),
//                 const SizedBox(height: 5),
//                 const Text(
//                   'View your uploaded notes and learning materials.',
//                   style: TextStyle(
//                     color: secondaryTextColor,
//                     fontSize: 13,
//                   ),
//                 ),
//                 const SizedBox(height: 12),
//                 Text(
//                   '${courseContents.length} materials',
//                   style: const TextStyle(
//                     color: primaryColor,
//                     fontSize: 12,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           Expanded(
//             child: RefreshIndicator(
//               color: primaryColor,
//               onRefresh: fetchCourseContent,
//               child: isLoading
//                   ? ListView(
//                       physics:
//                           const AlwaysScrollableScrollPhysics(),
//                       children: const [
//                         SizedBox(
//                           height: 300,
//                           child: Center(
//                             child: CircularProgressIndicator(
//                               color: primaryColor,
//                             ),
//                           ),
//                         ),
//                       ],
//                     )
//                   : errorMessage.isNotEmpty
//                       ? ListView(
//                           physics:
//                               const AlwaysScrollableScrollPhysics(),
//                           children: [
//                             SizedBox(
//                               height: 350,
//                               child: Center(
//                                 child: Padding(
//                                   padding: const EdgeInsets.all(25),
//                                   child: Column(
//                                     mainAxisSize: MainAxisSize.min,
//                                     children: [
//                                       const Icon(
//                                         Icons.cloud_off_outlined,
//                                         size: 48,
//                                         color: Colors.grey,
//                                       ),
//                                       const SizedBox(height: 15),
//                                       Text(
//                                         errorMessage,
//                                         textAlign: TextAlign.center,
//                                         style: const TextStyle(
//                                           color: secondaryTextColor,
//                                         ),
//                                       ),
//                                       const SizedBox(height: 15),
//                                       ElevatedButton(
//                                         onPressed: fetchCourseContent,
//                                         style: ElevatedButton.styleFrom(
//                                           backgroundColor: primaryColor,
//                                           foregroundColor: Colors.white,
//                                         ),
//                                         child: const Text('Try Again'),
//                                       ),
//                                     ],
//                                   ),
//                                 ),
//                               ),
//                             ),
//                           ],
//                         )
//                       : courseContents.isEmpty
//                           ? ListView(
//                               physics:
//                                   const AlwaysScrollableScrollPhysics(),
//                               children: [
//                                 SizedBox(
//                                   height: 350,
//                                   child: Center(
//                                     child: Column(
//                                       mainAxisSize: MainAxisSize.min,
//                                       children: [
//                                         Container(
//                                           height: 85,
//                                           width: 85,
//                                           decoration: const BoxDecoration(
//                                             color: Color(0xFFEAF5F3),
//                                             shape: BoxShape.circle,
//                                           ),
//                                           child: const Icon(
//                                             Icons.folder_open_outlined,
//                                             color: primaryColor,
//                                             size: 42,
//                                           ),
//                                         ),
//                                         const SizedBox(height: 17),
//                                         const Text(
//                                           'No Course Content',
//                                           style: TextStyle(
//                                             color: darkColor,
//                                             fontSize: 18,
//                                             fontWeight: FontWeight.bold,
//                                           ),
//                                         ),
//                                         const SizedBox(height: 7),
//                                         const Text(
//                                           'No content has been uploaded\nfor this course yet.',
//                                           textAlign: TextAlign.center,
//                                           style: TextStyle(
//                                             color: secondaryTextColor,
//                                             height: 1.5,
//                                           ),
//                                         ),
//                                       ],
//                                     ),
//                                   ),
//                                 ),
//                               ],
//                             )
//                           : ListView.builder(
//                               physics:
//                                   const AlwaysScrollableScrollPhysics(),
//                               padding: const EdgeInsets.all(20),
//                               itemCount: courseContents.length,
//                               itemBuilder: (context, index) {
//                                 final item = courseContents[index];

//                                 if (item is! Map) {
//                                   return const SizedBox.shrink();
//                                 }

//                                 return buildContentCard(
//                                   Map<String, dynamic>.from(item),
//                                 );
//                               },
//                             ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }


































// // import 'dart:async';
// // import 'dart:io';

// // import 'package:flutter/material.dart';
// // import 'package:file_picker/file_picker.dart';
// // import 'package:house_of_tutor/StudentHome.dart';
// // import 'package:house_of_tutor/StudentAllClasses.dart';
// // import 'package:house_of_tutor/StudentCourses.dart';
// // import 'package:house_of_tutor/StudentDrawer.dart';
// // import 'package:house_of_tutor/services/api_client.dart';
// // import 'package:house_of_tutor/services/api_config.dart';
// // import 'package:url_launcher/url_launcher.dart';

// // // ============================================================
// // // COLORS
// // // ============================================================

// // const Color primaryColor = Color(0xFF1E8E7E);
// // const Color pageColor = Color(0xFFF6F8FA);
// // const Color darkColor = Color(0xFF202C3B);
// // const Color secondaryTextColor = Color(0xFF718096);
// // const Color borderColor = Color(0xFFE3E9EE);

// // // ============================================================
// // // STUDENT ADD COURSES
// // // ============================================================

// // class StudentAddCourses extends StatefulWidget {
// //   const StudentAddCourses({super.key});

// //   @override
// //   State<StudentAddCourses> createState() => _StudentAddCoursesState();
// // }

// // class _StudentAddCoursesState extends State<StudentAddCourses> {
// //   final GlobalKey<ScaffoldState> scaffoldKey =
// //       GlobalKey<ScaffoldState>();

// //   final TextEditingController searchController =
// //       TextEditingController();

// //   Timer? searchTimer;

// //   bool isLoading = true;
// //   bool isMyCoursesLoading = false;
// //   bool isMyCoursesView = false;

// //   String searchError = '';
// //   String myCoursesError = '';

// //   List<dynamic> catalogCourses = [];
// //   List<dynamic> myCourses = [];

// //   final Set<int> addingCourseIds = {};

// //   int selectedIndex = 1;

// //   @override
// //   void initState() {
// //     super.initState();
// //     loadInitialData();
// //   }

// //   @override
// //   void dispose() {
// //     searchTimer?.cancel();
// //     searchController.dispose();
// //     super.dispose();
// //   }

// //   // ============================================================
// //   // COMMON HELPERS
// //   // ============================================================

// //   int courseIdOf(dynamic course) {
// //     if (course is! Map) return 0;

// //     return int.tryParse(
// //           (course['course_id'] ??
// //                   course['courseId'] ??
// //                   course['CourseId'] ??
// //                   0)
// //               .toString(),
// //         ) ??
// //         0;
// //   }

// //   String courseNameOf(dynamic course) {
// //     if (course is! Map) return 'Unknown Course';

// //     return (course['course_name'] ??
// //             course['course_title'] ??
// //             course['CourseTitle'] ??
// //             'Unknown Course')
// //         .toString();
// //   }

// //   List<dynamic> extractList(dynamic data) {
// //     if (data is List) return data;

// //     if (data is Map) {
// //       if (data['data'] is List) {
// //         return data['data'];
// //       }

// //       if (data['courses'] is List) {
// //         return data['courses'];
// //       }
// //     }

// //     return [];
// //   }

// //   String responseMessage(dynamic data, String fallback) {
// //     if (data is Map && data['message'] != null) {
// //       return data['message'].toString();
// //     }

// //     return fallback;
// //   }

// //   void showMessage(String message, {bool error = false}) {
// //     if (!mounted) return;

// //     ScaffoldMessenger.of(context)
// //       ..hideCurrentSnackBar()
// //       ..showSnackBar(
// //         SnackBar(
// //           content: Text(message),
// //           backgroundColor:
// //               error ? Colors.red.shade700 : primaryColor,
// //           behavior: SnackBarBehavior.floating,
// //           margin: const EdgeInsets.all(12),
// //           duration: const Duration(seconds: 3),
// //         ),
// //       );
// //   }

// //   // ============================================================
// //   // INITIAL DATA
// //   // ============================================================

// //   Future<void> loadInitialData() async {
// //     await Future.wait([
// //       fetchCatalog(),
// //       fetchMyCourses(silent: true),
// //     ]);
// //   }

// //   // ============================================================
// //   // API 1: GET AVAILABLE COURSES
// //   //
// //   // GET /api/Student/all-courses?search=
// //   //
// //   // Supports searching by:
// //   // 1. Course name
// //   // 2. Course code
// //   // ============================================================

// //   Future<void> fetchCatalog({String search = ''}) async {
// //     if (!mounted) return;

// //     setState(() {
// //       isLoading = true;
// //       searchError = '';
// //     });

// //     try {
// //       String url = '/api/Student/all-courses';

// //       if (search.trim().isNotEmpty) {
// //         url += '?search=${Uri.encodeQueryComponent(search.trim())}';
// //       }

// //       final response = await ApiClient.get(url);
// //       final data = await ApiClient.decodeJson(response);

// //       if (!mounted) return;

// //       if (response.statusCode == 200) {
// //         setState(() {
// //           catalogCourses = extractList(data);
// //           isLoading = false;
// //           searchError = '';
// //         });
// //       } else {
// //         setState(() {
// //           isLoading = false;
// //           searchError = responseMessage(
// //             data,
// //             'Unable to load course catalog.',
// //           );
// //         });
// //       }
// //     } catch (e) {
// //       if (!mounted) return;

// //       setState(() {
// //         isLoading = false;
// //         searchError = 'Error loading courses: $e';
// //       });
// //     }
// //   }

// //   // ============================================================
// //   // SEARCH WITH DEBOUNCE
// //   // ============================================================

// //   void onSearchChanged(String value) {
// //     searchTimer?.cancel();

// //     searchTimer = Timer(
// //       const Duration(milliseconds: 450),
// //       () {
// //         if (!mounted) return;

// //         fetchCatalog(search: value);
// //       },
// //     );
// //   }

// //   void clearSearch() {
// //     searchTimer?.cancel();
// //     searchController.clear();
// //     fetchCatalog();
// //   }

// //   // ============================================================
// //   // API 2: GET MY ENROLLED COURSES
// //   //
// //   // GET /api/Student/my-courses-for-student-add-courses
// //   // ============================================================

// //   Future<void> fetchMyCourses({bool silent = false}) async {
// //     if (!mounted) return;

// //     if (!silent) {
// //       setState(() {
// //         isMyCoursesLoading = true;
// //         myCoursesError = '';
// //       });
// //     }

// //     try {
// //       final response = await ApiClient.get(
// //         '/api/Student/my-courses-for-student-add-courses',
// //       );

// //       final data = await ApiClient.decodeJson(response);

// //       if (!mounted) return;

// //       if (response.statusCode == 200) {
// //         setState(() {
// //           myCourses = extractList(data);
// //           isMyCoursesLoading = false;
// //           myCoursesError = '';
// //         });
// //       } else {
// //         setState(() {
// //           isMyCoursesLoading = false;
// //           myCoursesError = responseMessage(
// //             data,
// //             'Unable to load your courses.',
// //           );
// //         });
// //       }
// //     } catch (e) {
// //       if (!mounted) return;

// //       setState(() {
// //         isMyCoursesLoading = false;
// //         myCoursesError = 'Error loading your courses: $e';
// //       });
// //     }
// //   }

// //   // ============================================================
// //   // API 3: ADD COURSE
// //   //
// //   // POST /api/Student/add-courses
// //   //
// //   // BODY:
// //   // {
// //   //   "courseIds": [1]
// //   // }
// //   // ============================================================

// //   Future<String?> addStudentCourse(int courseId) async {
// //     if (courseId <= 0) {
// //       return 'Invalid course ID.';
// //     }

// //     if (addingCourseIds.contains(courseId)) {
// //       return 'Please wait.';
// //     }

// //     setState(() {
// //       addingCourseIds.add(courseId);
// //     });

// //     try {
// //       final response = await ApiClient.post(
// //         '/api/Student/add-courses',
// //         {
// //           'courseIds': [courseId],
// //         },
// //       );

// //       final data = await ApiClient.decodeJson(response);

// //       if (!mounted) return 'Screen is no longer available.';

// //       if (response.statusCode == 200) {
// //         setState(() {
// //           catalogCourses.removeWhere(
// //             (course) => courseIdOf(course) == courseId,
// //           );
// //         });

// //         await fetchMyCourses(silent: true);

// //         if (mounted) {
// //           showMessage(
// //             responseMessage(
// //               data,
// //               'Course added successfully.',
// //             ),
// //           );
// //         }

// //         return null;
// //       }

// //       return responseMessage(
// //         data,
// //         'Unable to add course.',
// //       );
// //     } catch (e) {
// //       return 'Error adding course: $e';
// //     } finally {
// //       if (mounted) {
// //         setState(() {
// //           addingCourseIds.remove(courseId);
// //         });
// //       }
// //     }
// //   }

// //   Future<void> handleAddCourse(int id) async {
// //     final error = await addStudentCourse(id);

// //     if (!mounted) return;

// //     if (error != null) {
// //       showMessage(error, error: true);
// //     }
// //   }

// //   // ============================================================
// //   // COURSE CODE HELPERS
// //   // ============================================================

// //   List<dynamic> courseCodesOf(dynamic course) {
// //     if (course is! Map) return [];

// //     final codes = course['course_codes'] ??
// //         course['courseCodes'] ??
// //         course['CourseCodes'];

// //     return codes is List ? codes : [];
// //   }

// //   String codeOf(dynamic code) {
// //     if (code is! Map) return '';

// //     return (code['course_code'] ??
// //             code['courseCode'] ??
// //             code['CourseCode1'] ??
// //             '')
// //         .toString();
// //   }

// //   String instituteOf(dynamic code) {
// //     if (code is! Map) return '';

// //     return (code['institute'] ?? '').toString();
// //   }

// //   String programOf(dynamic code) {
// //     if (code is! Map) return '';

// //     return (code['program'] ?? '').toString();
// //   }

// //   // ============================================================
// //   // BOTTOM NAVIGATION
// //   // ============================================================

// //   void onTapBottom(int index) {
// //     if (index == selectedIndex) return;

// //     Widget? screen;

// //     switch (index) {
// //       case 0:
// //         screen = const StudentHome();
// //         break;
// //       case 2:
// //         screen = const StudentCourses();
// //         break;
// //       case 3:
// //         screen = const StudentAllClasses();
// //         break;
// //     }

// //     if (screen == null) return;

// //     Navigator.pushReplacement(
// //       context,
// //       MaterialPageRoute(
// //         builder: (_) => screen!,
// //       ),
// //     );
// //   }

// //   // ============================================================
// //   // UPLOAD COURSE CONTENT
// //   //
// //   // POST /api/Student/upload-course-content
// //   //
// //   // MULTIPART:
// //   // course_id
// //   // title
// //   // description
// //   // file
// //   // ============================================================

// //   Future<void> uploadCourseContent(int courseId) async {
// //     final result = await FilePicker.platform.pickFiles(
// //       type: FileType.custom,
// //       allowedExtensions: [
// //         'pdf',
// //         'doc',
// //         'docx',
// //         'jpg',
// //         'jpeg',
// //         'png',
// //       ],
// //     );

// //     if (result == null) return;

// //     final selectedFile = result.files.single;

// //     if (selectedFile.path == null) {
// //       showMessage(
// //         'Unable to access selected file.',
// //         error: true,
// //       );
// //       return;
// //     }

// //     final file = File(selectedFile.path!);

// //     if (!await file.exists()) {
// //       showMessage('Selected file does not exist.', error: true);
// //       return;
// //     }

// //     final fileSize = await file.length();

// //     if (fileSize <= 0) {
// //       showMessage('Selected file is empty.', error: true);
// //       return;
// //     }

// //     if (fileSize > 100 * 1024 * 1024) {
// //       showMessage('Maximum file size is 100 MB.', error: true);
// //       return;
// //     }

// //     final titleController = TextEditingController();
// //     final descriptionController = TextEditingController();

// //     final shouldUpload = await showDialog<bool>(
// //       context: context,
// //       builder: (dialogContext) {
// //         return AlertDialog(
// //           shape: RoundedRectangleBorder(
// //             borderRadius: BorderRadius.circular(20),
// //           ),
// //           title: const Text(
// //             'Upload Course Content',
// //             style: TextStyle(
// //               fontWeight: FontWeight.bold,
// //               color: darkColor,
// //             ),
// //           ),
// //           content: SingleChildScrollView(
// //             child: Column(
// //               mainAxisSize: MainAxisSize.min,
// //               children: [
// //                 Container(
// //                   padding: const EdgeInsets.all(12),
// //                   decoration: BoxDecoration(
// //                     color: const Color(0xFFEAF5F3),
// //                     borderRadius: BorderRadius.circular(12),
// //                   ),
// //                   child: Row(
// //                     children: [
// //                       const Icon(
// //                         Icons.insert_drive_file_outlined,
// //                         color: primaryColor,
// //                         size: 28,
// //                       ),
// //                       const SizedBox(width: 10),
// //                       Expanded(
// //                         child: Text(
// //                           selectedFile.name,
// //                           maxLines: 2,
// //                           overflow: TextOverflow.ellipsis,
// //                           style: const TextStyle(fontSize: 12),
// //                         ),
// //                       ),
// //                     ],
// //                   ),
// //                 ),
// //                 const SizedBox(height: 17),
// //                 TextField(
// //                   controller: titleController,
// //                   decoration: const InputDecoration(
// //                     labelText: 'Content Title *',
// //                     hintText: 'Example: Week 1 Notes',
// //                     prefixIcon: Icon(Icons.title),
// //                     border: OutlineInputBorder(),
// //                   ),
// //                 ),
// //                 const SizedBox(height: 13),
// //                 TextField(
// //                   controller: descriptionController,
// //                   maxLines: 3,
// //                   decoration: const InputDecoration(
// //                     labelText: 'Description',
// //                     hintText: 'Enter content description',
// //                     prefixIcon: Icon(Icons.description_outlined),
// //                     border: OutlineInputBorder(),
// //                   ),
// //                 ),
// //               ],
// //             ),
// //           ),
// //           actions: [
// //             TextButton(
// //               onPressed: () {
// //                 Navigator.pop(dialogContext, false);
// //               },
// //               child: const Text('Cancel'),
// //             ),
// //             ElevatedButton(
// //               style: ElevatedButton.styleFrom(
// //                 backgroundColor: primaryColor,
// //                 foregroundColor: Colors.white,
// //               ),
// //               onPressed: () {
// //                 if (titleController.text.trim().isEmpty) {
// //                   showMessage(
// //                     'Please enter content title.',
// //                     error: true,
// //                   );
// //                   return;
// //                 }

// //                 Navigator.pop(dialogContext, true);
// //               },
// //               child: const Text('Continue'),
// //             ),
// //           ],
// //         );
// //       },
// //     );

// //     if (shouldUpload != true || !mounted) {
// //       titleController.dispose();
// //       descriptionController.dispose();
// //       return;
// //     }

// //     // Show upload progress.
// //     showDialog(
// //       context: context,
// //       barrierDismissible: false,
// //       builder: (_) => const Center(
// //         child: Card(
// //           child: Padding(
// //             padding: EdgeInsets.all(25),
// //             child: Column(
// //               mainAxisSize: MainAxisSize.min,
// //               children: [
// //                 CircularProgressIndicator(color: primaryColor),
// //                 SizedBox(height: 15),
// //                 Text('Uploading course content...'),
// //               ],
// //             ),
// //           ),
// //         ),
// //       ),
// //     );

// //     try {
// //       final response = await ApiClient.uploadFile(
// //         '/api/Student/upload-course-content',
// //         fields: {
// //           'course_id': courseId.toString(),
// //           'title': titleController.text.trim(),
// //           'description': descriptionController.text.trim(),
// //         },
// //         fileFieldName: 'file',
// //         file: file,
// //       );

// //       final data = await ApiClient.decodeJson(response);

// //       if (!mounted) return;

// //       // Close only the upload progress dialog.
// //       Navigator.of(context, rootNavigator: true).pop();

// //       if (response.statusCode == 200) {
// //         showMessage(
// //           responseMessage(
// //             data,
// //             'Course content uploaded successfully.',
// //           ),
// //         );
// //       } else {
// //         showMessage(
// //           responseMessage(
// //             data,
// //             'Course content upload failed.',
// //           ),
// //           error: true,
// //         );
// //       }
// //     } catch (e) {
// //       if (!mounted) return;

// //       Navigator.of(context, rootNavigator: true).pop();

// //       showMessage(
// //         'Upload failed: $e',
// //         error: true,
// //       );
// //     } finally {
// //       titleController.dispose();
// //       descriptionController.dispose();
// //     }
// //   }

// //   // ============================================================
// //   // OPEN COURSE CONTENT
// //   // ============================================================

// //   void openCourseDetails(Map<String, dynamic> course) {
// //     final id = courseIdOf(course);

// //     if (id <= 0) {
// //       showMessage('Invalid course ID.', error: true);
// //       return;
// //     }

// //     Navigator.push(
// //       context,
// //       MaterialPageRoute(
// //         builder: (_) => StudentCourseContentScreen(
// //           courseId: id,
// //           courseName: courseNameOf(course),
// //         ),
// //       ),
// //     );
// //   }

// //   // ============================================================
// //   // HEADER LOGO
// //   // ============================================================

// //   Widget buildLogo() {
// //     return Image.asset(
// //       'assets/images/logo.png',
// //       width: 37,
// //       height: 37,
// //       errorBuilder: (_, __, ___) {
// //         return const Icon(
// //           Icons.school,
// //           color: primaryColor,
// //           size: 32,
// //         );
// //       },
// //     );
// //   }

// //   // ============================================================
// //   // APP BAR
// //   // ============================================================

// //   PreferredSizeWidget buildAppBar() {
// //     return AppBar(
// //       backgroundColor: Colors.white,
// //       elevation: 0,
// //       scrolledUnderElevation: 0,
// //       toolbarHeight: 75,
// //       leading: IconButton(
// //         onPressed: () {
// //           scaffoldKey.currentState?.openDrawer();
// //         },
// //         icon: Container(
// //           height: 43,
// //           width: 43,
// //           decoration: BoxDecoration(
// //             color: const Color(0xFFF5F7F8),
// //             borderRadius: BorderRadius.circular(13),
// //           ),
// //           child: const Icon(
// //             Icons.menu,
// //             color: darkColor,
// //             size: 25,
// //           ),
// //         ),
// //       ),
// //       title: Row(
// //         mainAxisSize: MainAxisSize.min,
// //         children: [
// //           buildLogo(),
// //           const SizedBox(width: 9),
// //           const Text(
// //             'House of Tutor',
// //             style: TextStyle(
// //               color: primaryColor,
// //               fontWeight: FontWeight.w800,
// //               fontSize: 19,
// //             ),
// //           ),
// //         ],
// //       ),
// //       centerTitle: true,
// //     );
// //   }

// //   // ============================================================
// //   // PAGE HEADER
// //   // ============================================================

// //   Widget buildPageHeader() {
// //     return Padding(
// //       padding: const EdgeInsets.fromLTRB(21, 23, 21, 18),
// //       child: Column(
// //         crossAxisAlignment: CrossAxisAlignment.start,
// //         children: [
// //           Row(
// //             children: [
// //               Expanded(
// //                 child: Text(
// //                   isMyCoursesView ? 'My Courses' : 'Course Catalog',
// //                   style: const TextStyle(
// //                     fontSize: 26,
// //                     fontWeight: FontWeight.w800,
// //                     color: darkColor,
// //                     letterSpacing: -0.5,
// //                   ),
// //                 ),
// //               ),
// //               if (isMyCoursesView)
// //                 _roundAction(
// //                   icon: Icons.refresh,
// //                   onTap: () => fetchMyCourses(),
// //                 )
// //               else
// //                 _roundAction(
// //                   icon: Icons.refresh,
// //                   onTap: () => fetchCatalog(
// //                     search: searchController.text,
// //                   ),
// //                 ),
// //             ],
// //           ),
// //           const SizedBox(height: 7),
// //           Text(
// //             isMyCoursesView
// //                 ? 'Manage your enrolled courses and learning materials.'
// //                 : 'Search by course name or course code',
// //             style: const TextStyle(
// //               fontSize: 15,
// //               color: secondaryTextColor,
// //               height: 1.4,
// //             ),
// //           ),
// //           const SizedBox(height: 19),

// //           // Catalog / My Courses switch.
// //           Container(
// //             padding: const EdgeInsets.all(4),
// //             decoration: BoxDecoration(
// //               color: const Color(0xFFECEFF1),
// //               borderRadius: BorderRadius.circular(13),
// //             ),
// //             child: Row(
// //               children: [
// //                 Expanded(
// //                   child: _viewTab(
// //                     title: 'Course Catalog',
// //                     selected: !isMyCoursesView,
// //                     onTap: () {
// //                       setState(() {
// //                         isMyCoursesView = false;
// //                       });
// //                     },
// //                   ),
// //                 ),
// //                 Expanded(
// //                   child: _viewTab(
// //                     title: 'My Courses (${myCourses.length})',
// //                     selected: isMyCoursesView,
// //                     onTap: () {
// //                       setState(() {
// //                         isMyCoursesView = true;
// //                       });

// //                       fetchMyCourses(silent: true);
// //                     },
// //                   ),
// //                 ),
// //               ],
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //   }

// //   Widget _viewTab({
// //     required String title,
// //     required bool selected,
// //     required VoidCallback onTap,
// //   }) {
// //     return GestureDetector(
// //       onTap: onTap,
// //       child: AnimatedContainer(
// //         duration: const Duration(milliseconds: 180),
// //         padding: const EdgeInsets.symmetric(vertical: 12),
// //         decoration: BoxDecoration(
// //           color: selected ? Colors.white : Colors.transparent,
// //           borderRadius: BorderRadius.circular(10),
// //           boxShadow: selected
// //               ? [
// //                   BoxShadow(
// //                     color: Colors.black.withOpacity(0.05),
// //                     blurRadius: 5,
// //                   ),
// //                 ]
// //               : [],
// //         ),
// //         child: Center(
// //           child: Text(
// //             title,
// //             style: TextStyle(
// //               fontSize: 12,
// //               fontWeight:
// //                   selected ? FontWeight.bold : FontWeight.w500,
// //               color: selected ? primaryColor : secondaryTextColor,
// //             ),
// //           ),
// //         ),
// //       ),
// //     );
// //   }

// //   Widget _roundAction({
// //     required IconData icon,
// //     required VoidCallback onTap,
// //   }) {
// //     return Material(
// //       color: const Color(0xFFEAF5F3),
// //       borderRadius: BorderRadius.circular(30),
// //       child: InkWell(
// //         borderRadius: BorderRadius.circular(30),
// //         onTap: onTap,
// //         child: SizedBox(
// //           height: 43,
// //           width: 43,
// //           child: Icon(
// //             icon,
// //             color: primaryColor,
// //           ),
// //         ),
// //       ),
// //     );
// //   }

// //   // ============================================================
// //   // SEARCH BAR
// //   // ============================================================

// //   Widget buildSearchBar() {
// //     return Padding(
// //       padding: const EdgeInsets.symmetric(horizontal: 21),
// //       child: Column(
// //         crossAxisAlignment: CrossAxisAlignment.start,
// //         children: [
// //           Container(
// //             height: 58,
// //             decoration: BoxDecoration(
// //               color: Colors.white,
// //               borderRadius: BorderRadius.circular(15),
// //               border: Border.all(color: borderColor),
// //               boxShadow: [
// //                 BoxShadow(
// //                   color: Colors.black.withOpacity(0.025),
// //                   blurRadius: 8,
// //                   offset: const Offset(0, 2),
// //                 ),
// //               ],
// //             ),
// //             child: TextField(
// //               controller: searchController,
// //               onChanged: onSearchChanged,
// //               textInputAction: TextInputAction.search,
// //               onSubmitted: (value) {
// //                 searchTimer?.cancel();
// //                 fetchCatalog(search: value);
// //               },
// //               decoration: InputDecoration(
// //                 hintText: 'Search course name or code (e.g. OOP, CS)',
// //                 hintStyle: TextStyle(
// //                   color: Colors.blueGrey.shade300,
// //                   fontSize: 13,
// //                 ),
// //                 prefixIcon: const Icon(
// //                   Icons.search,
// //                   color: secondaryTextColor,
// //                   size: 25,
// //                 ),
// //                 suffixIcon: searchController.text.isNotEmpty
// //                     ? IconButton(
// //                         onPressed: clearSearch,
// //                         icon: const Icon(
// //                           Icons.close,
// //                           color: secondaryTextColor,
// //                         ),
// //                       )
// //                     : null,
// //                 border: InputBorder.none,
// //                 contentPadding: const EdgeInsets.symmetric(
// //                   vertical: 18,
// //                   horizontal: 10,
// //                 ),
// //               ),
// //             ),
// //           ),
// //           const SizedBox(height: 9),
// //           const Text(
// //             'Search supports partial course names and course codes.',
// //             style: TextStyle(
// //               fontSize: 12,
// //               color: secondaryTextColor,
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //   }

// //   // ============================================================
// //   // COURSE CATALOG CARD
// //   // ============================================================

// //   Widget buildCatalogCard(dynamic course) {
// //     final id = courseIdOf(course);
// //     final name = courseNameOf(course);
// //     final codes = courseCodesOf(course);
// //     final isAdding = addingCourseIds.contains(id);

// //     return Container(
// //       margin: const EdgeInsets.only(bottom: 14),
// //       padding: const EdgeInsets.all(16),
// //       decoration: BoxDecoration(
// //         color: Colors.white,
// //         borderRadius: BorderRadius.circular(19),
// //         border: Border.all(color: borderColor),
// //         boxShadow: [
// //           BoxShadow(
// //             color: Colors.black.withOpacity(0.025),
// //             blurRadius: 10,
// //             offset: const Offset(0, 3),
// //           ),
// //         ],
// //       ),
// //       child: Column(
// //         crossAxisAlignment: CrossAxisAlignment.start,
// //         children: [
// //           Row(
// //             crossAxisAlignment: CrossAxisAlignment.center,
// //             children: [
// //               Container(
// //                 width: 58,
// //                 height: 58,
// //                 decoration: BoxDecoration(
// //                   color: const Color(0xFFEAF5FC),
// //                   borderRadius: BorderRadius.circular(15),
// //                 ),
// //                 child: const Icon(
// //                   Icons.school_rounded,
// //                   color: Color(0xFF159AC8),
// //                   size: 32,
// //                 ),
// //               ),
// //               const SizedBox(width: 13),
// //               Expanded(
// //                 child: Column(
// //                   crossAxisAlignment: CrossAxisAlignment.start,
// //                   children: [
// //                     Text(
// //                       name,
// //                       maxLines: 2,
// //                       overflow: TextOverflow.ellipsis,
// //                       style: const TextStyle(
// //                         fontSize: 16,
// //                         fontWeight: FontWeight.w800,
// //                         color: darkColor,
// //                       ),
// //                     ),
// //                     const SizedBox(height: 6),
// //                     const Text(
// //                       'Course Content required after adding',
// //                       style: TextStyle(
// //                         fontSize: 12,
// //                         color: secondaryTextColor,
// //                       ),
// //                     ),
// //                   ],
// //                 ),
// //               ),
// //               const SizedBox(width: 8),
// //               SizedBox(
// //                 height: 43,
// //                 child: ElevatedButton(
// //                   onPressed: id <= 0 || isAdding
// //                       ? null
// //                       : () => handleAddCourse(id),
// //                   style: ElevatedButton.styleFrom(
// //                     backgroundColor: primaryColor,
// //                     disabledBackgroundColor:
// //                         primaryColor.withOpacity(0.5),
// //                     foregroundColor: Colors.white,
// //                     elevation: 0,
// //                     padding: const EdgeInsets.symmetric(
// //                       horizontal: 14,
// //                     ),
// //                     shape: RoundedRectangleBorder(
// //                       borderRadius: BorderRadius.circular(12),
// //                     ),
// //                   ),
// //                   child: isAdding
// //                       ? const SizedBox(
// //                           height: 19,
// //                           width: 19,
// //                           child: CircularProgressIndicator(
// //                             color: Colors.white,
// //                             strokeWidth: 2,
// //                           ),
// //                         )
// //                       : const Row(
// //                           mainAxisSize: MainAxisSize.min,
// //                           children: [
// //                             Icon(Icons.add, size: 20),
// //                             SizedBox(width: 3),
// //                             Text(
// //                               'Add',
// //                               style: TextStyle(
// //                                 fontWeight: FontWeight.bold,
// //                                 fontSize: 13,
// //                               ),
// //                             ),
// //                           ],
// //                         ),
// //                 ),
// //               ),
// //             ],
// //           ),

// //           const SizedBox(height: 15),
// //           const Divider(height: 1, color: Color(0xFFEDF0F2)),
// //           const SizedBox(height: 13),

// //           if (codes.isEmpty)
// //             const Padding(
// //               padding: EdgeInsets.symmetric(vertical: 8),
// //               child: Text(
// //                 'No course code available',
// //                 style: TextStyle(
// //                   color: secondaryTextColor,
// //                   fontSize: 13,
// //                 ),
// //               ),
// //             )
// //           else ...[
// //             ...List.generate(codes.length, (index) {
// //               final code = codes[index];

// //               final courseCode = codeOf(code);
// //               final institute = instituteOf(code);
// //               final program = programOf(code);

// //               return Container(
// //                 width: double.infinity,
// //                 margin: EdgeInsets.only(
// //                   bottom: index == codes.length - 1 ? 0 : 9,
// //                 ),
// //                 padding: const EdgeInsets.all(12),
// //                 decoration: BoxDecoration(
// //                   color: const Color(0xFFF7F9FB),
// //                   borderRadius: BorderRadius.circular(13),
// //                   border: Border.all(
// //                     color: const Color(0xFFE5EAEE),
// //                   ),
// //                 ),
// //                 child: Column(
// //                   crossAxisAlignment: CrossAxisAlignment.start,
// //                   children: [
// //                     Row(
// //                       children: [
// //                         const Icon(
// //                           Icons.confirmation_number,
// //                           size: 17,
// //                           color: primaryColor,
// //                         ),
// //                         const SizedBox(width: 7),
// //                         Expanded(
// //                           child: Text(
// //                             courseCode.isEmpty
// //                                 ? 'Course code not available'
// //                                 : courseCode,
// //                             style: const TextStyle(
// //                               color: primaryColor,
// //                               fontWeight: FontWeight.w800,
// //                               fontSize: 14,
// //                             ),
// //                           ),
// //                         ),
// //                       ],
// //                     ),
// //                     if (institute.isNotEmpty) ...[
// //                       const SizedBox(height: 8),
// //                       _metadataRow(
// //                         'Institute',
// //                         institute,
// //                       ),
// //                     ],
// //                     if (program.isNotEmpty) ...[
// //                       const SizedBox(height: 6),
// //                       _metadataRow(
// //                         'Program',
// //                         program,
// //                       ),
// //                     ],
// //                   ],
// //                 ),
// //               );
// //             }),
// //           ],
// //         ],
// //       ),
// //     );
// //   }

// //   Widget _metadataRow(String label, String value) {
// //     return RichText(
// //       text: TextSpan(
// //         style: const TextStyle(
// //           fontSize: 12,
// //           color: secondaryTextColor,
// //         ),
// //         children: [
// //           TextSpan(
// //             text: '$label: ',
// //             style: const TextStyle(
// //               fontWeight: FontWeight.w600,
// //               color: darkColor,
// //             ),
// //           ),
// //           TextSpan(text: value),
// //         ],
// //       ),
// //     );
// //   }

// //   // ============================================================
// //   // MY COURSE CARD
// //   // ============================================================

// //   Widget buildMyCourseCard(dynamic course) {
// //     final id = courseIdOf(course);
// //     final name = courseNameOf(course);

// //     return Container(
// //       margin: const EdgeInsets.only(bottom: 13),
// //       decoration: BoxDecoration(
// //         color: Colors.white,
// //         borderRadius: BorderRadius.circular(17),
// //         border: Border.all(color: borderColor),
// //       ),
// //       child: InkWell(
// //         borderRadius: BorderRadius.circular(17),
// //         onTap: () {
// //           if (course is Map) {
// //             openCourseDetails(
// //               Map<String, dynamic>.from(course),
// //             );
// //           }
// //         },
// //         child: Padding(
// //           padding: const EdgeInsets.all(15),
// //           child: Row(
// //             children: [
// //               Container(
// //                 height: 52,
// //                 width: 52,
// //                 decoration: BoxDecoration(
// //                   color: const Color(0xFFEAF5F3),
// //                   borderRadius: BorderRadius.circular(14),
// //                 ),
// //                 child: const Icon(
// //                   Icons.menu_book_rounded,
// //                   color: primaryColor,
// //                   size: 27,
// //                 ),
// //               ),
// //               const SizedBox(width: 13),
// //               Expanded(
// //                 child: Column(
// //                   crossAxisAlignment: CrossAxisAlignment.start,
// //                   children: [
// //                     Text(
// //                       name,
// //                       maxLines: 2,
// //                       overflow: TextOverflow.ellipsis,
// //                       style: const TextStyle(
// //                         color: darkColor,
// //                         fontWeight: FontWeight.bold,
// //                         fontSize: 15,
// //                       ),
// //                     ),
// //                     const SizedBox(height: 6),
// //                     const Text(
// //                       'View course content',
// //                       style: TextStyle(
// //                         fontSize: 12,
// //                         color: secondaryTextColor,
// //                       ),
// //                     ),
// //                   ],
// //                 ),
// //               ),
// //               IconButton(
// //                 tooltip: 'Upload content',
// //                 onPressed: id > 0
// //                     ? () => uploadCourseContent(id)
// //                     : null,
// //                 style: IconButton.styleFrom(
// //                   backgroundColor: const Color(0xFFEAF5F3),
// //                 ),
// //                 icon: const Icon(
// //                   Icons.cloud_upload_outlined,
// //                   color: primaryColor,
// //                 ),
// //               ),
// //               const Icon(
// //                 Icons.chevron_right,
// //                 color: secondaryTextColor,
// //               ),
// //             ],
// //           ),
// //         ),
// //       ),
// //     );
// //   }

// //   // ============================================================
// //   // EMPTY STATE
// //   // ============================================================

// //   Widget buildEmptyState({
// //     required IconData icon,
// //     required String title,
// //     required String message,
// //     VoidCallback? onRetry,
// //   }) {
// //     return Center(
// //       child: SingleChildScrollView(
// //         padding: const EdgeInsets.all(28),
// //         child: Column(
// //           mainAxisAlignment: MainAxisAlignment.center,
// //           children: [
// //             Container(
// //               height: 85,
// //               width: 85,
// //               decoration: const BoxDecoration(
// //                 color: Color(0xFFEAF5F3),
// //                 shape: BoxShape.circle,
// //               ),
// //               child: Icon(
// //                 icon,
// //                 color: primaryColor,
// //                 size: 40,
// //               ),
// //             ),
// //             const SizedBox(height: 18),
// //             Text(
// //               title,
// //               textAlign: TextAlign.center,
// //               style: const TextStyle(
// //                 color: darkColor,
// //                 fontSize: 18,
// //                 fontWeight: FontWeight.bold,
// //               ),
// //             ),
// //             const SizedBox(height: 8),
// //             Text(
// //               message,
// //               textAlign: TextAlign.center,
// //               style: const TextStyle(
// //                 color: secondaryTextColor,
// //                 fontSize: 13,
// //                 height: 1.5,
// //               ),
// //             ),
// //             if (onRetry != null) ...[
// //               const SizedBox(height: 18),
// //               ElevatedButton.icon(
// //                 onPressed: onRetry,
// //                 icon: const Icon(Icons.refresh),
// //                 label: const Text('Try Again'),
// //                 style: ElevatedButton.styleFrom(
// //                   backgroundColor: primaryColor,
// //                   foregroundColor: Colors.white,
// //                 ),
// //               ),
// //             ],
// //           ],
// //         ),
// //       ),
// //     );
// //   }

// //   // ============================================================
// //   // CATALOG BODY
// //   // ============================================================

// //   Widget buildCatalogBody() {
// //     if (isLoading) {
// //       return const Center(
// //         child: CircularProgressIndicator(
// //           color: primaryColor,
// //         ),
// //       );
// //     }

// //     if (searchError.isNotEmpty && catalogCourses.isEmpty) {
// //       return buildEmptyState(
// //         icon: Icons.cloud_off_outlined,
// //         title: 'Unable to load catalog',
// //         message: searchError,
// //         onRetry: () => fetchCatalog(
// //           search: searchController.text,
// //         ),
// //       );
// //     }

// //     if (catalogCourses.isEmpty) {
// //       return buildEmptyState(
// //         icon: Icons.search_off_rounded,
// //         title: searchController.text.trim().isEmpty
// //             ? 'No available courses'
// //             : 'No matching courses found',
// //         message: searchController.text.trim().isEmpty
// //             ? 'All available courses have already been added, or no courses are available.'
// //             : 'Try another course name or course code.',
// //         onRetry: clearSearch,
// //       );
// //     }

// //     return RefreshIndicator(
// //       color: primaryColor,
// //       onRefresh: () => fetchCatalog(
// //         search: searchController.text,
// //       ),
// //       child: ListView.builder(
// //         keyboardDismissBehavior:
// //             ScrollViewKeyboardDismissBehavior.onDrag,
// //         physics: const AlwaysScrollableScrollPhysics(),
// //         padding: const EdgeInsets.fromLTRB(21, 18, 21, 25),
// //         itemCount: catalogCourses.length,
// //         itemBuilder: (context, index) {
// //           return buildCatalogCard(catalogCourses[index]);
// //         },
// //       ),
// //     );
// //   }

// //   // ============================================================
// //   // MY COURSES BODY
// //   // ============================================================

// //   Widget buildMyCoursesBody() {
// //     if (isMyCoursesLoading) {
// //       return const Center(
// //         child: CircularProgressIndicator(
// //           color: primaryColor,
// //         ),
// //       );
// //     }

// //     if (myCoursesError.isNotEmpty && myCourses.isEmpty) {
// //       return buildEmptyState(
// //         icon: Icons.cloud_off_outlined,
// //         title: 'Unable to load courses',
// //         message: myCoursesError,
// //         onRetry: () => fetchMyCourses(),
// //       );
// //     }

// //     if (myCourses.isEmpty) {
// //       return buildEmptyState(
// //         icon: Icons.menu_book_outlined,
// //         title: 'No enrolled courses',
// //         message: 'Add a course from the Course Catalog to get started.',
// //         onRetry: () {
// //           setState(() {
// //             isMyCoursesView = false;
// //           });
// //         },
// //       );
// //     }

// //     return RefreshIndicator(
// //       color: primaryColor,
// //       onRefresh: fetchMyCourses,
// //       child: ListView.builder(
// //         physics: const AlwaysScrollableScrollPhysics(),
// //         padding: const EdgeInsets.fromLTRB(21, 18, 21, 25),
// //         itemCount: myCourses.length,
// //         itemBuilder: (context, index) {
// //           return buildMyCourseCard(myCourses[index]);
// //         },
// //       ),
// //     );
// //   }

// //   // ============================================================
// //   // MAIN BUILD
// //   // ============================================================

// //   @override
// //   Widget build(BuildContext context) {
// //     return Scaffold(
// //       key: scaffoldKey,
// //       backgroundColor: pageColor,
// //       drawer: const StudentDrawer(),
// //       appBar: buildAppBar(),
// //       body: Column(
// //         crossAxisAlignment: CrossAxisAlignment.start,
// //         children: [
// //           Container(
// //             width: double.infinity,
// //             color: Colors.white,
// //             child: Column(
// //               crossAxisAlignment: CrossAxisAlignment.start,
// //               children: [
// //                 buildPageHeader(),

// //                 if (!isMyCoursesView) ...[
// //                   buildSearchBar(),
// //                   const SizedBox(height: 18),
// //                 ] else
// //                   const SizedBox(height: 5),
// //               ],
// //             ),
// //           ),

// //           // COURSE COUNT
// //           Padding(
// //             padding: const EdgeInsets.fromLTRB(21, 17, 21, 0),
// //             child: Row(
// //               mainAxisAlignment: MainAxisAlignment.spaceBetween,
// //               children: [
// //                 Text(
// //                   isMyCoursesView
// //                       ? 'Your Enrollments'
// //                       : 'Available Courses',
// //                   style: const TextStyle(
// //                     fontWeight: FontWeight.w800,
// //                     color: darkColor,
// //                     fontSize: 16,
// //                   ),
// //                 ),
// //                 Text(
// //                   isMyCoursesView
// //                       ? '${myCourses.length} courses'
// //                       : '${catalogCourses.length} found',
// //                   style: const TextStyle(
// //                     color: primaryColor,
// //                     fontSize: 12,
// //                     fontWeight: FontWeight.w700,
// //                   ),
// //                 ),
// //               ],
// //             ),
// //           ),

// //           Expanded(
// //             child: isMyCoursesView
// //                 ? buildMyCoursesBody()
// //                 : buildCatalogBody(),
// //           ),
// //         ],
// //       ),

// //       bottomNavigationBar: BottomNavigationBar(
// //         currentIndex: selectedIndex,
// //         type: BottomNavigationBarType.fixed,
// //         backgroundColor: Colors.white,
// //         elevation: 10,
// //         selectedItemColor: primaryColor,
// //         unselectedItemColor: const Color(0xFF94A3B8),
// //         selectedLabelStyle: const TextStyle(
// //           fontSize: 11,
// //           fontWeight: FontWeight.w700,
// //         ),
// //         unselectedLabelStyle: const TextStyle(
// //           fontSize: 11,
// //           fontWeight: FontWeight.w500,
// //         ),
// //         onTap: onTapBottom,
// //         items: const [
// //           BottomNavigationBarItem(
// //             icon: Icon(Icons.calendar_month_outlined),
// //             activeIcon: Icon(Icons.calendar_month),
// //             label: 'Schedule',
// //           ),
// //           BottomNavigationBarItem(
// //             icon: Icon(Icons.add_box_outlined),
// //             activeIcon: Icon(Icons.add_box),
// //             label: 'Add Courses',
// //           ),
// //           BottomNavigationBarItem(
// //             icon: Icon(Icons.menu_book_outlined),
// //             activeIcon: Icon(Icons.menu_book),
// //             label: 'My Courses',
// //           ),
// //           BottomNavigationBarItem(
// //             icon: Icon(Icons.school_outlined),
// //             activeIcon: Icon(Icons.school),
// //             label: 'Classes',
// //           ),
// //         ],
// //       ),
// //     );
// //   }
// // }

// // // ============================================================
// // // STUDENT COURSE CONTENT SCREEN
// // //
// // // GET /api/Student/my-course-content/{courseId}
// // // ============================================================

// // class StudentCourseContentScreen extends StatefulWidget {
// //   final int courseId;
// //   final String courseName;

// //   const StudentCourseContentScreen({
// //     super.key,
// //     required this.courseId,
// //     required this.courseName,
// //   });

// //   @override
// //   State<StudentCourseContentScreen> createState() =>
// //       _StudentCourseContentScreenState();
// // }

// // class _StudentCourseContentScreenState
// //     extends State<StudentCourseContentScreen> {
// //   bool isLoading = true;
// //   String errorMessage = '';

// //   List<dynamic> courseContents = [];

// //   @override
// //   void initState() {
// //     super.initState();
// //     fetchCourseContent();
// //   }

// //   @override
// //   void dispose() {
// //     super.dispose();
// //   }

// //   // ============================================================
// //   // GET COURSE CONTENT API
// //   // ============================================================

// //   Future<void> fetchCourseContent() async {
// //     if (!mounted) return;

// //     setState(() {
// //       isLoading = true;
// //       errorMessage = '';
// //     });

// //     try {
// //       final response = await ApiClient.get(
// //         '/api/Student/my-course-content/${widget.courseId}',
// //       );

// //       final data = await ApiClient.decodeJson(response);

// //       if (!mounted) return;

// //       if (response.statusCode == 200) {
// //         setState(() {
// //           courseContents =
// //               data is Map && data['data'] is List
// //                   ? data['data']
// //                   : [];
// //           isLoading = false;
// //         });
// //       } else {
// //         setState(() {
// //           isLoading = false;
// //           errorMessage = data is Map
// //               ? (data['message']?.toString() ??
// //                   'Unable to load course content.')
// //               : 'Unable to load course content.';
// //         });
// //       }
// //     } catch (e) {
// //       if (!mounted) return;

// //       setState(() {
// //         isLoading = false;
// //         errorMessage = 'Error loading content: $e';
// //       });
// //     }
// //   }

// //   // ============================================================
// //   // FILE URL
// //   // ============================================================

// //   String getFileUrl(String path) {
// //     String cleanPath = path.trim();

// //     if (cleanPath.isEmpty) return '';

// //     if (cleanPath.startsWith('http://') ||
// //         cleanPath.startsWith('https://')) {
// //       return cleanPath;
// //     }

// //     String base = apiBaseUrl.trim();

// //     while (base.endsWith('/')) {
// //       base = base.substring(0, base.length - 1);
// //     }

// //     if (base.toLowerCase().endsWith('/api')) {
// //       base = base.substring(0, base.length - 4);
// //     }

// //     if (!cleanPath.startsWith('/')) {
// //       cleanPath = '/$cleanPath';
// //     }

// //     return '$base$cleanPath';
// //   }

// //   // ============================================================
// //   // FILE HELPERS
// //   // ============================================================

// //   bool isImageFile(String name) {
// //     final lower = name.toLowerCase();

// //     return lower.endsWith('.jpg') ||
// //         lower.endsWith('.jpeg') ||
// //         lower.endsWith('.png');
// //   }

// //   IconData fileIcon(String name) {
// //     final lower = name.toLowerCase();

// //     if (lower.endsWith('.pdf')) {
// //       return Icons.picture_as_pdf_rounded;
// //     }

// //     if (lower.endsWith('.doc') || lower.endsWith('.docx')) {
// //       return Icons.description_rounded;
// //     }

// //     if (isImageFile(lower)) {
// //       return Icons.image_rounded;
// //     }

// //     return Icons.insert_drive_file_rounded;
// //   }

// //   String formatDate(dynamic value) {
// //     if (value == null) return '';

// //     try {
// //       final date = DateTime.parse(value.toString()).toLocal();

// //       return '${date.day.toString().padLeft(2, '0')}/'
// //           '${date.month.toString().padLeft(2, '0')}/'
// //           '${date.year}';
// //     } catch (_) {
// //       return value.toString();
// //     }
// //   }

// //   void showMessage(String message, {bool error = false}) {
// //     if (!mounted) return;

// //     ScaffoldMessenger.of(context)
// //       ..hideCurrentSnackBar()
// //       ..showSnackBar(
// //         SnackBar(
// //           content: Text(message),
// //           backgroundColor:
// //               error ? Colors.red.shade700 : primaryColor,
// //           behavior: SnackBarBehavior.floating,
// //         ),
// //       );
// //   }

// //   // ============================================================
// //   // OPEN DOCUMENT
// //   // ============================================================

// //   Future<void> openFile(String url) async {
// //     if (url.isEmpty) {
// //       showMessage('File URL is not available.', error: true);
// //       return;
// //     }

// //     try {
// //       final uri = Uri.parse(url);

// //       final success = await launchUrl(
// //         uri,
// //         mode: LaunchMode.externalApplication,
// //       );

// //       if (!success && mounted) {
// //         showMessage('Unable to open file.', error: true);
// //       }
// //     } catch (e) {
// //       if (mounted) {
// //         showMessage('Unable to open file: $e', error: true);
// //       }
// //     }
// //   }

// //   // ============================================================
// //   // IMAGE PREVIEW
// //   // ============================================================

// //   Widget buildImage(String url) {
// //     return ClipRRect(
// //       borderRadius: BorderRadius.circular(13),
// //       child: Container(
// //         constraints: const BoxConstraints(
// //           maxHeight: 350,
// //           minHeight: 150,
// //         ),
// //         width: double.infinity,
// //         color: pageColor,
// //         child: Image.network(
// //           url,
// //           fit: BoxFit.contain,
// //           loadingBuilder: (context, child, progress) {
// //             if (progress == null) return child;

// //             return const SizedBox(
// //               height: 200,
// //               child: Center(
// //                 child: CircularProgressIndicator(
// //                   color: primaryColor,
// //                 ),
// //               ),
// //             );
// //           },
// //           errorBuilder: (_, __, ___) {
// //             return const SizedBox(
// //               height: 180,
// //               child: Center(
// //                 child: Column(
// //                   mainAxisSize: MainAxisSize.min,
// //                   children: [
// //                     Icon(
// //                       Icons.broken_image_outlined,
// //                       size: 45,
// //                       color: Colors.grey,
// //                     ),
// //                     SizedBox(height: 8),
// //                     Text('Unable to load image'),
// //                   ],
// //                 ),
// //               ),
// //             );
// //           },
// //         ),
// //       ),
// //     );
// //   }

// //   // ============================================================
// //   // DOCUMENT CARD
// //   // ============================================================

// //   Widget buildDocument(String name, String url) {
// //     return Container(
// //       padding: const EdgeInsets.all(13),
// //       decoration: BoxDecoration(
// //         color: pageColor,
// //         borderRadius: BorderRadius.circular(13),
// //         border: Border.all(color: borderColor),
// //       ),
// //       child: Row(
// //         children: [
// //           Container(
// //             height: 49,
// //             width: 49,
// //             decoration: BoxDecoration(
// //               color: const Color(0xFFEAF5F3),
// //               borderRadius: BorderRadius.circular(12),
// //             ),
// //             child: Icon(
// //               fileIcon(name),
// //               color: primaryColor,
// //               size: 26,
// //             ),
// //           ),
// //           const SizedBox(width: 12),
// //           Expanded(
// //             child: Text(
// //               name,
// //               maxLines: 2,
// //               overflow: TextOverflow.ellipsis,
// //               style: const TextStyle(
// //                 fontWeight: FontWeight.w600,
// //                 fontSize: 13,
// //                 color: darkColor,
// //               ),
// //             ),
// //           ),
// //           const SizedBox(width: 8),
// //           ElevatedButton(
// //             onPressed: () => openFile(url),
// //             style: ElevatedButton.styleFrom(
// //               backgroundColor: primaryColor,
// //               foregroundColor: Colors.white,
// //               elevation: 0,
// //               padding: const EdgeInsets.symmetric(
// //                 horizontal: 12,
// //                 vertical: 10,
// //               ),
// //               shape: RoundedRectangleBorder(
// //                 borderRadius: BorderRadius.circular(10),
// //               ),
// //             ),
// //             child: const Text('Open'),
// //           ),
// //         ],
// //       ),
// //     );
// //   }

// //   // ============================================================
// //   // CONTENT CARD
// //   // ============================================================

// //   Widget buildContentCard(Map<String, dynamic> content) {
// //     final title =
// //         (content['title'] ?? 'Course Content').toString();

// //     final description =
// //         (content['description'] ?? '').toString();

// //     final fileName =
// //         (content['file_name'] ?? '').toString();

// //     final filePath =
// //         (content['file_path'] ?? '').toString();

// //     final uploadedDate = content['uploaded_date'];

// //     final fileUrl = getFileUrl(filePath);

// //     final displayName = fileName.trim().isNotEmpty
// //         ? fileName
// //         : (filePath.isNotEmpty
// //             ? filePath.split('/').last
// //             : 'Course Content');

// //     return Container(
// //       margin: const EdgeInsets.only(bottom: 16),
// //       padding: const EdgeInsets.all(16),
// //       decoration: BoxDecoration(
// //         color: Colors.white,
// //         borderRadius: BorderRadius.circular(18),
// //         border: Border.all(color: borderColor),
// //         boxShadow: [
// //           BoxShadow(
// //             color: Colors.black.withOpacity(0.025),
// //             blurRadius: 10,
// //             offset: const Offset(0, 3),
// //           ),
// //         ],
// //       ),
// //       child: Column(
// //         crossAxisAlignment: CrossAxisAlignment.start,
// //         children: [
// //           Row(
// //             children: [
// //               Container(
// //                 height: 46,
// //                 width: 46,
// //                 decoration: BoxDecoration(
// //                   color: const Color(0xFFEAF5F3),
// //                   borderRadius: BorderRadius.circular(12),
// //                 ),
// //                 child: const Icon(
// //                   Icons.menu_book_rounded,
// //                   color: primaryColor,
// //                 ),
// //               ),
// //               const SizedBox(width: 12),
// //               Expanded(
// //                 child: Column(
// //                   crossAxisAlignment: CrossAxisAlignment.start,
// //                   children: [
// //                     Text(
// //                       title,
// //                       style: const TextStyle(
// //                         fontSize: 15,
// //                         fontWeight: FontWeight.w800,
// //                         color: darkColor,
// //                       ),
// //                     ),
// //                     if (uploadedDate != null) ...[
// //                       const SizedBox(height: 5),
// //                       Text(
// //                         'Uploaded: ${formatDate(uploadedDate)}',
// //                         style: const TextStyle(
// //                           fontSize: 11,
// //                           color: secondaryTextColor,
// //                         ),
// //                       ),
// //                     ],
// //                   ],
// //                 ),
// //               ),
// //             ],
// //           ),

// //           if (description.trim().isNotEmpty) ...[
// //             const SizedBox(height: 16),
// //             const Text(
// //               'Description',
// //               style: TextStyle(
// //                 fontSize: 13,
// //                 fontWeight: FontWeight.bold,
// //                 color: darkColor,
// //               ),
// //             ),
// //             const SizedBox(height: 6),
// //             Text(
// //               description,
// //               style: const TextStyle(
// //                 fontSize: 13,
// //                 height: 1.5,
// //                 color: secondaryTextColor,
// //               ),
// //             ),
// //           ],

// //           if (fileUrl.isNotEmpty) ...[
// //             const SizedBox(height: 16),
// //             if (isImageFile(displayName))
// //               buildImage(fileUrl)
// //             else
// //               buildDocument(displayName, fileUrl),
// //           ] else ...[
// //             const SizedBox(height: 12),
// //             const Text(
// //               'No file available.',
// //               style: TextStyle(
// //                 color: secondaryTextColor,
// //                 fontSize: 12,
// //               ),
// //             ),
// //           ],
// //         ],
// //       ),
// //     );
// //   }

// //   // ============================================================
// //   // COURSE CONTENT SCREEN BUILD
// //   // ============================================================

// //   @override
// //   Widget build(BuildContext context) {
// //     return Scaffold(
// //       backgroundColor: pageColor,
// //       appBar: AppBar(
// //         backgroundColor: Colors.white,
// //         elevation: 0,
// //         scrolledUnderElevation: 0,
// //         iconTheme: const IconThemeData(color: darkColor),
// //         title: Text(
// //           widget.courseName,
// //           maxLines: 1,
// //           overflow: TextOverflow.ellipsis,
// //           style: const TextStyle(
// //             color: darkColor,
// //             fontSize: 17,
// //             fontWeight: FontWeight.bold,
// //           ),
// //         ),
// //         actions: [
// //           IconButton(
// //             onPressed: fetchCourseContent,
// //             tooltip: 'Refresh',
// //             icon: const Icon(
// //               Icons.refresh,
// //               color: primaryColor,
// //             ),
// //           ),
// //         ],
// //       ),
// //       body: Column(
// //         crossAxisAlignment: CrossAxisAlignment.start,
// //         children: [
// //           Container(
// //             width: double.infinity,
// //             color: Colors.white,
// //             padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
// //             child: Column(
// //               crossAxisAlignment: CrossAxisAlignment.start,
// //               children: [
// //                 const Text(
// //                   'Course Materials',
// //                   style: TextStyle(
// //                     color: darkColor,
// //                     fontSize: 22,
// //                     fontWeight: FontWeight.w800,
// //                   ),
// //                 ),
// //                 const SizedBox(height: 5),
// //                 const Text(
// //                   'View your uploaded notes and learning materials.',
// //                   style: TextStyle(
// //                     color: secondaryTextColor,
// //                     fontSize: 13,
// //                   ),
// //                 ),
// //                 const SizedBox(height: 12),
// //                 Text(
// //                   '${courseContents.length} materials',
// //                   style: const TextStyle(
// //                     color: primaryColor,
// //                     fontSize: 12,
// //                     fontWeight: FontWeight.bold,
// //                   ),
// //                 ),
// //               ],
// //             ),
// //           ),
// //           Expanded(
// //             child: RefreshIndicator(
// //               color: primaryColor,
// //               onRefresh: fetchCourseContent,
// //               child: isLoading
// //                   ? ListView(
// //                       physics:
// //                           const AlwaysScrollableScrollPhysics(),
// //                       children: const [
// //                         SizedBox(
// //                           height: 300,
// //                           child: Center(
// //                             child: CircularProgressIndicator(
// //                               color: primaryColor,
// //                             ),
// //                           ),
// //                         ),
// //                       ],
// //                     )
// //                   : errorMessage.isNotEmpty
// //                       ? ListView(
// //                           physics:
// //                               const AlwaysScrollableScrollPhysics(),
// //                           children: [
// //                             SizedBox(
// //                               height: 350,
// //                               child: Center(
// //                                 child: Padding(
// //                                   padding: const EdgeInsets.all(25),
// //                                   child: Column(
// //                                     mainAxisSize: MainAxisSize.min,
// //                                     children: [
// //                                       const Icon(
// //                                         Icons.cloud_off_outlined,
// //                                         size: 48,
// //                                         color: Colors.grey,
// //                                       ),
// //                                       const SizedBox(height: 15),
// //                                       Text(
// //                                         errorMessage,
// //                                         textAlign: TextAlign.center,
// //                                         style: const TextStyle(
// //                                           color: secondaryTextColor,
// //                                         ),
// //                                       ),
// //                                       const SizedBox(height: 15),
// //                                       ElevatedButton(
// //                                         onPressed: fetchCourseContent,
// //                                         style: ElevatedButton.styleFrom(
// //                                           backgroundColor: primaryColor,
// //                                           foregroundColor: Colors.white,
// //                                         ),
// //                                         child: const Text('Try Again'),
// //                                       ),
// //                                     ],
// //                                   ),
// //                                 ),
// //                               ),
// //                             ),
// //                           ],
// //                         )
// //                       : courseContents.isEmpty
// //                           ? ListView(
// //                               physics:
// //                                   const AlwaysScrollableScrollPhysics(),
// //                               children: [
// //                                 SizedBox(
// //                                   height: 350,
// //                                   child: Center(
// //                                     child: Column(
// //                                       mainAxisSize: MainAxisSize.min,
// //                                       children: [
// //                                         Container(
// //                                           height: 85,
// //                                           width: 85,
// //                                           decoration: const BoxDecoration(
// //                                             color: Color(0xFFEAF5F3),
// //                                             shape: BoxShape.circle,
// //                                           ),
// //                                           child: const Icon(
// //                                             Icons.folder_open_outlined,
// //                                             color: primaryColor,
// //                                             size: 42,
// //                                           ),
// //                                         ),
// //                                         const SizedBox(height: 17),
// //                                         const Text(
// //                                           'No Course Content',
// //                                           style: TextStyle(
// //                                             color: darkColor,
// //                                             fontSize: 18,
// //                                             fontWeight: FontWeight.bold,
// //                                           ),
// //                                         ),
// //                                         const SizedBox(height: 7),
// //                                         const Text(
// //                                           'No content has been uploaded\nfor this course yet.',
// //                                           textAlign: TextAlign.center,
// //                                           style: TextStyle(
// //                                             color: secondaryTextColor,
// //                                             height: 1.5,
// //                                           ),
// //                                         ),
// //                                       ],
// //                                     ),
// //                                   ),
// //                                 ),
// //                               ],
// //                             )
// //                           : ListView.builder(
// //                               physics:
// //                                   const AlwaysScrollableScrollPhysics(),
// //                               padding: const EdgeInsets.all(20),
// //                               itemCount: courseContents.length,
// //                               itemBuilder: (context, index) {
// //                                 final item = courseContents[index];

// //                                 if (item is! Map) {
// //                                   return const SizedBox.shrink();
// //                                 }

// //                                 return buildContentCard(
// //                                   Map<String, dynamic>.from(item),
// //                                 );
// //                               },
// //                             ),
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //   }
// // }