
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:house_of_tutor/TutorDrawer.dart';
import 'package:house_of_tutor/TutorStudentRequest.dart';
import 'package:house_of_tutor/TutorTodayClasses.dart';
import 'package:house_of_tutor/TutorAddSubject.dart';
import 'package:house_of_tutor/TutorNotification.dart';
import 'package:house_of_tutor/services/api_client.dart';

class TutorHome extends StatefulWidget {
  const TutorHome({super.key});

  @override
  State<TutorHome> createState() => _TutorHomeState();
}

class _TutorHomeState extends State<TutorHome> {
  final List<String> days = [
    "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"
  ];

  // MUST match the StudentHome slot labels character-for-character.
  // The backend compares a tutor's Schedule.Time against the
  // student's Student_Schedule.Time as normalized strings
  // (lowercase, spaces removed), so "8-9 AM" and "8:00-9:00 am"
  // never match and the tutor is filtered out of
  // search-by-time-location-visiting-tutor with 0 common slots.
  final List<String> times = [
    "8:00-9:00 am",
    "9:00-10:00 am",
    "10:00-11:00 am",
    "11:00-12:00 pm",
    "12:00-1:00 pm",
    "1:00-2:00 pm",
    "2:00-3:00 pm",
    "3:00-4:00 pm",
    "4:00-5:00 pm",
    "5:00-6:00 pm",
    "6:00-7:00 pm",
    "7:00-8:00 pm",
    "8:00-9:00 pm",
    "9:00-10:00 pm",
  ];

  Set<String> selectedKeys = {};
  Map<String, dynamic> scheduleData = {};

  bool isLoading = false;
  bool isSaving = false;

  int selectedIndex = 0;

  static const Color primaryColor = Color(0xFF00897B);
  static const Color pageColor = Color(0xFFF4F7F8);
  static const Color bookedColor = Color(0xFFE05252);
  static const Color rescheduledColor = Color(0xFFE5A323);
  static const Color availableColor = Color(0xFF239B72);
  static const Color emptyColor = Color(0xFFEDF1F3);

  int get selectedCount => selectedKeys.length;

  @override
  void initState() {
    super.initState();
    loadSchedule();
  }

  // =====================================================
  // SLOT AVAILABILITY
  // =====================================================

  bool isSlotAvailable(String key) {
    final String status =
        scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";

    return status != "red" && status != "yellow";
  }

  // =====================================================
  // LOAD SCHEDULE
  // =====================================================

  Future<void> loadSchedule() async {
    if (!mounted) return;

    setState(() => isLoading = true);

    try {
      final response = await ApiClient.get("/api/Tutor/get-schedule");

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        final Set<String> loadedSelectedKeys = {};
        final Map<String, dynamic> loadedScheduleData = {};

        if (decoded is List) {
          for (final item in decoded) {
            if (item is! Map) continue;

            final String day = item["day"]?.toString().trim() ?? "";
            final String time = item["time"]?.toString().trim() ?? "";

            if (day.isEmpty || time.isEmpty) continue;

            final String key = "${day}_$time";

            final Map<String, dynamic> scheduleItem =
                Map<String, dynamic>.from(item);

            loadedScheduleData[key] = scheduleItem;

            final String status =
                scheduleItem["slot_status"]?.toString().toLowerCase() ?? "";

            if (status != "red" && status != "yellow") {
              loadedSelectedKeys.add(key);
            }
          }
        }

        if (!mounted) return;

        setState(() {
          selectedKeys = loadedSelectedKeys;
          scheduleData = loadedScheduleData;
        });
      } else {
        showMessage(
          "Unable to load schedule (${response.statusCode})",
          Colors.red,
        );
      }
    } catch (e) {
      showMessage("Error loading schedule: $e", Colors.red);
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // =====================================================
  // MESSAGE
  // =====================================================

  void showMessage(String message, Color color) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // =====================================================
  // INDIVIDUAL SLOT SELECTION
  // =====================================================

  void onSlotTap(String day, String time) {
    if (isSaving) return;

    final String key = "${day}_$time";

    final String status =
        scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";

    if (status == "red") {
      showMessage("This slot is already booked", bookedColor);
      return;
    }

    if (status == "yellow") {
      showMessage("This slot is currently rescheduled", rescheduledColor);
      return;
    }

    setState(() {
      if (selectedKeys.contains(key)) {
        selectedKeys.remove(key);
      } else {
        selectedKeys.add(key);
      }
    });
  }

  // =====================================================
  // SELECT / UNSELECT ALL SLOTS FOR A DAY
  // =====================================================

  void onDayTap(String day) {
    if (isSaving) return;

    final List<String> dayKeys = times
        .map((time) => "${day}_$time")
        .where(isSlotAvailable)
        .toList();

    if (dayKeys.isEmpty) {
      showMessage("No available slots for this day", Colors.orange);
      return;
    }

    final bool allSelected =
        dayKeys.every((key) => selectedKeys.contains(key));

    setState(() {
      if (allSelected) {
        selectedKeys.removeAll(dayKeys);
      } else {
        selectedKeys.addAll(dayKeys);
      }
    });
  }

  // =====================================================
  // SELECT / UNSELECT SAME TIME FOR ALL DAYS
  // =====================================================

  void onTimeTap(String time) {
    if (isSaving) return;

    final List<String> timeKeys = days
        .map((day) => "${day}_$time")
        .where(isSlotAvailable)
        .toList();

    if (timeKeys.isEmpty) {
      showMessage("No available slots for this time", Colors.orange);
      return;
    }

    final bool allSelected =
        timeKeys.every((key) => selectedKeys.contains(key));

    setState(() {
      if (allSelected) {
        selectedKeys.removeAll(timeKeys);
      } else {
        selectedKeys.addAll(timeKeys);
      }
    });
  }

  // =====================================================
  // DAY / TIME SELECTION CHECK
  // =====================================================

  bool isDayFullySelected(String day) {
    final availableKeys = times
        .map((time) => "${day}_$time")
        .where(isSlotAvailable)
        .toList();

    return availableKeys.isNotEmpty &&
        availableKeys.every(selectedKeys.contains);
  }

  bool isTimeFullySelected(String time) {
    final availableKeys = days
        .map((day) => "${day}_$time")
        .where(isSlotAvailable)
        .toList();

    return availableKeys.isNotEmpty &&
        availableKeys.every(selectedKeys.contains);
  }

  // =====================================================
  // SLOT COLOR
  // =====================================================

  Color getSlotColor(String day, String time) {
    final String key = "${day}_$time";

    final String status =
        scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";

    if (status == "red") return bookedColor;
    if (status == "yellow") return rescheduledColor;

    if (selectedKeys.contains(key)) return availableColor;

    return emptyColor;
  }

  // =====================================================
  // SLOT ICON
  // =====================================================

  Widget? getSlotIcon(String day, String time) {
    final String key = "${day}_$time";

    final String status =
        scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";

    if (status == "red") {
      return const Icon(Icons.lock_rounded,
          color: Colors.white, size: 12);
    }

    if (status == "yellow") {
      return const Icon(Icons.schedule_rounded,
          color: Colors.white, size: 13);
    }

    if (selectedKeys.contains(key)) {
      return const Icon(Icons.check_rounded,
          color: Colors.white, size: 14);
    }

    return null;
  }

  // =====================================================
  // SAVE SCHEDULE
  // =====================================================

  Future<void> saveSchedule() async {
    if (isSaving) return;

    final List<Map<String, String>> slots = [];

    for (final String key in selectedKeys) {
      final int separatorIndex = key.indexOf("_");

      if (separatorIndex == -1) continue;

      final String day = key.substring(0, separatorIndex);
      final String time = key.substring(separatorIndex + 1);

      if (day.isEmpty || time.isEmpty) continue;

      final String status =
          scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";

      if (status == "red" || status == "yellow") continue;

      slots.add({
        "day": day,
        "time": time,
      });
    }

    if (slots.isEmpty) {
      showMessage("Please select at least one available slot", Colors.orange);
      return;
    }

    final Map<String, dynamic> body = {
      "slots": slots,
    };

    setState(() => isSaving = true);

    try {
      final response = await ApiClient.post(
        "/api/Tutor/save-schedule",
        body,
      );

      if (response.statusCode == 200) {
        showMessage("Schedule saved successfully", Colors.green);
        await loadSchedule();
      } else {
        String message = "Failed to save schedule";

        try {
          if (response.body.isNotEmpty) {
            final decoded = jsonDecode(response.body);

            if (decoded is Map) {
              message = decoded["message"]?.toString() ??
                  decoded["error"]?.toString() ??
                  decoded["title"]?.toString() ??
                  message;
            } else if (decoded is String) {
              message = decoded;
            }
          }
        } catch (_) {
          if (response.body.isNotEmpty) {
            message = response.body;
          }
        }

        showMessage("$message (${response.statusCode})", Colors.red);
      }
    } catch (e) {
      showMessage("Error saving schedule: $e", Colors.red);
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  // =====================================================
  // CLEAR ALL
  // =====================================================

  void clearAll() {
    if (isSaving) return;

    setState(() => selectedKeys.clear());

    showMessage("Selected slots cleared", primaryColor);
  }

  // =====================================================
  // NAVIGATION
  // =====================================================

  void openNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TutorNotification()),
    );
  }

  void onItemTapped(int index) {
    if (index == 0) return;

    setState(() => selectedIndex = index);

    switch (index) {
      case 1:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const TutorStudentRequest(),
          ),
        ).then((_) {
          if (mounted) setState(() => selectedIndex = 0);
        });
        break;

      case 2:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const TutorTodayClasses(),
          ),
        ).then((_) {
          if (mounted) setState(() => selectedIndex = 0);
        });
        break;

      case 3:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const TutorAddSubject(),
          ),
        ).then((_) {
          if (mounted) setState(() => selectedIndex = 0);
        });
        break;
    }
  }

  // =====================================================
  // LOGO
  // =====================================================

  Widget buildLogo() {
    return Image.asset(
      "assets/images/logo.png",
      height: 34,
      width: 34,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          height: 34,
          width: 34,
          decoration: BoxDecoration(
            color: const Color(0xFFE0F2EF),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.school_rounded,
            color: primaryColor,
            size: 23,
          ),
        );
      },
    );
  }

  // =====================================================
  // LEGEND ITEM
  // =====================================================

  Widget legendItem(Color color, String label, {bool outlined = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: outlined
                ? Border.all(color: const Color(0xFFBAC5CA))
                : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Color(0xFF53616A),
          ),
        ),
      ],
    );
  }

  // =====================================================
  // INDIVIDUAL SLOT
  // =====================================================

  Widget buildSlot(String day, String time) {
    final String key = "${day}_$time";

    final String status =
        scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";

    final bool isBlocked = status == "red" || status == "yellow";

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: isSaving ? null : () => onSlotTap(day, time),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 130),
          margin: const EdgeInsets.symmetric(
            horizontal: 2,
            vertical: 2,
          ),
          decoration: BoxDecoration(
            color: getSlotColor(day, time),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: isBlocked
                  ? Colors.transparent
                  : selectedKeys.contains(key)
                      ? availableColor
                      : const Color(0xFFDCE4E7),
              width: 0.8,
            ),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: getSlotIcon(day, time) ??
                  const SizedBox(width: 5, height: 5),
            ),
          ),
        ),
      ),
    );
  }

  // =====================================================
  // BUILD SCHEDULE GRID - NO SCROLLING
  // =====================================================

  Widget buildScheduleGrid(double availableHeight) {
    const double headerHeight = 37;

    final double rowHeight =
        ((availableHeight - headerHeight) / times.length)
            .clamp(20.0, 60.0);

    return Column(
      children: [
        // DAY HEADER
        SizedBox(
          height: headerHeight,
          child: Row(
            children: [
              SizedBox(
                width: 76,
                child: Container(
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF0F6F5),
                    border: Border(
                      right: BorderSide(color: Color(0xFFE0E8E8)),
                      bottom: BorderSide(color: Color(0xFFE0E8E8)),
                    ),
                  ),
                  child: const Text(
                    "TIME",
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                      color: Color(0xFF53616A),
                    ),
                  ),
                ),
              ),
              ...days.map((day) {
                final bool selected = isDayFullySelected(day);

                return Expanded(
                  child: GestureDetector(
                    onTap: isSaving ? null : () => onDayTap(day),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: selected
                            ? primaryColor
                            : const Color(0xFFE7F2F0),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              day,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: selected
                                    ? Colors.white
                                    : const Color(0xFF176B61),
                              ),
                            ),
                            if (selected)
                              const Icon(
                                Icons.check,
                                size: 10,
                                color: Colors.white,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),

        // TIME SLOT ROWS
        ...times.map((time) {
          final bool selected = isTimeFullySelected(time);

          return SizedBox(
            height: rowHeight,
            child: Row(
              children: [
                // TIME COLUMN
                SizedBox(
                  width: 76,
                  child: GestureDetector(
                    onTap: isSaving ? null : () => onTimeTap(time),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFFDDF1ED)
                            : const Color(0xFFF9FBFB),
                        border: const Border(
                          right: BorderSide(color: Color(0xFFE0E8E8)),
                          bottom: BorderSide(color: Color(0xFFE8EEEE)),
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          time,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: selected
                                ? primaryColor
                                : const Color(0xFF53616A),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // SEVEN DAY CELLS
                ...days.map((day) => buildSlot(day, time)),
              ],
            ),
          );
        }),
      ],
    );
  }

  // =====================================================
  // MAIN UI
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageColor,

      // APP BAR
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        toolbarHeight: 56,

        leading: Builder(
          builder: (context) {
            return IconButton(
              icon: const Icon(
                Icons.menu_rounded,
                color: Color(0xFF263238),
              ),
              onPressed: () => Scaffold.of(context).openDrawer(),
            );
          },
        ),

        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            buildLogo(),
            const SizedBox(width: 8),
            const Text(
              "House of Tutor",
              style: TextStyle(
                color: Color(0xFF263238),
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),

        actions: [
          IconButton(
            tooltip: "Notifications",
            onPressed: openNotifications,
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: Color(0xFF263238),
              size: 25,
            ),
          ),
        ],
      ),

      drawer: const TutorDrawer(),

      // BODY
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, screenConstraints) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: [
                  // =====================================
                  // TITLE SECTION
                  // =====================================

                  Padding(
                    padding: const EdgeInsets.only(
                      top: 9,
                      bottom: 9,
                      left: 3,
                      right: 3,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "My Availability",
                                style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF202B33),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                "Manage your weekly teaching hours",
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.blueGrey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // SELECTED COUNT
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2F2EF),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFFCDE7E1),
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                "$selectedCount",
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                  color: primaryColor,
                                ),
                              ),
                              const Text(
                                "Selected",
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: primaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // =====================================
                  // LEGEND
                  // =====================================

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFE3E9EC),
                      ),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        legendItem(availableColor, "Available"),
                        legendItem(bookedColor, "Booked"),
                        legendItem(rescheduledColor, "Rescheduled"),
                        legendItem(
                          emptyColor,
                          "Not selected",
                          outlined: true,
                        ),
                      ],
                    ),
                  ),

                  // =====================================
                  // INSTRUCTION
                  // =====================================

                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 2,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.touch_app_rounded,
                          color: primaryColor,
                          size: 15,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            "Tap a day or time to select multiple slots. Tap a cell to select individually.",
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.blueGrey.shade700,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // =====================================
                  // SCHEDULE GRID
                  // =====================================

                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFE1E8EB),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.035),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: isLoading
                            ? const Center(
                                child: CircularProgressIndicator(
                                  color: primaryColor,
                                ),
                              )
                            : LayoutBuilder(
                                builder: (context, constraints) {
                                  return buildScheduleGrid(
                                    constraints.maxHeight,
                                  );
                                },
                              ),
                      ),
                    ),
                  ),

                  // =====================================
                  // SAVE / CLEAR BUTTONS
                  // =====================================

                  Padding(
                    padding: const EdgeInsets.only(
                      top: 9,
                      bottom: 9,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: 45,
                            child: ElevatedButton(
                              onPressed: isSaving ? null : saveSchedule,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                disabledBackgroundColor:
                                    Colors.grey.shade400,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: isSaving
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
                                          Icons.save_rounded,
                                          size: 18,
                                        ),
                                        SizedBox(width: 7),
                                        Text(
                                          "Save Schedule",
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 9),

                        Expanded(
                          child: SizedBox(
                            height: 45,
                            child: OutlinedButton(
                              onPressed: isSaving ? null : clearAll,
                              style: OutlinedButton.styleFrom(
                                foregroundColor:
                                    const Color(0xFF52616A),
                                side: const BorderSide(
                                  color: Color(0xFFD6DEE2),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                "Clear All",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),

      // =============================================
      // BOTTOM NAVIGATION
      // =============================================

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        onTap: onItemTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        elevation: 10,
        selectedItemColor: primaryColor,
        unselectedItemColor: Colors.blueGrey.shade400,
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 10,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month_rounded),
            label: "Schedule",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline_rounded),
            label: "Request",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.school_outlined),
            label: "Today",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline_rounded),
            label: "Subject",
          ),
        ],
      ),
    );
  }
}










































// import 'dart:convert';

// import 'package:flutter/material.dart';
// import 'package:house_of_tutor/TutorDrawer.dart';
// import 'package:house_of_tutor/TutorStudentRequest.dart';
// import 'package:house_of_tutor/TutorTodayClasses.dart';
// import 'package:house_of_tutor/TutorAddSubject.dart';
// import 'package:house_of_tutor/TutorNotification.dart';
// import 'package:house_of_tutor/services/api_client.dart';

// class TutorHome extends StatefulWidget {
//   const TutorHome({super.key});

//   @override
//   State<TutorHome> createState() => _TutorHomeState();
// }

// class _TutorHomeState extends State<TutorHome> {
//   final List<String> days = [
//     "Mon",
//     "Tue",
//     "Wed",
//     "Thu",
//     "Fri",
//     "Sat",
//     "Sun",
//   ];

//   final List<String> times = [
//     "8:00-9:00 am",
//     "9:00-10:00 am",
//     "10:00-11:00 am",
//     "11:00-12:00 pm",
//     "12:00-1:00 pm",
//     "1:00-2:00 pm",
//     "2:00-3:00 pm",
//     "3:00-4:00 pm",
//     "4:00-5:00 pm",
//     "5:00-6:00 pm",
//     "6:00-7:00 pm",
//     "7:00-8:00 pm",
//     "8:00-9:00 pm",
//     "9:00-10:00 pm",
//   ];

//   Set<String> selectedKeys = {};

//   Map<String, dynamic> scheduleData = {};

//   bool isLoading = false;
//   bool isSaving = false;

//   int selectedIndex = 0;

//   static const Color primaryColor = Color(0xFF00897B);
//   static const Color pageColor = Color(0xFFF4F7F8);
//   static const Color bookedColor = Color(0xFFE05252);
//   static const Color rescheduledColor = Color(0xFFE5A323);
//   static const Color availableColor = Color(0xFF239B72);

//   int get selectedCount => selectedKeys.length;

//   @override
//   void initState() {
//     super.initState();
//     loadSchedule();
//   }

//   // =====================================================
//   // CHECK WHETHER SLOT IS AVAILABLE
//   // =====================================================

//   bool isSlotAvailable(String key) {
//     final String status =
//         scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";

//     return status != "red" && status != "yellow";
//   }

//   // =====================================================
//   // LOAD SCHEDULE
//   // =====================================================

//   Future<void> loadSchedule() async {
//     if (!mounted) return;

//     setState(() {
//       isLoading = true;
//     });

//     try {
//       final response = await ApiClient.get(
//         "/api/Tutor/get-schedule",
//       );

//       if (response.statusCode == 200) {
//         final decoded = jsonDecode(response.body);

//         final Set<String> loadedSelectedKeys = {};
//         final Map<String, dynamic> loadedScheduleData = {};

//         if (decoded is List) {
//           for (final item in decoded) {
//             if (item is! Map) continue;

//             final String day = item["day"]?.toString().trim() ?? "";
//             final String time = item["time"]?.toString().trim() ?? "";

//             if (day.isEmpty || time.isEmpty) {
//               continue;
//             }

//             final String key = "${day}_$time";

//             final Map<String, dynamic> scheduleItem =
//                 Map<String, dynamic>.from(item);

//             loadedScheduleData[key] = scheduleItem;

//             final String status =
//                 scheduleItem["slot_status"]?.toString().toLowerCase() ?? "";

//             // Booked / Rescheduled slots are NOT selected.
//             // Only available slots are selected.
//             if (status != "red" && status != "yellow") {
//               loadedSelectedKeys.add(key);
//             }
//           }
//         }

//         if (!mounted) return;

//         setState(() {
//           selectedKeys = loadedSelectedKeys;
//           scheduleData = loadedScheduleData;
//         });
//       } else {
//         if (!mounted) return;

//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(
//               "Unable to load schedule (${response.statusCode})",
//             ),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             "Error loading schedule: $e",
//           ),
//           backgroundColor: Colors.red,
//         ),
//       );
//     } finally {
//       if (mounted) {
//         setState(() {
//           isLoading = false;
//         });
//       }
//     }
//   }

//   // =====================================================
//   // INDIVIDUAL SLOT SELECTION
//   // =====================================================

//   void onSlotTap(String day, String time) {
//     if (isSaving) return;

//     final String key = "${day}_$time";

//     final String status =
//         scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";

//     // BOOKED
//     if (status == "red") {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             "This slot is already booked",
//           ),
//           backgroundColor: Colors.red,
//         ),
//       );
//       return;
//     }

//     // RESCHEDULED
//     if (status == "yellow") {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             "This slot is currently rescheduled",
//           ),
//           backgroundColor: Colors.amber,
//         ),
//       );
//       return;
//     }

//     // SELECT / UNSELECT INDIVIDUAL SLOT
//     setState(() {
//       if (selectedKeys.contains(key)) {
//         selectedKeys.remove(key);
//       } else {
//         selectedKeys.add(key);
//       }
//     });
//   }

//   // =====================================================
//   // SELECT / UNSELECT ALL SLOTS FOR A PARTICULAR DAY
//   // Example: Click Monday
//   // All available Monday slots become selected.
//   // =====================================================

//   void onDayTap(String day) {
//     if (isSaving) return;

//     // Get all available slots for selected day.
//     final List<String> dayKeys = times
//         .map((time) => "${day}_$time")
//         .where((key) => isSlotAvailable(key))
//         .toList();

//     if (dayKeys.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             "No available slots for this day",
//           ),
//           backgroundColor: Colors.orange,
//         ),
//       );
//       return;
//     }

//     // Check whether all available slots are selected.
//     final bool allSelected =
//         dayKeys.every((key) => selectedKeys.contains(key));

//     setState(() {
//       if (allSelected) {
//         // Unselect all available slots for this day.
//         selectedKeys.removeAll(dayKeys);
//       } else {
//         // Select all available slots for this day.
//         selectedKeys.addAll(dayKeys);
//       }
//     });
//   }

//   // =====================================================
//   // SELECT / UNSELECT SAME TIME FOR ALL DAYS
//   // Example: Click 2:00-3:00 pm
//   // All available slots for this time become selected.
//   // =====================================================

//   void onTimeTap(String time) {
//     if (isSaving) return;

//     // Get all available slots for selected time.
//     final List<String> timeKeys = days
//         .map((day) => "${day}_$time")
//         .where((key) => isSlotAvailable(key))
//         .toList();

//     if (timeKeys.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             "No available slots for this time",
//           ),
//           backgroundColor: Colors.orange,
//         ),
//       );
//       return;
//     }

//     // Check whether all available slots are selected.
//     final bool allSelected =
//         timeKeys.every((key) => selectedKeys.contains(key));

//     setState(() {
//       if (allSelected) {
//         // Unselect this time across all days.
//         selectedKeys.removeAll(timeKeys);
//       } else {
//         // Select this time across all days.
//         selectedKeys.addAll(timeKeys);
//       }
//     });
//   }

//   // =====================================================
//   // CHECK DAY HEADER SELECTION
//   // =====================================================

//   bool isDayFullySelected(String day) {
//     final List<String> availableKeys = times
//         .map((time) => "${day}_$time")
//         .where((key) => isSlotAvailable(key))
//         .toList();

//     return availableKeys.isNotEmpty &&
//         availableKeys.every(selectedKeys.contains);
//   }

//   // =====================================================
//   // CHECK TIME HEADER SELECTION
//   // =====================================================

//   bool isTimeFullySelected(String time) {
//     final List<String> availableKeys = days
//         .map((day) => "${day}_$time")
//         .where((key) => isSlotAvailable(key))
//         .toList();

//     return availableKeys.isNotEmpty &&
//         availableKeys.every(selectedKeys.contains);
//   }

//   // =====================================================
//   // SLOT COLOR
//   // =====================================================

//   Color getSlotColor(String day, String time) {
//     final String key = "${day}_$time";

//     final String status =
//         scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";

//     // Booked
//     if (status == "red") {
//       return bookedColor;
//     }

//     // Rescheduled
//     if (status == "yellow") {
//       return rescheduledColor;
//     }

//     // Available / selected
//     if (selectedKeys.contains(key)) {
//       return availableColor;
//     }

//     // Empty
//     return const Color(0xFFE9EEF0);
//   }

//   // =====================================================
//   // SLOT ICON
//   // =====================================================

//   Widget? getSlotIcon(String day, String time) {
//     final String key = "${day}_$time";

//     final String status =
//         scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";

//     if (status == "red") {
//       return const Icon(
//         Icons.lock_rounded,
//         color: Colors.white,
//         size: 14,
//       );
//     }

//     if (status == "yellow") {
//       return const Icon(
//         Icons.schedule_rounded,
//         color: Colors.white,
//         size: 15,
//       );
//     }

//     if (selectedKeys.contains(key)) {
//       return const Icon(
//         Icons.check_rounded,
//         color: Colors.white,
//         size: 16,
//       );
//     }

//     return null;
//   }

//   // =====================================================
//   // SAVE SCHEDULE
//   // =====================================================

//   Future<void> saveSchedule() async {
//     if (isSaving) return;

//     final List<Map<String, String>> slots = [];

//     for (final String key in selectedKeys) {
//       final int separatorIndex = key.indexOf("_");

//       if (separatorIndex == -1) {
//         continue;
//       }

//       final String day = key.substring(0, separatorIndex);
//       final String time = key.substring(separatorIndex + 1);

//       if (day.isEmpty || time.isEmpty) {
//         continue;
//       }

//       // Do not send booked / rescheduled slots.
//       final String status =
//           scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";

//       if (status == "red" || status == "yellow") {
//         continue;
//       }

//       slots.add({
//         "day": day,
//         "time": time,
//       });
//     }

//     // VALIDATION
//     if (slots.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             "Please select at least one available slot",
//           ),
//           backgroundColor: Colors.orange,
//         ),
//       );
//       return;
//     }

//     final Map<String, dynamic> body = {
//       "slots": slots,
//     };

//     setState(() {
//       isSaving = true;
//     });

//     try {
//       final response = await ApiClient.post(
//         "/api/Tutor/save-schedule",
//         body,
//       );

//       if (response.statusCode == 200) {
//         if (!mounted) return;

//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text(
//               "Schedule Saved Successfully",
//             ),
//             backgroundColor: Colors.green,
//           ),
//         );

//         await loadSchedule();
//       } else {
//         if (!mounted) return;

//         String message = "Failed to save schedule";

//         try {
//           if (response.body.isNotEmpty) {
//             final decoded = jsonDecode(response.body);

//             if (decoded is Map) {
//               if (decoded["message"] != null) {
//                 message = decoded["message"].toString();
//               } else if (decoded["error"] != null) {
//                 message = decoded["error"].toString();
//               } else if (decoded["title"] != null) {
//                 message = decoded["title"].toString();
//               }
//             } else if (decoded is String) {
//               message = decoded;
//             }
//           }
//         } catch (_) {
//           if (response.body.isNotEmpty) {
//             message = response.body;
//           }
//         }

//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(
//               "$message\nStatus: ${response.statusCode}",
//             ),
//             backgroundColor: Colors.red,
//             duration: const Duration(seconds: 4),
//           ),
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             "Error saving schedule: $e",
//           ),
//           backgroundColor: Colors.red,
//           duration: const Duration(seconds: 4),
//         ),
//       );
//     } finally {
//       if (mounted) {
//         setState(() {
//           isSaving = false;
//         });
//       }
//     }
//   }

//   // =====================================================
//   // CLEAR ALL
//   // =====================================================

//   void clearAll() {
//     if (isSaving) return;

//     setState(() {
//       selectedKeys.clear();
//     });

//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(
//         content: Text(
//           "Selected slots cleared",
//         ),
//         duration: Duration(seconds: 1),
//       ),
//     );
//   }

//   // =====================================================
//   // NOTIFICATIONS
//   // =====================================================

//   void openNotifications() {
//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (_) => TutorNotification(),
//       ),
//     );
//   }

//   // =====================================================
//   // BOTTOM NAVIGATION
//   // =====================================================

//   void onItemTapped(int index) {
//     setState(() {
//       selectedIndex = index;
//     });

//     switch (index) {
//       case 0:
//         // Schedule (Current Screen)
//         break;

//       case 1:
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => const TutorStudentRequest(),
//           ),
//         );
//         break;

//       case 2:
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => const TutorTodayClasses(),
//           ),
//         );
//         break;

//       case 3:
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => const TutorAddSubject(),
//           ),
//         );
//         break;
//     }
//   }

//   // =====================================================
//   // LOGO
//   // =====================================================

//   Widget buildLogo() {
//     return Image.asset(
//       "assets/images/logo.png",
//       height: 34,
//       width: 34,
//       fit: BoxFit.contain,
//       errorBuilder: (
//         context,
//         error,
//         stackTrace,
//       ) {
//         return Container(
//           height: 34,
//           width: 34,
//           decoration: BoxDecoration(
//             color: Colors.teal.shade50,
//             borderRadius: BorderRadius.circular(8),
//           ),
//           child: const Icon(
//             Icons.school,
//             color: Color(0xFF00695C),
//             size: 23,
//           ),
//         );
//       },
//     );
//   }

//   // =====================================================
//   // BUILD UI
//   // =====================================================

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: pageColor,

//       // =================================================
//       // APP BAR
//       // =================================================

//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         centerTitle: true,

//         // MENU
//         leading: Builder(
//           builder: (context) {
//             return IconButton(
//               icon: const Icon(
//                 Icons.menu,
//                 color: Colors.black87,
//               ),
//               onPressed: () {
//                 Scaffold.of(context).openDrawer();
//               },
//             );
//           },
//         ),

//         // LOGO + TITLE
//         title: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             buildLogo(),
//             const SizedBox(width: 8),
//             const Text(
//               "House of Tutor",
//               style: TextStyle(
//                 color: Colors.black87,
//                 fontSize: 18,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//           ],
//         ),

//         // NOTIFICATION
//         actions: [
//           IconButton(
//             tooltip: "Notifications",
//             icon: const Icon(
//               Icons.notifications_none,
//               color: Colors.black87,
//               size: 27,
//             ),
//             onPressed: openNotifications,
//           ),
//         ],
//       ),

//       drawer: const TutorDrawer(),

//       // =================================================
//       // BODY
//       // =================================================

//       body: SafeArea(
//         child: Column(
//           children: [
//             const SizedBox(height: 18),

//             // TITLE
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 18),
//               child: Row(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         const Text(
//                           "Manage Availability",
//                           style: TextStyle(
//                             fontSize: 23,
//                             fontWeight: FontWeight.w800,
//                             color: Color(0xFF202B33),
//                           ),
//                         ),
//                         const SizedBox(height: 5),
//                         Text(
//                           "Choose the hours when students can book your classes.",
//                           style: TextStyle(
//                             fontSize: 13,
//                             height: 1.4,
//                             color: Colors.blueGrey.shade600,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   Container(
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 12,
//                       vertical: 9,
//                     ),
//                     decoration: BoxDecoration(
//                       color: primaryColor.withOpacity(0.09),
//                       borderRadius: BorderRadius.circular(14),
//                     ),
//                     child: Column(
//                       children: [
//                         Text(
//                           "$selectedCount",
//                           style: const TextStyle(
//                             color: primaryColor,
//                             fontSize: 19,
//                             fontWeight: FontWeight.w800,
//                           ),
//                         ),
//                         Text(
//                           "Selected",
//                           style: TextStyle(
//                             color: primaryColor.withOpacity(0.9),
//                             fontSize: 10,
//                             fontWeight: FontWeight.w600,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),

//             const SizedBox(height: 16),

//             // =================================================
//             // LEGEND
//             // =================================================

//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 18),
//               child: Container(
//                 width: double.infinity,
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 12,
//                   vertical: 12,
//                 ),
//                 decoration: BoxDecoration(
//                   color: Colors.white,
//                   borderRadius: BorderRadius.circular(14),
//                   border: Border.all(color: const Color(0xFFE7ECEF)),
//                 ),
//                 child: Wrap(
//                   alignment: WrapAlignment.spaceBetween,
//                   runSpacing: 10,
//                   spacing: 12,
//                   children: [
//                     _legendItem(
//                       color: availableColor,
//                       label: "Available",
//                     ),
//                     _legendItem(
//                       color: bookedColor,
//                       label: "Booked",
//                     ),
//                     _legendItem(
//                       color: rescheduledColor,
//                       label: "Rescheduled",
//                     ),
//                     _legendItem(
//                       color: const Color(0xFFE9EEF0),
//                       label: "Not selected",
//                       outlined: true,
//                     ),
//                   ],
//                 ),
//               ),
//             ),

//             const SizedBox(height: 12),

//             // SELECTION INSTRUCTIONS
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 18),
//               child: Row(
//                 children: [
//                   const Icon(
//                     Icons.touch_app_outlined,
//                     size: 16,
//                     color: primaryColor,
//                   ),
//                   const SizedBox(width: 7),
//                   Expanded(
//                     child: Text(
//                       "Tap a day to select its hours, or tap a time to select it for every day.",
//                       style: TextStyle(
//                         fontSize: 11,
//                         color: Colors.blueGrey.shade700,
//                         height: 1.3,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),

//             const SizedBox(height: 12),

//             // =================================================
//             // SCHEDULE TABLE
//             // =================================================

//             Expanded(
//               child: Padding(
//                 padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
//                 child: Container(
//                   decoration: BoxDecoration(
//                     color: Colors.white,
//                     borderRadius: BorderRadius.circular(18),
//                     border: Border.all(
//                       color: const Color(0xFFE5EAED),
//                     ),
//                     boxShadow: [
//                       BoxShadow(
//                         color: Colors.black.withOpacity(0.035),
//                         blurRadius: 12,
//                         offset: const Offset(0, 4),
//                       ),
//                     ],
//                   ),
//                   child: ClipRRect(
//                     borderRadius: BorderRadius.circular(18),
//                     child: isLoading
//                         ? const Center(
//                             child: CircularProgressIndicator(
//                               color: primaryColor,
//                             ),
//                           )
//                         : LayoutBuilder(
//                             builder: (context, constraints) {
//                               const double timeWidth = 94;
//                               const double dayWidth = 62;
//                               const double rowHeight = 47;
//                               final double tableWidth =
//                                   timeWidth + (dayWidth * days.length);
//                               final double effectiveWidth =
//                                   tableWidth > constraints.maxWidth
//                                       ? tableWidth
//                                       : constraints.maxWidth;

//                               return SingleChildScrollView(
//                                 scrollDirection: Axis.horizontal,
//                                 child: SizedBox(
//                                   width: effectiveWidth,
//                                   child: SingleChildScrollView(
//                                     scrollDirection: Axis.vertical,
//                                     child: Table(
//                                       border: TableBorder(
//                                         horizontalInside: BorderSide(
//                                           color: Colors.grey.shade200,
//                                           width: 0.8,
//                                         ),
//                                         verticalInside: BorderSide(
//                                           color: Colors.grey.shade200,
//                                           width: 0.8,
//                                         ),
//                                         top: BorderSide(
//                                           color: Colors.grey.shade200,
//                                           width: 0.8,
//                                         ),
//                                         bottom: BorderSide(
//                                           color: Colors.grey.shade200,
//                                           width: 0.8,
//                                         ),
//                                         left: BorderSide(
//                                           color: Colors.grey.shade200,
//                                           width: 0.8,
//                                         ),
//                                         right: BorderSide(
//                                           color: Colors.grey.shade200,
//                                           width: 0.8,
//                                         ),
//                                       ),
//                                       columnWidths: {
//                                         0: const FixedColumnWidth(timeWidth),
//                                         for (int i = 1; i <= 7; i++)
//                                           i: const FixedColumnWidth(dayWidth),
//                                       },
//                                       children: [
//                                         // =================================
//                                         // HEADER - CLICK DAY TO SELECT ALL
//                                         // =================================

//                                         TableRow(
//                                           decoration: const BoxDecoration(
//                                             color: Color(0xFFF7FAFA),
//                                           ),
//                                           children: [
//                                             Container(
//                                               height: 52,
//                                               alignment: Alignment.center,
//                                               child: const Text(
//                                                 "TIME",
//                                                 style: TextStyle(
//                                                   fontWeight: FontWeight.w800,
//                                                   fontSize: 10,
//                                                   letterSpacing: 0.5,
//                                                   color: Color(0xFF52616B),
//                                                 ),
//                                               ),
//                                             ),

//                                             // DAY HEADERS
//                                             // Click Monday to select all
//                                             // available Monday slots.
//                                             ...days.map((day) {
//                                               final bool fullySelected =
//                                                   isDayFullySelected(day);

//                                               return GestureDetector(
//                                                 behavior:
//                                                     HitTestBehavior.opaque,
//                                                 onTap: () => onDayTap(day),
//                                                 child: AnimatedContainer(
//                                                   duration: const Duration(
//                                                     milliseconds: 160,
//                                                   ),
//                                                   height: 52,
//                                                   alignment: Alignment.center,
//                                                   margin:
//                                                       const EdgeInsets.all(4),
//                                                   decoration: BoxDecoration(
//                                                     color: fullySelected
//                                                         ? primaryColor
//                                                         : const Color(
//                                                             0xFFE8F4F2,
//                                                           ),
//                                                     borderRadius:
//                                                         BorderRadius.circular(
//                                                       10,
//                                                     ),
//                                                     border: Border.all(
//                                                       color: fullySelected
//                                                           ? primaryColor
//                                                           : const Color(
//                                                               0xFFD5E8E4,
//                                                             ),
//                                                     ),
//                                                   ),
//                                                   child: Column(
//                                                     mainAxisAlignment:
//                                                         MainAxisAlignment
//                                                             .center,
//                                                     children: [
//                                                       Text(
//                                                         day,
//                                                         style: TextStyle(
//                                                           fontWeight:
//                                                               FontWeight.w800,
//                                                           fontSize: 11,
//                                                           color: fullySelected
//                                                               ? Colors.white
//                                                               : const Color(
//                                                                   0xFF176B61,
//                                                                 ),
//                                                         ),
//                                                       ),
//                                                       if (fullySelected)
//                                                         const Icon(
//                                                           Icons.check_rounded,
//                                                           color: Colors.white,
//                                                           size: 12,
//                                                         ),
//                                                     ],
//                                                   ),
//                                                 ),
//                                               );
//                                             }),
//                                           ],
//                                         ),

//                                         // =================================
//                                         // TIME ROWS
//                                         // CLICK TIME TO SELECT ALL DAYS
//                                         // =================================

//                                         ...times.map((time) {
//                                           final bool fullySelected =
//                                               isTimeFullySelected(time);

//                                           return TableRow(
//                                             children: [
//                                               // TIME COLUMN
//                                               // Click 2:00-3:00 pm to
//                                               // select that time across
//                                               // all seven days.
//                                               GestureDetector(
//                                                 behavior:
//                                                     HitTestBehavior.opaque,
//                                                 onTap: () => onTimeTap(time),
//                                                 child: AnimatedContainer(
//                                                   duration: const Duration(
//                                                     milliseconds: 160,
//                                                   ),
//                                                   height: rowHeight,
//                                                   padding: const EdgeInsets
//                                                       .symmetric(
//                                                     horizontal: 4,
//                                                   ),
//                                                   alignment: Alignment.center,
//                                                   color: fullySelected
//                                                       ? const Color(0xFFDDF1ED)
//                                                       : const Color(0xFFF9FBFB),
//                                                   child: Text(
//                                                     time,
//                                                     textAlign: TextAlign.center,
//                                                     style: TextStyle(
//                                                       fontSize: 9,
//                                                       height: 1.2,
//                                                       fontWeight:
//                                                           fullySelected
//                                                               ? FontWeight.w800
//                                                               : FontWeight.w600,
//                                                       color: fullySelected
//                                                           ? const Color(
//                                                               0xFF00695C,
//                                                             )
//                                                           : const Color(
//                                                               0xFF52616B,
//                                                             ),
//                                                     ),
//                                                   ),
//                                                 ),
//                                               ),

//                                               // DAYS
//                                               ...days.map((day) {
//                                                 return _buildSlot(
//                                                   day,
//                                                   time,
//                                                 );
//                                               }),
//                                             ],
//                                           );
//                                         }).toList(),
//                                       ],
//                                     ),
//                                   ),
//                                 ),
//                               );
//                             },
//                           ),
//                   ),
//                 ),
//               ),
//             ),

//             // =================================================
//             // SAVE AND CLEAR BUTTONS
//             // =================================================

//             Padding(
//               padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
//               child: Row(
//                 children: [
//                   // SAVE
//                   Expanded(
//                     flex: 2,
//                     child: ElevatedButton(
//                       onPressed: isSaving ? null : saveSchedule,
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: primaryColor,
//                         disabledBackgroundColor: Colors.grey.shade400,
//                         foregroundColor: Colors.white,
//                         elevation: 0,
//                         padding: const EdgeInsets.symmetric(vertical: 15),
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(13),
//                         ),
//                       ),
//                       child: isSaving
//                           ? const SizedBox(
//                               height: 20,
//                               width: 20,
//                               child: CircularProgressIndicator(
//                                 strokeWidth: 2,
//                                 color: Colors.white,
//                               ),
//                             )
//                           : const Row(
//                               mainAxisAlignment: MainAxisAlignment.center,
//                               children: [
//                                 Icon(
//                                   Icons.check_circle_outline,
//                                   color: Colors.white,
//                                   size: 19,
//                                 ),
//                                 SizedBox(width: 7),
//                                 Text(
//                                   "Save Schedule",
//                                   style: TextStyle(
//                                     color: Colors.white,
//                                     fontWeight: FontWeight.bold,
//                                     fontSize: 15,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                     ),
//                   ),

//                   const SizedBox(width: 12),

//                   // CLEAR ALL
//                   Expanded(
//                     flex: 1,
//                     child: OutlinedButton(
//                       onPressed: isSaving ? null : clearAll,
//                       style: OutlinedButton.styleFrom(
//                         foregroundColor: const Color(0xFF42515A),
//                         side: const BorderSide(
//                           color: Color(0xFFD6DEE2),
//                         ),
//                         padding: const EdgeInsets.symmetric(vertical: 15),
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(13),
//                         ),
//                       ),
//                       child: const Text(
//                         "Clear All",
//                         style: TextStyle(
//                           fontWeight: FontWeight.bold,
//                           fontSize: 14,
//                         ),
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),

//       // =================================================
//       // BOTTOM NAVIGATION
//       // =================================================

//       bottomNavigationBar: BottomNavigationBar(
//         currentIndex: selectedIndex,
//         onTap: onItemTapped,
//         type: BottomNavigationBarType.fixed,
//         backgroundColor: Colors.white,
//         selectedItemColor: primaryColor,
//         unselectedItemColor: Colors.blueGrey.shade400,
//         selectedLabelStyle: const TextStyle(
//           fontWeight: FontWeight.w700,
//           fontSize: 11,
//         ),
//         unselectedLabelStyle: const TextStyle(
//           fontSize: 11,
//         ),
//         items: const [
//           BottomNavigationBarItem(
//             icon: Icon(Icons.calendar_today),
//             label: "Schedule",
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.people_outline),
//             label: "Request",
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.school_outlined),
//             label: "Today",
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.add_circle_outline),
//             label: "Subject",
//           ),
//         ],
//       ),
//     );
//   }

//   // =====================================================
//   // INDIVIDUAL SLOT WIDGET
//   // =====================================================

//   Widget _buildSlot(String day, String time) {
//     final String key = "${day}_$time";
//     final String status =
//         scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";
//     final bool isBlocked = status == "red" || status == "yellow";

//     return GestureDetector(
//       behavior: HitTestBehavior.opaque,
//       onTap: () => onSlotTap(day, time),
//       child: Container(
//         height: 47,
//         margin: const EdgeInsets.all(4),
//         decoration: BoxDecoration(
//           color: getSlotColor(day, time),
//           borderRadius: BorderRadius.circular(9),
//           border: Border.all(
//             color: isBlocked
//                 ? Colors.transparent
//                 : selectedKeys.contains(key)
//                     ? availableColor
//                     : const Color(0xFFDCE4E7),
//             width: 1,
//           ),
//           boxShadow: selectedKeys.contains(key) && !isBlocked
//               ? [
//                   BoxShadow(
//                     color: availableColor.withOpacity(0.16),
//                     blurRadius: 4,
//                     offset: const Offset(0, 2),
//                   ),
//                 ]
//               : null,
//         ),
//         child: Center(
//           child: getSlotIcon(day, time),
//         ),
//       ),
//     );
//   }

//   // =====================================================
//   // LEGEND ITEM
//   // =====================================================

//   Widget _legendItem({
//     required Color color,
//     required String label,
//     bool outlined = false,
//   }) {
//     return Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Container(
//           width: 12,
//           height: 12,
//           decoration: BoxDecoration(
//             color: color,
//             shape: BoxShape.circle,
//             border: outlined
//                 ? Border.all(color: const Color(0xFFCBD5DA))
//                 : null,
//           ),
//         ),
//         const SizedBox(width: 6),
//         Text(
//           label,
//           style: const TextStyle(
//             fontSize: 11,
//             fontWeight: FontWeight.w600,
//             color: Color(0xFF53616A),
//           ),
//         ),
//       ],
//     );
//   }
// }

























// import 'dart:convert';

// import 'package:flutter/material.dart';
// import 'package:house_of_tutor/TutorDrawer.dart';
// import 'package:house_of_tutor/TutorStudentRequest.dart';
// import 'package:house_of_tutor/TutorTodayClasses.dart';
// import 'package:house_of_tutor/TutorAddSubject.dart';
// import 'package:house_of_tutor/TutorNotification.dart';
// import 'package:house_of_tutor/services/api_client.dart';

// class TutorHome extends StatefulWidget {
//   const TutorHome({super.key});

//   @override
//   State<TutorHome> createState() => _TutorHomeState();
// }

// class _TutorHomeState extends State<TutorHome> {
  
//   final List<String> days = ["Mon","Tue","Wed","Thu","Fri","Sat","Sun",];

//   final List<String> times = ["8:00-9:00 am","9:00-10:00 am","10:00-11:00 am",
//     "11:00-12:00 pm","12:00-1:00 pm", "1:00-2:00 pm","2:00-3:00 pm","3:00-4:00 pm",
//     "4:00-5:00 pm","5:00-6:00 pm","6:00-7:00 pm","7:00-8:00 pm","8:00-9:00 pm","9:00-10:00 pm",];
  
//   Set<String> selectedKeys = {};//mean schdeule storing
//   Map<String, dynamic> scheduleData = {};

//   bool isLoading = false;
//   bool isSaving = false;
//   int selectedIndex = 0;

//   @override
//   void initState() {
//     super.initState();
//     loadSchedule();
//   }
//   // LOAD SCHEDULE
//   Future<void> loadSchedule() async {
//     if (!mounted) return;
//     setState(() {
//       isLoading = true;
//     });

//     try {
//       final response = await ApiClient.get("/api/Tutor/get-schedule",);
//       if (response.statusCode == 200) {
//         final decoded = jsonDecode(response.body);
//         final Set<String> loadedSelectedKeys = {};
//         final Map<String, dynamic> loadedScheduleData = {};

//         if (decoded is List) {
//           for (final item in decoded) {
//             if (item is! Map) continue;

//             final String day =
//                 item["day"]?.toString().trim() ?? "";

//             final String time =
//                 item["time"]?.toString().trim() ?? "";

//             if (day.isEmpty || time.isEmpty) {
//               continue;
//             }

//             final String key = "${day}_$time";

//             final Map<String, dynamic> scheduleItem =
//                 Map<String, dynamic>.from(item);

//             loadedScheduleData[key] = scheduleItem;

//             final String status =
//                 scheduleItem["slot_status"]
//                         ?.toString()
//                         .toLowerCase() ??
//                     "";

//             // Booked / Rescheduled slots are NOT selected.
//             // Only available slots are selected.
//             if (status != "red" && status != "yellow") {
//               loadedSelectedKeys.add(key);
//             }
//           }
//         }

//         if (!mounted) return;

//         setState(() {
//           selectedKeys = loadedSelectedKeys;
//           scheduleData = loadedScheduleData;
//         });
//       } else {
//         if (!mounted) return;

//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(
//               "Unable to load schedule (${response.statusCode})",
//             ),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             "Error loading schedule: $e",
//           ),
//           backgroundColor: Colors.red,
//         ),
//       );
//     } finally {
//       if (mounted) {
//         setState(() {
//           isLoading = false;
//         });
//       }
//     }
//   }

//   void onSlotTap(String day, String time) {
//     final String key = "${day}_$time";

//     final String status =
//         scheduleData[key]?["slot_status"]
//                 ?.toString()
//                 .toLowerCase() ??
//             "";

//     // BOOKED
//     if (status == "red") {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             "This slot is already booked",
//           ),
//           backgroundColor: Colors.red,
//         ),
//       );
//       return;
//     }

//     // RESCHEDULED
//     if (status == "yellow") {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             "This slot is currently rescheduled",
//           ),
//           backgroundColor: Colors.amber,
//         ),
//       );
//       return;
//     }

//     // SELECT / UNSELECT
//     setState(() {
//       if (selectedKeys.contains(key)) {
//         selectedKeys.remove(key);
//       } else {
//         selectedKeys.add(key);
//       }
//     });
//   }
// //slot color
//   Color getSlotColor(String day, String time) {
//     final String key = "${day}_$time";

//     final String status =
//         scheduleData[key]?["slot_status"]
//                 ?.toString()
//                 .toLowerCase() ??
//             "";

//     // Booked
//     if (status == "red") {
//       return Colors.red;
//     }

//     // Rescheduled
//     if (status == "yellow") {
//       return Colors.amber;
//     }

//     // Available / selected
//     if (selectedKeys.contains(key)) {
//       return Colors.green;
//     }

//     // Empty
//     return Colors.grey.shade300;
//   }
// //sloticon
//   Widget? getSlotIcon(String day, String time) {
//     final String key = "${day}_$time";

//     final String status =
//         scheduleData[key]?["slot_status"]
//                 ?.toString()
//                 .toLowerCase() ??
//             "";

//     if (status == "red") {
//       return const Icon(
//         Icons.lock,
//         color: Colors.white,
//         size: 15,
//       );
//     }

//     if (status == "yellow") {
//       return const Icon(
//         Icons.schedule,
//         color: Colors.white,
//         size: 15,
//       );
//     }

//     if (selectedKeys.contains(key)) {
//       return const Icon(
//         Icons.check,
//         color: Colors.white,
//         size: 16,
//       );
//     }

//     return null;
//   }

//   Future<void> saveSchedule() async {
//     if (isSaving) return;

//     final List<Map<String, String>> slots = [];

//     for (final String key in selectedKeys) {
//       final int separatorIndex = key.indexOf("_");

//       if (separatorIndex == -1) {
//         continue;
//       }

//       final String day =
//           key.substring(0, separatorIndex);

//       final String time =
//           key.substring(separatorIndex + 1);

//       if (day.isEmpty || time.isEmpty) {
//         continue;
//       }

//       // Do not send booked / rescheduled slots
//       final String status =
//           scheduleData[key]?["slot_status"]
//                   ?.toString()
//                   .toLowerCase() ??
//               "";

//       if (status == "red" || status == "yellow") {
//         continue;
//       }

//       slots.add({
//         "day": day,
//         "time": time,
//       });
//     }

//     // VALIDATION
//     if (slots.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             "Please select at least one available slot",
//           ),
//           backgroundColor: Colors.orange,
//         ),
//       );
//       return;
//     }

//     final Map<String, dynamic> body = {
//       "slots": slots,
//     };

//     setState(() {
//       isSaving = true;
//     });

//     try {
//       final response = await ApiClient.post(
//         "/api/Tutor/save-schedule",
//         body,
//       );

//       if (response.statusCode == 200) {
//         if (!mounted) return;

//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text(
//               "Schedule Saved Successfully",
//             ),
//             backgroundColor: Colors.green,
//           ),
//         );

//         await loadSchedule();
//       } else {
//         if (!mounted) return;

//         String message = "Failed to save schedule";

//         try {
//           if (response.body.isNotEmpty) {
//             final decoded = jsonDecode(response.body);

//             if (decoded is Map) {
//               if (decoded["message"] != null) {
//                 message =
//                     decoded["message"].toString();
//               } else if (decoded["error"] != null) {
//                 message =
//                     decoded["error"].toString();
//               } else if (decoded["title"] != null) {
//                 message =
//                     decoded["title"].toString();
//               }
//             } else if (decoded is String) {
//               message = decoded;
//             }
//           }
//         } catch (_) {
//           if (response.body.isNotEmpty) {
//             message = response.body;
//           }
//         }

//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(
//               "$message\nStatus: ${response.statusCode}",
//             ),
//             backgroundColor: Colors.red,
//             duration: const Duration(seconds: 4),
//           ),
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             "Error saving schedule: $e",
//           ),
//           backgroundColor: Colors.red,
//           duration: const Duration(seconds: 4),
//         ),
//       );
//     } finally {
//       if (mounted) {
//         setState(() {
//           isSaving = false;
//         });
//       }
//     }
//   }

//   void clearAll() {
//     if (isSaving) return;

//     setState(() {
//       selectedKeys.clear();
//     });

//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(
//         content: Text(
//           "Selected slots cleared",
//         ),
//         duration: Duration(seconds: 1),
//       ),
//     );
//   }
//   void openNotifications() {
//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (_) => TutorNotification(),
//       ),
//     );
//   }

//   // BOTTOM NAVIGATION
//   void onItemTapped(int index) {
//     setState(() {
//       selectedIndex = index;
//     });

//     switch (index) {
//       case 0:
//         // Schedule (Current Screen)
//         break;
//       case 1:
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => const TutorStudentRequest(),
//           ),
//         );
//         break;
//       case 2:
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => const TutorTodayClasses(),
//           ),
//         );
//         break;
//       case 3:
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => const TutorAddSubject(),
//           ),
//         );
//         break;
//     }
//   }

//   Widget buildLogo() {
//     return Image.asset(
//       "assets/images/logo.png",
//       height: 34,
//       width: 34,
//       fit: BoxFit.contain,
//       errorBuilder: (
//         context,
//         error,
//         stackTrace,
//       ) {
//         return Container(
//           height: 34,
//           width: 34,
//           decoration: BoxDecoration(
//             color: Colors.teal.shade50,
//             borderRadius: BorderRadius.circular(8),
//           ),
//           child: const Icon(
//             Icons.school,
//             color: Color(0xFF00695C),
//             size: 23,
//           ),
//         );
//       },
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFFF5F7FA),

//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         centerTitle: true,

//         // MENU
//         leading: Builder(
//           builder: (context) {
//             return IconButton(
//               icon: const Icon(
//                 Icons.menu,
//                 color: Colors.black87,
//               ),
//               onPressed: () {
//                 Scaffold.of(context).openDrawer();
//               },
//             );
//           },
//         ),

//         // LOGO + TITLE
//         title: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             buildLogo(),

//             const SizedBox(width: 8),

//             const Text(
//               "House of Tutor",
//               style: TextStyle(
//                 color: Colors.black87,
//                 fontSize: 18,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//           ],
//         ),

//         // NOTIFICATION
//         actions: [
//           IconButton(
//             tooltip: "Notifications",
//             icon: const Icon(
//               Icons.notifications_none,
//               color: Colors.black87,
//               size: 27,
//             ),
//             onPressed: openNotifications,
//           ),
//         ],
//       ),

//       drawer: const TutorDrawer(),
// //body
//       body: SafeArea(
//         child: Column(
//           children: [
//             const SizedBox(height: 15),

//             // TITLE
//             Padding(
//               padding: const EdgeInsets.symmetric(
//                 horizontal: 16,
//               ),
//               child: Column(
//                 crossAxisAlignment:
//                     CrossAxisAlignment.start,
//                 children: [
//                   const Text(
//                     "Select Availability",
//                     style: TextStyle(
//                       fontSize: 22,
//                       fontWeight: FontWeight.bold,
//                       color: Colors.black87,
//                     ),
//                   ),
//                   const SizedBox(height: 4),
//                   Text(
//                     "Tap slots to update your weekly teaching schedule.",
//                     style: TextStyle(
//                       fontSize: 13,
//                       color: Colors.grey.shade600,
//                     ),
//                   ),
//                 ],
//               ),
//             ),

//             const SizedBox(height: 15),

//             Padding(
//               padding: const EdgeInsets.symmetric(
//                 horizontal: 10,
//               ),
//               child: Row(
//                 mainAxisAlignment:
//                     MainAxisAlignment.center,
//                 children: [
//                   _legendItem(
//                     color: Colors.green,
//                     label: "Available",
//                   ),
//                   const SizedBox(width: 13),
//                   _legendItem(
//                     color: Colors.red,
//                     label: "Booked",
//                   ),
//                   const SizedBox(width: 13),
//                   _legendItem(
//                     color: Colors.amber,
//                     label: "Rescheduled",
//                   ),
//                 ],
//               ),
//             ),

//             const SizedBox(height: 14),

//             Expanded(
//               child: Padding(
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 10,
//                 ),
//                 child: Container(
//                   decoration: BoxDecoration(
//                     color: Colors.white,
//                     borderRadius:
//                         BorderRadius.circular(16),
//                     border: Border.all(
//                       color: Colors.grey.shade200,
//                     ),
//                     boxShadow: [
//                       BoxShadow(
//                         color: Colors.black
//                             .withOpacity(0.03),
//                         blurRadius: 8,
//                         offset: const Offset(0, 2),
//                       ),
//                     ],
//                   ),
//                   child: ClipRRect(
//                     borderRadius:
//                         BorderRadius.circular(16),
//                     child: isLoading
//                         ? const Center(
//                             child:
//                                 CircularProgressIndicator(
//                               color: Color(0xFF009688),
//                             ),
//                           )
//                         : LayoutBuilder(
//                             builder:
//                                 (context, constraints) {
//                               final double totalWidth =
//                                   constraints.maxWidth;

//                               final double timeWidth =
//                                   totalWidth * 0.19;

//                               final double dayWidth =
//                                   (totalWidth -
//                                           timeWidth) /
//                                       7;

//                               return SingleChildScrollView(
//                                 scrollDirection:
//                                     Axis.vertical,
//                                 child: Table(
//                                   border:
//                                       TableBorder.all(
//                                     color: Colors
//                                         .grey
//                                         .shade200,
//                                     width: 0.8,
//                                   ),
//                                   columnWidths: {
//                                     0: FixedColumnWidth(
//                                       timeWidth,
//                                     ),
//                                     1: FixedColumnWidth(
//                                       dayWidth,
//                                     ),
//                                     2: FixedColumnWidth(
//                                       dayWidth,
//                                     ),
//                                     3: FixedColumnWidth(
//                                       dayWidth,
//                                     ),
//                                     4: FixedColumnWidth(
//                                       dayWidth,
//                                     ),
//                                     5: FixedColumnWidth(
//                                       dayWidth,
//                                     ),
//                                     6: FixedColumnWidth(
//                                       dayWidth,
//                                     ),
//                                     7: FixedColumnWidth(
//                                       dayWidth,
//                                     ),
//                                   },

//                                   children: [
//                                     // HEADER
//                                     TableRow(
//                                       decoration:
//                                           const BoxDecoration(
//                                         color:
//                                             Color(0xFFFAFAFA),
//                                       ),
//                                       children: [
//                                         const SizedBox(
//                                           height: 45,
//                                         ),
//                                         ...days.map(
//                                           (day) {
//                                             return Container(
//                                               height: 45,
//                                               alignment:
//                                                   Alignment
//                                                       .center,
//                                               child: Text(
//                                                 day,
//                                                 style:
//                                                     const TextStyle(
//                                                   fontWeight:
//                                                       FontWeight
//                                                           .bold,
//                                                   fontSize: 11,
//                                                   color:
//                                                       Colors
//                                                           .black87,
//                                                 ),
//                                               ),
//                                             );
//                                           },
//                                         ),
//                                       ],
//                                     ),

//                                     // TIME ROWS
//                                     ...times.map(
//                                       (time) {
//                                         return TableRow(
//                                           children: [
//                                             // TIME
//                                             Container(
//                                               height: 46,
//                                               padding:
//                                                   const EdgeInsets
//                                                       .symmetric(
//                                                 horizontal: 3,
//                                               ),
//                                               alignment:
//                                                   Alignment
//                                                       .center,
//                                               child: Text(
//                                                 time,
//                                                 textAlign:
//                                                     TextAlign
//                                                         .center,
//                                                 style:
//                                                     const TextStyle(
//                                                   fontSize: 8.5,
//                                                   color:
//                                                       Colors
//                                                           .black54,
//                                                 ),
//                                               ),
//                                             ),

//                                             // DAYS
//                                             ...days.map(
//                                               (day) {
//                                                 return _buildSlot(
//                                                   day,
//                                                   time,
//                                                 );
//                                               },
//                                             ),
//                                           ],
//                                         );
//                                       },
//                                     ).toList(),
//                                   ],
//                                 ),
//                               );
//                             },
//                           ),
//                   ),
//                 ),
//               ),
//             ),

//             const SizedBox(height: 14),

//             Padding(
//               padding: const EdgeInsets.fromLTRB(
//                 16,
//                 0,
//                 16,
//                 14,
//               ),
//               child: Row(
//                 children: [
//                   // SAVE
//                   Expanded(
//                     flex: 2,
//                     child: ElevatedButton(
//                       onPressed:
//                           isSaving ? null : saveSchedule,
//                       style:
//                           ElevatedButton.styleFrom(
//                         backgroundColor:
//                             const Color(0xFF009688),
//                         disabledBackgroundColor:
//                             Colors.grey.shade400,
//                         elevation: 0,
//                         padding:
//                             const EdgeInsets.symmetric(
//                           vertical: 14,
//                         ),
//                         shape:
//                             RoundedRectangleBorder(
//                           borderRadius:
//                               BorderRadius.circular(
//                             12,
//                           ),
//                         ),
//                       ),
//                       child: isSaving
//                           ? const SizedBox(
//                               height: 20,
//                               width: 20,
//                               child:
//                                   CircularProgressIndicator(
//                                 strokeWidth: 2,
//                                 color: Colors.white,
//                               ),
//                             )
//                           : const Row(
//                               mainAxisAlignment:
//                                   MainAxisAlignment
//                                       .center,
//                               children: [
//                                 Icon(
//                                   Icons
//                                       .check_circle_outline,
//                                   color: Colors.white,
//                                   size: 18,
//                                 ),
//                                 SizedBox(width: 6),
//                                 Text(
//                                   "Save Schedule",
//                                   style: TextStyle(
//                                     color: Colors.white,
//                                     fontWeight:
//                                         FontWeight.bold,
//                                     fontSize: 15,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                     ),
//                   ),

//                   const SizedBox(width: 12),

//                   // CLEAR ALL
//                   Expanded(
//                     flex: 1,
//                     child: OutlinedButton(
//                       onPressed:
//                           isSaving ? null : clearAll,
//                       style:
//                           OutlinedButton.styleFrom(
//                         side: BorderSide(
//                           color:
//                               Colors.grey.shade300,
//                         ),
//                         padding:
//                             const EdgeInsets.symmetric(
//                           vertical: 14,
//                         ),
//                         shape:
//                             RoundedRectangleBorder(
//                           borderRadius:
//                               BorderRadius.circular(
//                             12,
//                           ),
//                         ),
//                       ),
//                       child: const Text(
//                         "Clear All",
//                         style: TextStyle(
//                           color: Colors.black87,
//                           fontWeight:
//                               FontWeight.bold,
//                           fontSize: 15,
//                         ),
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),

//       bottomNavigationBar:
//           BottomNavigationBar(
//         currentIndex: selectedIndex,
//         onTap: onItemTapped,
//         type: BottomNavigationBarType.fixed,
//         selectedItemColor:
//             const Color(0xFF009688),
//         unselectedItemColor:
//             Colors.grey,
//         items: const [
//           BottomNavigationBarItem(
//             icon: Icon(
//               Icons.calendar_today,
//             ),
//             label: "Schedule",
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(
//               Icons.people_outline,
//             ),
//             label: "Request",
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(
//               Icons.school_outlined,
//             ),
//             label: "Today",
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(
//               Icons.add_circle_outline,
//             ),
//             label: "Subject",
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildSlot(String day, String time) {
//     return GestureDetector(
//       behavior: HitTestBehavior.opaque,
//       onTap: () => onSlotTap(day, time),
//       child: Container(
//         height: 46,
//         margin: const EdgeInsets.all(2),
//         decoration: BoxDecoration(
//           color: getSlotColor(day, time),
//           borderRadius:
//               BorderRadius.circular(5),
//         ),
//         child: Center(
//           child: getSlotIcon(day, time),
//         ),
//       ),
//     );
//   }

//   Widget _legendItem({
//     required Color color,
//     required String label,
//   }) {
//     return Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Container(
//           width: 12,
//           height: 12,
//           decoration: BoxDecoration(
//             color: color,
//             shape: BoxShape.circle,
//           ),
//         ),
//         const SizedBox(width: 5),
//         Text(
//           label,
//           style: const TextStyle(
//             fontSize: 11,
//           ),
//         ),
//       ],
//     );
//   }
// }










































// import 'dart:convert';

// import 'package:flutter/material.dart';
// import 'package:house_of_tutor/TutorDrawer.dart';
// import 'package:house_of_tutor/TutorStudentRequest.dart';
// import 'package:house_of_tutor/TutorTodayClasses.dart';
// import 'package:house_of_tutor/TutorAddSubject.dart';
// import 'package:house_of_tutor/TutorNotification.dart';
// import 'package:house_of_tutor/services/api_client.dart';

// class TutorHome extends StatefulWidget {
//   const TutorHome({super.key});

//   @override
//   State<TutorHome> createState() => _TutorHomeState();
// }

// class _TutorHomeState extends State<TutorHome> {
//   final List<String> days = [
//     "Mon",
//     "Tue",
//     "Wed",
//     "Thu",
//     "Fri",
//     "Sat",
//     "Sun",
//   ];

//   final List<String> times = [
//     "8:00-9:00 am",
//     "9:00-10:00 am",
//     "10:00-11:00 am",
//     "11:00-12:00 pm",
//     "12:00-1:00 pm",
//     "1:00-2:00 pm",
//     "2:00-3:00 pm",
//     "3:00-4:00 pm",
//     "4:00-5:00 pm",
//     "5:00-6:00 pm",
//     "6:00-7:00 pm",
//     "7:00-8:00 pm",
//     "8:00-9:00 pm",
//     "9:00-10:00 pm",
//   ];

//   Set<String> selectedKeys = {};

//   Map<String, dynamic> scheduleData = {};

//   bool isLoading = false;
//   bool isSaving = false;

//   int selectedIndex = 0;

//   static const Color primaryColor = Color(0xFF00897B);
//   static const Color pageColor = Color(0xFFF4F7F8);
//   static const Color bookedColor = Color(0xFFE05252);
//   static const Color rescheduledColor = Color(0xFFE5A323);
//   static const Color availableColor = Color(0xFF239B72);

//   int get selectedCount => selectedKeys.length;

//   @override
//   void initState() {
//     super.initState();
//     loadSchedule();
//   }

//   // =====================================================
//   // CHECK WHETHER SLOT IS AVAILABLE
//   // =====================================================

//   bool isSlotAvailable(String key) {
//     final String status =
//         scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";

//     return status != "red" && status != "yellow";
//   }

//   // =====================================================
//   // LOAD SCHEDULE
//   // =====================================================

//   Future<void> loadSchedule() async {
//     if (!mounted) return;

//     setState(() {
//       isLoading = true;
//     });

//     try {
//       final response = await ApiClient.get(
//         "/api/Tutor/get-schedule",
//       );

//       if (response.statusCode == 200) {
//         final decoded = jsonDecode(response.body);

//         final Set<String> loadedSelectedKeys = {};
//         final Map<String, dynamic> loadedScheduleData = {};

//         if (decoded is List) {
//           for (final item in decoded) {
//             if (item is! Map) continue;

//             final String day = item["day"]?.toString().trim() ?? "";
//             final String time = item["time"]?.toString().trim() ?? "";

//             if (day.isEmpty || time.isEmpty) {
//               continue;
//             }

//             final String key = "${day}_$time";

//             final Map<String, dynamic> scheduleItem =
//                 Map<String, dynamic>.from(item);

//             loadedScheduleData[key] = scheduleItem;

//             final String status =
//                 scheduleItem["slot_status"]?.toString().toLowerCase() ?? "";

//             // Booked / Rescheduled slots are NOT selected.
//             // Only available slots are selected.
//             if (status != "red" && status != "yellow") {
//               loadedSelectedKeys.add(key);
//             }
//           }
//         }

//         if (!mounted) return;

//         setState(() {
//           selectedKeys = loadedSelectedKeys;
//           scheduleData = loadedScheduleData;
//         });
//       } else {
//         if (!mounted) return;

//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(
//               "Unable to load schedule (${response.statusCode})",
//             ),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             "Error loading schedule: $e",
//           ),
//           backgroundColor: Colors.red,
//         ),
//       );
//     } finally {
//       if (mounted) {
//         setState(() {
//           isLoading = false;
//         });
//       }
//     }
//   }

//   // =====================================================
//   // INDIVIDUAL SLOT SELECTION
//   // =====================================================

//   void onSlotTap(String day, String time) {
//     if (isSaving) return;

//     final String key = "${day}_$time";

//     final String status =
//         scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";

//     // BOOKED
//     if (status == "red") {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             "This slot is already booked",
//           ),
//           backgroundColor: Colors.red,
//         ),
//       );
//       return;
//     }

//     // RESCHEDULED
//     if (status == "yellow") {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             "This slot is currently rescheduled",
//           ),
//           backgroundColor: Colors.amber,
//         ),
//       );
//       return;
//     }

//     // SELECT / UNSELECT INDIVIDUAL SLOT
//     setState(() {
//       if (selectedKeys.contains(key)) {
//         selectedKeys.remove(key);
//       } else {
//         selectedKeys.add(key);
//       }
//     });
//   }

//   // =====================================================
//   // SELECT / UNSELECT ALL SLOTS FOR A PARTICULAR DAY
//   // Example: Click Monday
//   // All available Monday slots become selected.
//   // =====================================================

//   void onDayTap(String day) {
//     if (isSaving) return;

//     // Get all available slots for selected day.
//     final List<String> dayKeys = times
//         .map((time) => "${day}_$time")
//         .where((key) => isSlotAvailable(key))
//         .toList();

//     if (dayKeys.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             "No available slots for this day",
//           ),
//           backgroundColor: Colors.orange,
//         ),
//       );
//       return;
//     }

//     // Check whether all available slots are selected.
//     final bool allSelected =
//         dayKeys.every((key) => selectedKeys.contains(key));

//     setState(() {
//       if (allSelected) {
//         // Unselect all available slots for this day.
//         selectedKeys.removeAll(dayKeys);
//       } else {
//         // Select all available slots for this day.
//         selectedKeys.addAll(dayKeys);
//       }
//     });
//   }

//   // =====================================================
//   // SELECT / UNSELECT SAME TIME FOR ALL DAYS
//   // Example: Click 2:00-3:00 pm
//   // All available slots for this time become selected.
//   // =====================================================

//   void onTimeTap(String time) {
//     if (isSaving) return;

//     // Get all available slots for selected time.
//     final List<String> timeKeys = days
//         .map((day) => "${day}_$time")
//         .where((key) => isSlotAvailable(key))
//         .toList();

//     if (timeKeys.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             "No available slots for this time",
//           ),
//           backgroundColor: Colors.orange,
//         ),
//       );
//       return;
//     }

//     // Check whether all available slots are selected.
//     final bool allSelected =
//         timeKeys.every((key) => selectedKeys.contains(key));

//     setState(() {
//       if (allSelected) {
//         // Unselect this time across all days.
//         selectedKeys.removeAll(timeKeys);
//       } else {
//         // Select this time across all days.
//         selectedKeys.addAll(timeKeys);
//       }
//     });
//   }

//   // =====================================================
//   // CHECK DAY HEADER SELECTION
//   // =====================================================

//   bool isDayFullySelected(String day) {
//     final List<String> availableKeys = times
//         .map((time) => "${day}_$time")
//         .where((key) => isSlotAvailable(key))
//         .toList();

//     return availableKeys.isNotEmpty &&
//         availableKeys.every(selectedKeys.contains);
//   }

//   // =====================================================
//   // CHECK TIME HEADER SELECTION
//   // =====================================================

//   bool isTimeFullySelected(String time) {
//     final List<String> availableKeys = days
//         .map((day) => "${day}_$time")
//         .where((key) => isSlotAvailable(key))
//         .toList();

//     return availableKeys.isNotEmpty &&
//         availableKeys.every(selectedKeys.contains);
//   }

//   // =====================================================
//   // SLOT COLOR
//   // =====================================================

//   Color getSlotColor(String day, String time) {
//     final String key = "${day}_$time";

//     final String status =
//         scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";

//     // Booked
//     if (status == "red") {
//       return bookedColor;
//     }

//     // Rescheduled
//     if (status == "yellow") {
//       return rescheduledColor;
//     }

//     // Available / selected
//     if (selectedKeys.contains(key)) {
//       return availableColor;
//     }

//     // Empty
//     return const Color(0xFFE9EEF0);
//   }

//   // =====================================================
//   // SLOT ICON
//   // =====================================================

//   Widget? getSlotIcon(String day, String time) {
//     final String key = "${day}_$time";

//     final String status =
//         scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";

//     if (status == "red") {
//       return const Icon(
//         Icons.lock_rounded,
//         color: Colors.white,
//         size: 14,
//       );
//     }

//     if (status == "yellow") {
//       return const Icon(
//         Icons.schedule_rounded,
//         color: Colors.white,
//         size: 15,
//       );
//     }

//     if (selectedKeys.contains(key)) {
//       return const Icon(
//         Icons.check_rounded,
//         color: Colors.white,
//         size: 16,
//       );
//     }

//     return null;
//   }

//   // =====================================================
//   // SAVE SCHEDULE
//   // =====================================================

//   Future<void> saveSchedule() async {
//     if (isSaving) return;

//     final List<Map<String, String>> slots = [];

//     for (final String key in selectedKeys) {
//       final int separatorIndex = key.indexOf("_");

//       if (separatorIndex == -1) {
//         continue;
//       }

//       final String day = key.substring(0, separatorIndex);
//       final String time = key.substring(separatorIndex + 1);

//       if (day.isEmpty || time.isEmpty) {
//         continue;
//       }

//       // Do not send booked / rescheduled slots.
//       final String status =
//           scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";

//       if (status == "red" || status == "yellow") {
//         continue;
//       }

//       slots.add({
//         "day": day,
//         "time": time,
//       });
//     }

//     // VALIDATION
//     if (slots.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             "Please select at least one available slot",
//           ),
//           backgroundColor: Colors.orange,
//         ),
//       );
//       return;
//     }

//     final Map<String, dynamic> body = {
//       "slots": slots,
//     };

//     setState(() {
//       isSaving = true;
//     });

//     try {
//       final response = await ApiClient.post(
//         "/api/Tutor/save-schedule",
//         body,
//       );

//       if (response.statusCode == 200) {
//         if (!mounted) return;

//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text(
//               "Schedule Saved Successfully",
//             ),
//             backgroundColor: Colors.green,
//           ),
//         );

//         await loadSchedule();
//       } else {
//         if (!mounted) return;

//         String message = "Failed to save schedule";

//         try {
//           if (response.body.isNotEmpty) {
//             final decoded = jsonDecode(response.body);

//             if (decoded is Map) {
//               if (decoded["message"] != null) {
//                 message = decoded["message"].toString();
//               } else if (decoded["error"] != null) {
//                 message = decoded["error"].toString();
//               } else if (decoded["title"] != null) {
//                 message = decoded["title"].toString();
//               }
//             } else if (decoded is String) {
//               message = decoded;
//             }
//           }
//         } catch (_) {
//           if (response.body.isNotEmpty) {
//             message = response.body;
//           }
//         }

//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(
//               "$message\nStatus: ${response.statusCode}",
//             ),
//             backgroundColor: Colors.red,
//             duration: const Duration(seconds: 4),
//           ),
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             "Error saving schedule: $e",
//           ),
//           backgroundColor: Colors.red,
//           duration: const Duration(seconds: 4),
//         ),
//       );
//     } finally {
//       if (mounted) {
//         setState(() {
//           isSaving = false;
//         });
//       }
//     }
//   }

//   // =====================================================
//   // CLEAR ALL
//   // =====================================================

//   void clearAll() {
//     if (isSaving) return;

//     setState(() {
//       selectedKeys.clear();
//     });

//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(
//         content: Text(
//           "Selected slots cleared",
//         ),
//         duration: Duration(seconds: 1),
//       ),
//     );
//   }

//   // =====================================================
//   // NOTIFICATIONS
//   // =====================================================

//   void openNotifications() {
//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (_) => TutorNotification(),
//       ),
//     );
//   }

//   // =====================================================
//   // BOTTOM NAVIGATION
//   // =====================================================

//   void onItemTapped(int index) {
//     setState(() {
//       selectedIndex = index;
//     });

//     switch (index) {
//       case 0:
//         // Schedule (Current Screen)
//         break;

//       case 1:
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => const TutorStudentRequest(),
//           ),
//         );
//         break;

//       case 2:
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => const TutorTodayClasses(),
//           ),
//         );
//         break;

//       case 3:
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => const TutorAddSubject(),
//           ),
//         );
//         break;
//     }
//   }

//   // =====================================================
//   // LOGO
//   // =====================================================

//   Widget buildLogo() {
//     return Image.asset(
//       "assets/images/logo.png",
//       height: 34,
//       width: 34,
//       fit: BoxFit.contain,
//       errorBuilder: (
//         context,
//         error,
//         stackTrace,
//       ) {
//         return Container(
//           height: 34,
//           width: 34,
//           decoration: BoxDecoration(
//             color: Colors.teal.shade50,
//             borderRadius: BorderRadius.circular(8),
//           ),
//           child: const Icon(
//             Icons.school,
//             color: Color(0xFF00695C),
//             size: 23,
//           ),
//         );
//       },
//     );
//   }

//   // =====================================================
//   // BUILD UI
//   // =====================================================

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: pageColor,

//       // =================================================
//       // APP BAR
//       // =================================================

//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         centerTitle: true,

//         // MENU
//         leading: Builder(
//           builder: (context) {
//             return IconButton(
//               icon: const Icon(
//                 Icons.menu,
//                 color: Colors.black87,
//               ),
//               onPressed: () {
//                 Scaffold.of(context).openDrawer();
//               },
//             );
//           },
//         ),

//         // LOGO + TITLE
//         title: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             buildLogo(),
//             const SizedBox(width: 8),
//             const Text(
//               "House of Tutor",
//               style: TextStyle(
//                 color: Colors.black87,
//                 fontSize: 18,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//           ],
//         ),

//         // NOTIFICATION
//         actions: [
//           IconButton(
//             tooltip: "Notifications",
//             icon: const Icon(
//               Icons.notifications_none,
//               color: Colors.black87,
//               size: 27,
//             ),
//             onPressed: openNotifications,
//           ),
//         ],
//       ),

//       drawer: const TutorDrawer(),

//       // =================================================
//       // BODY
//       // =================================================

//       body: SafeArea(
//         child: Column(
//           children: [
//             const SizedBox(height: 18),

//             // TITLE
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 18),
//               child: Row(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         const Text(
//                           "Manage Availability",
//                           style: TextStyle(
//                             fontSize: 23,
//                             fontWeight: FontWeight.w800,
//                             color: Color(0xFF202B33),
//                           ),
//                         ),
//                         const SizedBox(height: 5),
//                         Text(
//                           "Choose the hours when students can book your classes.",
//                           style: TextStyle(
//                             fontSize: 13,
//                             height: 1.4,
//                             color: Colors.blueGrey.shade600,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   Container(
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 12,
//                       vertical: 9,
//                     ),
//                     decoration: BoxDecoration(
//                       color: primaryColor.withOpacity(0.09),
//                       borderRadius: BorderRadius.circular(14),
//                     ),
//                     child: Column(
//                       children: [
//                         Text(
//                           "$selectedCount",
//                           style: const TextStyle(
//                             color: primaryColor,
//                             fontSize: 19,
//                             fontWeight: FontWeight.w800,
//                           ),
//                         ),
//                         Text(
//                           "Selected",
//                           style: TextStyle(
//                             color: primaryColor.withOpacity(0.9),
//                             fontSize: 10,
//                             fontWeight: FontWeight.w600,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),

//             const SizedBox(height: 16),

//             // =================================================
//             // LEGEND
//             // =================================================

//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 18),
//               child: Container(
//                 width: double.infinity,
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 12,
//                   vertical: 12,
//                 ),
//                 decoration: BoxDecoration(
//                   color: Colors.white,
//                   borderRadius: BorderRadius.circular(14),
//                   border: Border.all(color: const Color(0xFFE7ECEF)),
//                 ),
//                 child: Wrap(
//                   alignment: WrapAlignment.spaceBetween,
//                   runSpacing: 10,
//                   spacing: 12,
//                   children: [
//                     _legendItem(
//                       color: availableColor,
//                       label: "Available",
//                     ),
//                     _legendItem(
//                       color: bookedColor,
//                       label: "Booked",
//                     ),
//                     _legendItem(
//                       color: rescheduledColor,
//                       label: "Rescheduled",
//                     ),
//                     _legendItem(
//                       color: const Color(0xFFE9EEF0),
//                       label: "Not selected",
//                       outlined: true,
//                     ),
//                   ],
//                 ),
//               ),
//             ),

//             const SizedBox(height: 12),

//             // SELECTION INSTRUCTIONS
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 18),
//               child: Row(
//                 children: [
//                   const Icon(
//                     Icons.touch_app_outlined,
//                     size: 16,
//                     color: primaryColor,
//                   ),
//                   const SizedBox(width: 7),
//                   Expanded(
//                     child: Text(
//                       "Tap a day to select its hours, or tap a time to select it for every day.",
//                       style: TextStyle(
//                         fontSize: 11,
//                         color: Colors.blueGrey.shade700,
//                         height: 1.3,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),

//             const SizedBox(height: 12),

//             // =================================================
//             // SCHEDULE TABLE
//             // =================================================

//             Expanded(
//               child: Padding(
//                 padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
//                 child: Container(
//                   decoration: BoxDecoration(
//                     color: Colors.white,
//                     borderRadius: BorderRadius.circular(18),
//                     border: Border.all(
//                       color: const Color(0xFFE5EAED),
//                     ),
//                     boxShadow: [
//                       BoxShadow(
//                         color: Colors.black.withOpacity(0.035),
//                         blurRadius: 12,
//                         offset: const Offset(0, 4),
//                       ),
//                     ],
//                   ),
//                   child: ClipRRect(
//                     borderRadius: BorderRadius.circular(18),
//                     child: isLoading
//                         ? const Center(
//                             child: CircularProgressIndicator(
//                               color: primaryColor,
//                             ),
//                           )
//                         : LayoutBuilder(
//                             builder: (context, constraints) {
//                               const double timeWidth = 94;
//                               const double dayWidth = 62;
//                               const double rowHeight = 47;
//                               final double tableWidth =
//                                   timeWidth + (dayWidth * days.length);
//                               final double effectiveWidth =
//                                   tableWidth > constraints.maxWidth
//                                       ? tableWidth
//                                       : constraints.maxWidth;

//                               return SingleChildScrollView(
//                                 scrollDirection: Axis.horizontal,
//                                 child: SizedBox(
//                                   width: effectiveWidth,
//                                   child: SingleChildScrollView(
//                                     scrollDirection: Axis.vertical,
//                                     child: Table(
//                                       border: TableBorder(
//                                         horizontalInside: BorderSide(
//                                           color: Colors.grey.shade200,
//                                           width: 0.8,
//                                         ),
//                                         verticalInside: BorderSide(
//                                           color: Colors.grey.shade200,
//                                           width: 0.8,
//                                         ),
//                                         top: BorderSide(
//                                           color: Colors.grey.shade200,
//                                           width: 0.8,
//                                         ),
//                                         bottom: BorderSide(
//                                           color: Colors.grey.shade200,
//                                           width: 0.8,
//                                         ),
//                                         left: BorderSide(
//                                           color: Colors.grey.shade200,
//                                           width: 0.8,
//                                         ),
//                                         right: BorderSide(
//                                           color: Colors.grey.shade200,
//                                           width: 0.8,
//                                         ),
//                                       ),
//                                       columnWidths: {
//                                         0: const FixedColumnWidth(timeWidth),
//                                         for (int i = 1; i <= 7; i++)
//                                           i: const FixedColumnWidth(dayWidth),
//                                       },
//                                       children: [
//                                         // =================================
//                                         // HEADER - CLICK DAY TO SELECT ALL
//                                         // =================================

//                                         TableRow(
//                                           decoration: const BoxDecoration(
//                                             color: Color(0xFFF7FAFA),
//                                           ),
//                                           children: [
//                                             Container(
//                                               height: 52,
//                                               alignment: Alignment.center,
//                                               child: const Text(
//                                                 "TIME",
//                                                 style: TextStyle(
//                                                   fontWeight: FontWeight.w800,
//                                                   fontSize: 10,
//                                                   letterSpacing: 0.5,
//                                                   color: Color(0xFF52616B),
//                                                 ),
//                                               ),
//                                             ),

//                                             // DAY HEADERS
//                                             // Click Monday to select all
//                                             // available Monday slots.
//                                             ...days.map((day) {
//                                               final bool fullySelected =
//                                                   isDayFullySelected(day);

//                                               return GestureDetector(
//                                                 behavior:
//                                                     HitTestBehavior.opaque,
//                                                 onTap: () => onDayTap(day),
//                                                 child: AnimatedContainer(
//                                                   duration: const Duration(
//                                                     milliseconds: 160,
//                                                   ),
//                                                   height: 52,
//                                                   alignment: Alignment.center,
//                                                   margin:
//                                                       const EdgeInsets.all(4),
//                                                   decoration: BoxDecoration(
//                                                     color: fullySelected
//                                                         ? primaryColor
//                                                         : const Color(
//                                                             0xFFE8F4F2,
//                                                           ),
//                                                     borderRadius:
//                                                         BorderRadius.circular(
//                                                       10,
//                                                     ),
//                                                     border: Border.all(
//                                                       color: fullySelected
//                                                           ? primaryColor
//                                                           : const Color(
//                                                               0xFFD5E8E4,
//                                                             ),
//                                                     ),
//                                                   ),
//                                                   child: Column(
//                                                     mainAxisAlignment:
//                                                         MainAxisAlignment
//                                                             .center,
//                                                     children: [
//                                                       Text(
//                                                         day,
//                                                         style: TextStyle(
//                                                           fontWeight:
//                                                               FontWeight.w800,
//                                                           fontSize: 11,
//                                                           color: fullySelected
//                                                               ? Colors.white
//                                                               : const Color(
//                                                                   0xFF176B61,
//                                                                 ),
//                                                         ),
//                                                       ),
//                                                       if (fullySelected)
//                                                         const Icon(
//                                                           Icons.check_rounded,
//                                                           color: Colors.white,
//                                                           size: 12,
//                                                         ),
//                                                     ],
//                                                   ),
//                                                 ),
//                                               );
//                                             }),
//                                           ],
//                                         ),

//                                         // =================================
//                                         // TIME ROWS
//                                         // CLICK TIME TO SELECT ALL DAYS
//                                         // =================================

//                                         ...times.map((time) {
//                                           final bool fullySelected =
//                                               isTimeFullySelected(time);

//                                           return TableRow(
//                                             children: [
//                                               // TIME COLUMN
//                                               // Click 2:00-3:00 pm to
//                                               // select that time across
//                                               // all seven days.
//                                               GestureDetector(
//                                                 behavior:
//                                                     HitTestBehavior.opaque,
//                                                 onTap: () => onTimeTap(time),
//                                                 child: AnimatedContainer(
//                                                   duration: const Duration(
//                                                     milliseconds: 160,
//                                                   ),
//                                                   height: rowHeight,
//                                                   padding: const EdgeInsets
//                                                       .symmetric(
//                                                     horizontal: 4,
//                                                   ),
//                                                   alignment: Alignment.center,
//                                                   color: fullySelected
//                                                       ? const Color(0xFFDDF1ED)
//                                                       : const Color(0xFFF9FBFB),
//                                                   child: Text(
//                                                     time,
//                                                     textAlign: TextAlign.center,
//                                                     style: TextStyle(
//                                                       fontSize: 9,
//                                                       height: 1.2,
//                                                       fontWeight:
//                                                           fullySelected
//                                                               ? FontWeight.w800
//                                                               : FontWeight.w600,
//                                                       color: fullySelected
//                                                           ? const Color(
//                                                               0xFF00695C,
//                                                             )
//                                                           : const Color(
//                                                               0xFF52616B,
//                                                             ),
//                                                     ),
//                                                   ),
//                                                 ),
//                                               ),

//                                               // DAYS
//                                               ...days.map((day) {
//                                                 return _buildSlot(
//                                                   day,
//                                                   time,
//                                                 );
//                                               }),
//                                             ],
//                                           );
//                                         }).toList(),
//                                       ],
//                                     ),
//                                   ),
//                                 ),
//                               );
//                             },
//                           ),
//                   ),
//                 ),
//               ),
//             ),

//             // =================================================
//             // SAVE AND CLEAR BUTTONS
//             // =================================================

//             Padding(
//               padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
//               child: Row(
//                 children: [
//                   // SAVE
//                   Expanded(
//                     flex: 2,
//                     child: ElevatedButton(
//                       onPressed: isSaving ? null : saveSchedule,
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: primaryColor,
//                         disabledBackgroundColor: Colors.grey.shade400,
//                         foregroundColor: Colors.white,
//                         elevation: 0,
//                         padding: const EdgeInsets.symmetric(vertical: 15),
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(13),
//                         ),
//                       ),
//                       child: isSaving
//                           ? const SizedBox(
//                               height: 20,
//                               width: 20,
//                               child: CircularProgressIndicator(
//                                 strokeWidth: 2,
//                                 color: Colors.white,
//                               ),
//                             )
//                           : const Row(
//                               mainAxisAlignment: MainAxisAlignment.center,
//                               children: [
//                                 Icon(
//                                   Icons.check_circle_outline,
//                                   color: Colors.white,
//                                   size: 19,
//                                 ),
//                                 SizedBox(width: 7),
//                                 Text(
//                                   "Save Schedule",
//                                   style: TextStyle(
//                                     color: Colors.white,
//                                     fontWeight: FontWeight.bold,
//                                     fontSize: 15,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                     ),
//                   ),

//                   const SizedBox(width: 12),

//                   // CLEAR ALL
//                   Expanded(
//                     flex: 1,
//                     child: OutlinedButton(
//                       onPressed: isSaving ? null : clearAll,
//                       style: OutlinedButton.styleFrom(
//                         foregroundColor: const Color(0xFF42515A),
//                         side: const BorderSide(
//                           color: Color(0xFFD6DEE2),
//                         ),
//                         padding: const EdgeInsets.symmetric(vertical: 15),
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(13),
//                         ),
//                       ),
//                       child: const Text(
//                         "Clear All",
//                         style: TextStyle(
//                           fontWeight: FontWeight.bold,
//                           fontSize: 14,
//                         ),
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),

//       // =================================================
//       // BOTTOM NAVIGATION
//       // =================================================

//       bottomNavigationBar: BottomNavigationBar(
//         currentIndex: selectedIndex,
//         onTap: onItemTapped,
//         type: BottomNavigationBarType.fixed,
//         backgroundColor: Colors.white,
//         selectedItemColor: primaryColor,
//         unselectedItemColor: Colors.blueGrey.shade400,
//         selectedLabelStyle: const TextStyle(
//           fontWeight: FontWeight.w700,
//           fontSize: 11,
//         ),
//         unselectedLabelStyle: const TextStyle(
//           fontSize: 11,
//         ),
//         items: const [
//           BottomNavigationBarItem(
//             icon: Icon(Icons.calendar_today),
//             label: "Schedule",
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.people_outline),
//             label: "Request",
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.school_outlined),
//             label: "Today",
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.add_circle_outline),
//             label: "Subject",
//           ),
//         ],
//       ),
//     );
//   }

//   // =====================================================
//   // INDIVIDUAL SLOT WIDGET
//   // =====================================================

//   Widget _buildSlot(String day, String time) {
//     final String key = "${day}_$time";
//     final String status =
//         scheduleData[key]?["slot_status"]?.toString().toLowerCase() ?? "";
//     final bool isBlocked = status == "red" || status == "yellow";

//     return GestureDetector(
//       behavior: HitTestBehavior.opaque,
//       onTap: () => onSlotTap(day, time),
//       child: Container(
//         height: 47,
//         margin: const EdgeInsets.all(4),
//         decoration: BoxDecoration(
//           color: getSlotColor(day, time),
//           borderRadius: BorderRadius.circular(9),
//           border: Border.all(
//             color: isBlocked
//                 ? Colors.transparent
//                 : selectedKeys.contains(key)
//                     ? availableColor
//                     : const Color(0xFFDCE4E7),
//             width: 1,
//           ),
//           boxShadow: selectedKeys.contains(key) && !isBlocked
//               ? [
//                   BoxShadow(
//                     color: availableColor.withOpacity(0.16),
//                     blurRadius: 4,
//                     offset: const Offset(0, 2),
//                   ),
//                 ]
//               : null,
//         ),
//         child: Center(
//           child: getSlotIcon(day, time),
//         ),
//       ),
//     );
//   }

//   // =====================================================
//   // LEGEND ITEM
//   // =====================================================

//   Widget _legendItem({
//     required Color color,
//     required String label,
//     bool outlined = false,
//   }) {
//     return Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Container(
//           width: 12,
//           height: 12,
//           decoration: BoxDecoration(
//             color: color,
//             shape: BoxShape.circle,
//             border: outlined
//                 ? Border.all(color: const Color(0xFFCBD5DA))
//                 : null,
//           ),
//         ),
//         const SizedBox(width: 6),
//         Text(
//           label,
//           style: const TextStyle(
//             fontSize: 11,
//             fontWeight: FontWeight.w600,
//             color: Color(0xFF53616A),
//           ),
//         ),
//       ],
//     );
//   }
// }

























// import 'dart:convert';

// import 'package:flutter/material.dart';
// import 'package:house_of_tutor/TutorDrawer.dart';
// import 'package:house_of_tutor/TutorStudentRequest.dart';
// import 'package:house_of_tutor/TutorTodayClasses.dart';
// import 'package:house_of_tutor/TutorAddSubject.dart';
// import 'package:house_of_tutor/TutorNotification.dart';
// import 'package:house_of_tutor/services/api_client.dart';

// class TutorHome extends StatefulWidget {
//   const TutorHome({super.key});

//   @override
//   State<TutorHome> createState() => _TutorHomeState();
// }

// class _TutorHomeState extends State<TutorHome> {
  
//   final List<String> days = ["Mon","Tue","Wed","Thu","Fri","Sat","Sun",];

//   final List<String> times = ["8:00-9:00 am","9:00-10:00 am","10:00-11:00 am",
//     "11:00-12:00 pm","12:00-1:00 pm", "1:00-2:00 pm","2:00-3:00 pm","3:00-4:00 pm",
//     "4:00-5:00 pm","5:00-6:00 pm","6:00-7:00 pm","7:00-8:00 pm","8:00-9:00 pm","9:00-10:00 pm",];
  
//   Set<String> selectedKeys = {};//mean schdeule storing
//   Map<String, dynamic> scheduleData = {};

//   bool isLoading = false;
//   bool isSaving = false;
//   int selectedIndex = 0;

//   @override
//   void initState() {
//     super.initState();
//     loadSchedule();
//   }
//   // LOAD SCHEDULE
//   Future<void> loadSchedule() async {
//     if (!mounted) return;
//     setState(() {
//       isLoading = true;
//     });

//     try {
//       final response = await ApiClient.get("/api/Tutor/get-schedule",);
//       if (response.statusCode == 200) {
//         final decoded = jsonDecode(response.body);
//         final Set<String> loadedSelectedKeys = {};
//         final Map<String, dynamic> loadedScheduleData = {};

//         if (decoded is List) {
//           for (final item in decoded) {
//             if (item is! Map) continue;

//             final String day =
//                 item["day"]?.toString().trim() ?? "";

//             final String time =
//                 item["time"]?.toString().trim() ?? "";

//             if (day.isEmpty || time.isEmpty) {
//               continue;
//             }

//             final String key = "${day}_$time";

//             final Map<String, dynamic> scheduleItem =
//                 Map<String, dynamic>.from(item);

//             loadedScheduleData[key] = scheduleItem;

//             final String status =
//                 scheduleItem["slot_status"]
//                         ?.toString()
//                         .toLowerCase() ??
//                     "";

//             // Booked / Rescheduled slots are NOT selected.
//             // Only available slots are selected.
//             if (status != "red" && status != "yellow") {
//               loadedSelectedKeys.add(key);
//             }
//           }
//         }

//         if (!mounted) return;

//         setState(() {
//           selectedKeys = loadedSelectedKeys;
//           scheduleData = loadedScheduleData;
//         });
//       } else {
//         if (!mounted) return;

//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(
//               "Unable to load schedule (${response.statusCode})",
//             ),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             "Error loading schedule: $e",
//           ),
//           backgroundColor: Colors.red,
//         ),
//       );
//     } finally {
//       if (mounted) {
//         setState(() {
//           isLoading = false;
//         });
//       }
//     }
//   }

//   void onSlotTap(String day, String time) {
//     final String key = "${day}_$time";

//     final String status =
//         scheduleData[key]?["slot_status"]
//                 ?.toString()
//                 .toLowerCase() ??
//             "";

//     // BOOKED
//     if (status == "red") {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             "This slot is already booked",
//           ),
//           backgroundColor: Colors.red,
//         ),
//       );
//       return;
//     }

//     // RESCHEDULED
//     if (status == "yellow") {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             "This slot is currently rescheduled",
//           ),
//           backgroundColor: Colors.amber,
//         ),
//       );
//       return;
//     }

//     // SELECT / UNSELECT
//     setState(() {
//       if (selectedKeys.contains(key)) {
//         selectedKeys.remove(key);
//       } else {
//         selectedKeys.add(key);
//       }
//     });
//   }
// //slot color
//   Color getSlotColor(String day, String time) {
//     final String key = "${day}_$time";

//     final String status =
//         scheduleData[key]?["slot_status"]
//                 ?.toString()
//                 .toLowerCase() ??
//             "";

//     // Booked
//     if (status == "red") {
//       return Colors.red;
//     }

//     // Rescheduled
//     if (status == "yellow") {
//       return Colors.amber;
//     }

//     // Available / selected
//     if (selectedKeys.contains(key)) {
//       return Colors.green;
//     }

//     // Empty
//     return Colors.grey.shade300;
//   }
// //sloticon
//   Widget? getSlotIcon(String day, String time) {
//     final String key = "${day}_$time";

//     final String status =
//         scheduleData[key]?["slot_status"]
//                 ?.toString()
//                 .toLowerCase() ??
//             "";

//     if (status == "red") {
//       return const Icon(
//         Icons.lock,
//         color: Colors.white,
//         size: 15,
//       );
//     }

//     if (status == "yellow") {
//       return const Icon(
//         Icons.schedule,
//         color: Colors.white,
//         size: 15,
//       );
//     }

//     if (selectedKeys.contains(key)) {
//       return const Icon(
//         Icons.check,
//         color: Colors.white,
//         size: 16,
//       );
//     }

//     return null;
//   }

//   Future<void> saveSchedule() async {
//     if (isSaving) return;

//     final List<Map<String, String>> slots = [];

//     for (final String key in selectedKeys) {
//       final int separatorIndex = key.indexOf("_");

//       if (separatorIndex == -1) {
//         continue;
//       }

//       final String day =
//           key.substring(0, separatorIndex);

//       final String time =
//           key.substring(separatorIndex + 1);

//       if (day.isEmpty || time.isEmpty) {
//         continue;
//       }

//       // Do not send booked / rescheduled slots
//       final String status =
//           scheduleData[key]?["slot_status"]
//                   ?.toString()
//                   .toLowerCase() ??
//               "";

//       if (status == "red" || status == "yellow") {
//         continue;
//       }

//       slots.add({
//         "day": day,
//         "time": time,
//       });
//     }

//     // VALIDATION
//     if (slots.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             "Please select at least one available slot",
//           ),
//           backgroundColor: Colors.orange,
//         ),
//       );
//       return;
//     }

//     final Map<String, dynamic> body = {
//       "slots": slots,
//     };

//     setState(() {
//       isSaving = true;
//     });

//     try {
//       final response = await ApiClient.post(
//         "/api/Tutor/save-schedule",
//         body,
//       );

//       if (response.statusCode == 200) {
//         if (!mounted) return;

//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text(
//               "Schedule Saved Successfully",
//             ),
//             backgroundColor: Colors.green,
//           ),
//         );

//         await loadSchedule();
//       } else {
//         if (!mounted) return;

//         String message = "Failed to save schedule";

//         try {
//           if (response.body.isNotEmpty) {
//             final decoded = jsonDecode(response.body);

//             if (decoded is Map) {
//               if (decoded["message"] != null) {
//                 message =
//                     decoded["message"].toString();
//               } else if (decoded["error"] != null) {
//                 message =
//                     decoded["error"].toString();
//               } else if (decoded["title"] != null) {
//                 message =
//                     decoded["title"].toString();
//               }
//             } else if (decoded is String) {
//               message = decoded;
//             }
//           }
//         } catch (_) {
//           if (response.body.isNotEmpty) {
//             message = response.body;
//           }
//         }

//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(
//               "$message\nStatus: ${response.statusCode}",
//             ),
//             backgroundColor: Colors.red,
//             duration: const Duration(seconds: 4),
//           ),
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             "Error saving schedule: $e",
//           ),
//           backgroundColor: Colors.red,
//           duration: const Duration(seconds: 4),
//         ),
//       );
//     } finally {
//       if (mounted) {
//         setState(() {
//           isSaving = false;
//         });
//       }
//     }
//   }

//   void clearAll() {
//     if (isSaving) return;

//     setState(() {
//       selectedKeys.clear();
//     });

//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(
//         content: Text(
//           "Selected slots cleared",
//         ),
//         duration: Duration(seconds: 1),
//       ),
//     );
//   }
//   void openNotifications() {
//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (_) => TutorNotification(),
//       ),
//     );
//   }

//   // BOTTOM NAVIGATION
//   void onItemTapped(int index) {
//     setState(() {
//       selectedIndex = index;
//     });

//     switch (index) {
//       case 0:
//         // Schedule (Current Screen)
//         break;
//       case 1:
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => const TutorStudentRequest(),
//           ),
//         );
//         break;
//       case 2:
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => const TutorTodayClasses(),
//           ),
//         );
//         break;
//       case 3:
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => const TutorAddSubject(),
//           ),
//         );
//         break;
//     }
//   }

//   Widget buildLogo() {
//     return Image.asset(
//       "assets/images/logo.png",
//       height: 34,
//       width: 34,
//       fit: BoxFit.contain,
//       errorBuilder: (
//         context,
//         error,
//         stackTrace,
//       ) {
//         return Container(
//           height: 34,
//           width: 34,
//           decoration: BoxDecoration(
//             color: Colors.teal.shade50,
//             borderRadius: BorderRadius.circular(8),
//           ),
//           child: const Icon(
//             Icons.school,
//             color: Color(0xFF00695C),
//             size: 23,
//           ),
//         );
//       },
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFFF5F7FA),

//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         centerTitle: true,

//         // MENU
//         leading: Builder(
//           builder: (context) {
//             return IconButton(
//               icon: const Icon(
//                 Icons.menu,
//                 color: Colors.black87,
//               ),
//               onPressed: () {
//                 Scaffold.of(context).openDrawer();
//               },
//             );
//           },
//         ),

//         // LOGO + TITLE
//         title: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             buildLogo(),

//             const SizedBox(width: 8),

//             const Text(
//               "House of Tutor",
//               style: TextStyle(
//                 color: Colors.black87,
//                 fontSize: 18,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//           ],
//         ),

//         // NOTIFICATION
//         actions: [
//           IconButton(
//             tooltip: "Notifications",
//             icon: const Icon(
//               Icons.notifications_none,
//               color: Colors.black87,
//               size: 27,
//             ),
//             onPressed: openNotifications,
//           ),
//         ],
//       ),

//       drawer: const TutorDrawer(),
// //body
//       body: SafeArea(
//         child: Column(
//           children: [
//             const SizedBox(height: 15),

//             // TITLE
//             Padding(
//               padding: const EdgeInsets.symmetric(
//                 horizontal: 16,
//               ),
//               child: Column(
//                 crossAxisAlignment:
//                     CrossAxisAlignment.start,
//                 children: [
//                   const Text(
//                     "Select Availability",
//                     style: TextStyle(
//                       fontSize: 22,
//                       fontWeight: FontWeight.bold,
//                       color: Colors.black87,
//                     ),
//                   ),
//                   const SizedBox(height: 4),
//                   Text(
//                     "Tap slots to update your weekly teaching schedule.",
//                     style: TextStyle(
//                       fontSize: 13,
//                       color: Colors.grey.shade600,
//                     ),
//                   ),
//                 ],
//               ),
//             ),

//             const SizedBox(height: 15),

//             Padding(
//               padding: const EdgeInsets.symmetric(
//                 horizontal: 10,
//               ),
//               child: Row(
//                 mainAxisAlignment:
//                     MainAxisAlignment.center,
//                 children: [
//                   _legendItem(
//                     color: Colors.green,
//                     label: "Available",
//                   ),
//                   const SizedBox(width: 13),
//                   _legendItem(
//                     color: Colors.red,
//                     label: "Booked",
//                   ),
//                   const SizedBox(width: 13),
//                   _legendItem(
//                     color: Colors.amber,
//                     label: "Rescheduled",
//                   ),
//                 ],
//               ),
//             ),

//             const SizedBox(height: 14),

//             Expanded(
//               child: Padding(
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 10,
//                 ),
//                 child: Container(
//                   decoration: BoxDecoration(
//                     color: Colors.white,
//                     borderRadius:
//                         BorderRadius.circular(16),
//                     border: Border.all(
//                       color: Colors.grey.shade200,
//                     ),
//                     boxShadow: [
//                       BoxShadow(
//                         color: Colors.black
//                             .withOpacity(0.03),
//                         blurRadius: 8,
//                         offset: const Offset(0, 2),
//                       ),
//                     ],
//                   ),
//                   child: ClipRRect(
//                     borderRadius:
//                         BorderRadius.circular(16),
//                     child: isLoading
//                         ? const Center(
//                             child:
//                                 CircularProgressIndicator(
//                               color: Color(0xFF009688),
//                             ),
//                           )
//                         : LayoutBuilder(
//                             builder:
//                                 (context, constraints) {
//                               final double totalWidth =
//                                   constraints.maxWidth;

//                               final double timeWidth =
//                                   totalWidth * 0.19;

//                               final double dayWidth =
//                                   (totalWidth -
//                                           timeWidth) /
//                                       7;

//                               return SingleChildScrollView(
//                                 scrollDirection:
//                                     Axis.vertical,
//                                 child: Table(
//                                   border:
//                                       TableBorder.all(
//                                     color: Colors
//                                         .grey
//                                         .shade200,
//                                     width: 0.8,
//                                   ),
//                                   columnWidths: {
//                                     0: FixedColumnWidth(
//                                       timeWidth,
//                                     ),
//                                     1: FixedColumnWidth(
//                                       dayWidth,
//                                     ),
//                                     2: FixedColumnWidth(
//                                       dayWidth,
//                                     ),
//                                     3: FixedColumnWidth(
//                                       dayWidth,
//                                     ),
//                                     4: FixedColumnWidth(
//                                       dayWidth,
//                                     ),
//                                     5: FixedColumnWidth(
//                                       dayWidth,
//                                     ),
//                                     6: FixedColumnWidth(
//                                       dayWidth,
//                                     ),
//                                     7: FixedColumnWidth(
//                                       dayWidth,
//                                     ),
//                                   },

//                                   children: [
//                                     // HEADER
//                                     TableRow(
//                                       decoration:
//                                           const BoxDecoration(
//                                         color:
//                                             Color(0xFFFAFAFA),
//                                       ),
//                                       children: [
//                                         const SizedBox(
//                                           height: 45,
//                                         ),
//                                         ...days.map(
//                                           (day) {
//                                             return Container(
//                                               height: 45,
//                                               alignment:
//                                                   Alignment
//                                                       .center,
//                                               child: Text(
//                                                 day,
//                                                 style:
//                                                     const TextStyle(
//                                                   fontWeight:
//                                                       FontWeight
//                                                           .bold,
//                                                   fontSize: 11,
//                                                   color:
//                                                       Colors
//                                                           .black87,
//                                                 ),
//                                               ),
//                                             );
//                                           },
//                                         ),
//                                       ],
//                                     ),

//                                     // TIME ROWS
//                                     ...times.map(
//                                       (time) {
//                                         return TableRow(
//                                           children: [
//                                             // TIME
//                                             Container(
//                                               height: 46,
//                                               padding:
//                                                   const EdgeInsets
//                                                       .symmetric(
//                                                 horizontal: 3,
//                                               ),
//                                               alignment:
//                                                   Alignment
//                                                       .center,
//                                               child: Text(
//                                                 time,
//                                                 textAlign:
//                                                     TextAlign
//                                                         .center,
//                                                 style:
//                                                     const TextStyle(
//                                                   fontSize: 8.5,
//                                                   color:
//                                                       Colors
//                                                           .black54,
//                                                 ),
//                                               ),
//                                             ),

//                                             // DAYS
//                                             ...days.map(
//                                               (day) {
//                                                 return _buildSlot(
//                                                   day,
//                                                   time,
//                                                 );
//                                               },
//                                             ),
//                                           ],
//                                         );
//                                       },
//                                     ).toList(),
//                                   ],
//                                 ),
//                               );
//                             },
//                           ),
//                   ),
//                 ),
//               ),
//             ),

//             const SizedBox(height: 14),

//             Padding(
//               padding: const EdgeInsets.fromLTRB(
//                 16,
//                 0,
//                 16,
//                 14,
//               ),
//               child: Row(
//                 children: [
//                   // SAVE
//                   Expanded(
//                     flex: 2,
//                     child: ElevatedButton(
//                       onPressed:
//                           isSaving ? null : saveSchedule,
//                       style:
//                           ElevatedButton.styleFrom(
//                         backgroundColor:
//                             const Color(0xFF009688),
//                         disabledBackgroundColor:
//                             Colors.grey.shade400,
//                         elevation: 0,
//                         padding:
//                             const EdgeInsets.symmetric(
//                           vertical: 14,
//                         ),
//                         shape:
//                             RoundedRectangleBorder(
//                           borderRadius:
//                               BorderRadius.circular(
//                             12,
//                           ),
//                         ),
//                       ),
//                       child: isSaving
//                           ? const SizedBox(
//                               height: 20,
//                               width: 20,
//                               child:
//                                   CircularProgressIndicator(
//                                 strokeWidth: 2,
//                                 color: Colors.white,
//                               ),
//                             )
//                           : const Row(
//                               mainAxisAlignment:
//                                   MainAxisAlignment
//                                       .center,
//                               children: [
//                                 Icon(
//                                   Icons
//                                       .check_circle_outline,
//                                   color: Colors.white,
//                                   size: 18,
//                                 ),
//                                 SizedBox(width: 6),
//                                 Text(
//                                   "Save Schedule",
//                                   style: TextStyle(
//                                     color: Colors.white,
//                                     fontWeight:
//                                         FontWeight.bold,
//                                     fontSize: 15,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                     ),
//                   ),

//                   const SizedBox(width: 12),

//                   // CLEAR ALL
//                   Expanded(
//                     flex: 1,
//                     child: OutlinedButton(
//                       onPressed:
//                           isSaving ? null : clearAll,
//                       style:
//                           OutlinedButton.styleFrom(
//                         side: BorderSide(
//                           color:
//                               Colors.grey.shade300,
//                         ),
//                         padding:
//                             const EdgeInsets.symmetric(
//                           vertical: 14,
//                         ),
//                         shape:
//                             RoundedRectangleBorder(
//                           borderRadius:
//                               BorderRadius.circular(
//                             12,
//                           ),
//                         ),
//                       ),
//                       child: const Text(
//                         "Clear All",
//                         style: TextStyle(
//                           color: Colors.black87,
//                           fontWeight:
//                               FontWeight.bold,
//                           fontSize: 15,
//                         ),
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),

//       bottomNavigationBar:
//           BottomNavigationBar(
//         currentIndex: selectedIndex,
//         onTap: onItemTapped,
//         type: BottomNavigationBarType.fixed,
//         selectedItemColor:
//             const Color(0xFF009688),
//         unselectedItemColor:
//             Colors.grey,
//         items: const [
//           BottomNavigationBarItem(
//             icon: Icon(
//               Icons.calendar_today,
//             ),
//             label: "Schedule",
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(
//               Icons.people_outline,
//             ),
//             label: "Request",
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(
//               Icons.school_outlined,
//             ),
//             label: "Today",
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(
//               Icons.add_circle_outline,
//             ),
//             label: "Subject",
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildSlot(String day, String time) {
//     return GestureDetector(
//       behavior: HitTestBehavior.opaque,
//       onTap: () => onSlotTap(day, time),
//       child: Container(
//         height: 46,
//         margin: const EdgeInsets.all(2),
//         decoration: BoxDecoration(
//           color: getSlotColor(day, time),
//           borderRadius:
//               BorderRadius.circular(5),
//         ),
//         child: Center(
//           child: getSlotIcon(day, time),
//         ),
//       ),
//     );
//   }

//   Widget _legendItem({
//     required Color color,
//     required String label,
//   }) {
//     return Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Container(
//           width: 12,
//           height: 12,
//           decoration: BoxDecoration(
//             color: color,
//             shape: BoxShape.circle,
//           ),
//         ),
//         const SizedBox(width: 5),
//         Text(
//           label,
//           style: const TextStyle(
//             fontSize: 11,
//           ),
//         ),
//       ],
//     );
//   }
// }