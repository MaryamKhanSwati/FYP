import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:house_of_tutor/StudentAddCourses.dart';
import 'package:house_of_tutor/StudentAddFriend.dart';
import 'package:house_of_tutor/StudentAllClasses.dart';
import 'package:house_of_tutor/StudentCourses.dart';
import 'package:house_of_tutor/StudentDrawer.dart';
import 'package:house_of_tutor/StudentNotfications.dart';
import 'package:house_of_tutor/services/api_client.dart';

class StudentHome extends StatefulWidget {
  const StudentHome({super.key});

  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  // ============================================================
  // THEME COLORS
  // ============================================================

  static const Color _teal = Color(0xFF0F766E);
  static const Color _tealSoft = Color(0xFFE6F4F1);
  static const Color _bg = Color(0xFFF4F7F6);
  static const Color _ink = Color(0xFF16302B);
  static const Color _muted = Color(0xFF6B7F7A);
  static const Color _line = Color(0xFFE3ECEA);

  // Slot colors
  static const Color _freeFill = Color(0xFFE8F5EE);
  static const Color _freeBorder = Color(0xFFBFE3CF);
  static const Color _classFill = Color(0xFFFDE8E8);
  static const Color _classBorder = Color(0xFFF6C4C4);
  static const Color _classIcon = Color(0xFFDC2626);
  static const Color _rescheduleFill = Color(0xFFFEF3D6);
  static const Color _rescheduleBorder = Color(0xFFF5DB9A);
  static const Color _rescheduleIcon = Color(0xFFB45309);

  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

  int selectedIndex = 0;

  bool loading = true;
  bool saving = false;

  final List<String> days = [
    "Mon",
    "Tue",
    "Wed",
    "Thu",
    "Fri",
    "Sat",
    "Sun",
  ];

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

  // ============================================================
  // SLOT STATUS
  //
  // green  = Available
  // red    = Normal Class
  // yellow = Re-Schedule / Pre-Schedule
  // ============================================================

  final Map<String, String> slotStatuses = {};

  // Only green slots can be selected for availability.
  final Set<String> selectedSlots = {};

  // ============================================================
  // HELPERS
  // ============================================================

  String normalizeDay(String day) {
    final value = day.trim().toLowerCase();

    if (value.startsWith("mon")) return "Mon";
    if (value.startsWith("tue")) return "Tue";
    if (value.startsWith("wed")) return "Wed";
    if (value.startsWith("thu")) return "Thu";
    if (value.startsWith("fri")) return "Fri";
    if (value.startsWith("sat")) return "Sat";
    if (value.startsWith("sun")) return "Sun";

    return day.trim();
  }

  String normalizeTime(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll("–", "-")
        .replaceAll("—", "-")
        .replaceAll(RegExp(r'\s+'), "");
  }

  // FIX: time is now normalized inside the key, so keys from the
  // server and keys from the grid always match.
  String slotKey(String day, String time) {
    return "${normalizeDay(day)}_${normalizeTime(time)}";
  }

  // Converts a normalized time back to the original label
  // (example: "8:00-9:00am" -> "8:00-9:00 am") before saving.
  String originalTimeLabel(String normalized) {
    for (final t in times) {
      if (normalizeTime(t) == normalized) return t;
    }
    return normalized;
  }

  void showMessage(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          backgroundColor: error ? const Color(0xFFB91C1C) : _teal,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  bool isBookedSlot(String day, String time) {
    final status = slotStatuses[slotKey(day, time)] ?? "green";
    return status == "red" || status == "yellow";
  }

  bool isAvailableSlot(String day, String time) {
    return !isBookedSlot(day, time);
  }

  // ============================================================
  // COUNTS
  // ============================================================

  int get selectedCount => selectedSlots.length;

  int get freeCount {
    return slotStatuses.values.where((s) => s == "green").length;
  }

  int get bookedCount {
    return slotStatuses.values
        .where((s) => s == "red" || s == "yellow")
        .length;
  }

  // ============================================================
  // CHECK DAY / TIME SELECTION
  // ============================================================

  bool isDaySelected(String day) {
    final availableTimes = times.where((time) => isAvailableSlot(day, time));

    if (availableTimes.isEmpty) return false;

    return availableTimes.every(
      (time) => selectedSlots.contains(slotKey(day, time)),
    );
  }

  bool isTimeSelected(String time) {
    final availableDays = days.where((day) => isAvailableSlot(day, time));

    if (availableDays.isEmpty) return false;

    return availableDays.every(
      (day) => selectedSlots.contains(slotKey(day, time)),
    );
  }

  @override
  void initState() {
    super.initState();
    fetchSchedule();
  }

  // ============================================================
  // FETCH STUDENT SCHEDULE
  // ============================================================

  Future<void> fetchSchedule({bool silent = false}) async {
    if (!mounted) return;

    if (!silent) {
      setState(() {
        loading = true;
      });
    }

    try {
      final response = await ApiClient.get(
        "/api/Student/get-student-schedules",
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));

        final Map<String, String> loadedStatuses = {};
        final Set<String> loadedSelected = {};

        if (data is List) {
          for (var item in data) {
            if (item is! Map) continue;

            final day = normalizeDay(item["day"]?.toString() ?? "");
            final time = normalizeTime(item["time"]?.toString() ?? "");

            if (day.isEmpty || time.isEmpty) continue;

            final key = slotKey(day, time);

            String status =
                item["slot_status"]?.toString().toLowerCase() ?? "green";

            if (!["green", "red", "yellow"].contains(status)) {
              status = "green";
            }

            loadedStatuses[key] = status;

            // Only free slots are selectable.
            // Existing booked slots remain protected.
            if (status == "green") {
              loadedSelected.add(key);
            }
          }
        }

        if (!mounted) return;

        setState(() {
          slotStatuses
            ..clear()
            ..addAll(loadedStatuses);

          selectedSlots
            ..clear()
            ..addAll(loadedSelected);
        });
      } else {
        showMessage(
          "Unable to load schedule (${response.statusCode})",
          error: true,
        );
      }
    } catch (e) {
      showMessage("Error: $e", error: true);
    }

    if (mounted && !silent) {
      setState(() {
        loading = false;
      });
    }
  }

  // ============================================================
  // SAVE STUDENT SCHEDULE
  // ============================================================

  Future<void> saveSchedule() async {
    if (saving) return;

    if (selectedSlots.isEmpty) {
      showMessage("Please select available schedule slots");
      return;
    }

    setState(() {
      saving = true;
    });

    try {
      final List<Map<String, dynamic>> slots = [];

      for (final key in selectedSlots) {
        final parts = key.split("_");

        if (parts.length >= 2) {
          slots.add({
            "day": parts[0],
            "time": originalTimeLabel(parts.sublist(1).join("_")),
          });
        }
      }

      final body = {
        "slots": slots,
      };

      final response = await ApiClient.post(
        "/api/Student/save-student-schedule",
        body,
      );

      if (response.statusCode == 200) {
        showMessage("Schedule saved successfully");
        await fetchSchedule(silent: true);
      } else {
        String errorMessage = "Save failed";

        try {
          final data = jsonDecode(utf8.decode(response.bodyBytes));

          if (data is Map) {
            errorMessage = data["error"]?.toString() ??
                data["message"]?.toString() ??
                "Save failed";
          }
        } catch (_) {
          if (response.body.isNotEmpty) {
            errorMessage = response.body;
          }
        }

        showMessage(errorMessage, error: true);
      }
    } catch (e) {
      showMessage("Error: $e", error: true);
    }

    if (mounted) {
      setState(() {
        saving = false;
      });
    }
  }

  // ============================================================
  // SELECTION ACTIONS
  // ============================================================

  void selectSlot(String day, String time) {
    if (saving) return;

    // Booked slots cannot be changed.
    if (!isAvailableSlot(day, time)) return;

    final key = slotKey(day, time);

    setState(() {
      if (selectedSlots.contains(key)) {
        selectedSlots.remove(key);
      } else {
        selectedSlots.add(key);
      }
    });
  }

  void selectDay(String day) {
    if (saving) return;

    final availableTimes =
        times.where((time) => isAvailableSlot(day, time)).toList();

    if (availableTimes.isEmpty) return;

    final allSelected = availableTimes.every(
      (time) => selectedSlots.contains(slotKey(day, time)),
    );

    setState(() {
      for (final time in availableTimes) {
        final key = slotKey(day, time);

        if (allSelected) {
          selectedSlots.remove(key);
        } else {
          selectedSlots.add(key);
        }
      }
    });
  }

  void selectTime(String time) {
    if (saving) return;

    final availableDays =
        days.where((day) => isAvailableSlot(day, time)).toList();

    if (availableDays.isEmpty) return;

    final allSelected = availableDays.every(
      (day) => selectedSlots.contains(slotKey(day, time)),
    );

    setState(() {
      for (final day in availableDays) {
        final key = slotKey(day, time);

        if (allSelected) {
          selectedSlots.remove(key);
        } else {
          selectedSlots.add(key);
        }
      }
    });
  }

  void clearAllSlots() {
    if (saving) return;

    setState(() {
      selectedSlots.clear();
    });
  }

  // ============================================================
  // NAVIGATION
  // ============================================================

  void onTapBottom(int index) {
    setState(() {
      selectedIndex = index;
    });

    if (index == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const StudentAddCourses()),
      );
    } else if (index == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const StudentCourses()),
      );
    } else if (index == 3) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const StudentAllClasses()),
      );
    }
  }

  void openAddFriend() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const StudentAddFriend()),
    );
  }

  // ============================================================
  // UI PIECES
  // ============================================================

  // Top summary card
  Widget buildSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _teal,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Manage availability",
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            "Choose the time slots you are free to learn.",
            style: TextStyle(
              color: Color(0xCCFFFFFF),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0x26FFFFFF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                buildStat(selectedCount, "Selected"),
                buildStatDivider(),
                buildStat(freeCount, "Free"),
                buildStatDivider(),
                buildStat(bookedCount, "Booked"),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildStat(int value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            "$value",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xB3FFFFFF),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildStatDivider() {
    return Container(
      width: 1,
      height: 28,
      color: const Color(0x33FFFFFF),
    );
  }

  // Legend chip
  Widget buildLegend(Color fill, Color border, String label, {bool check = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 16,
          width: 16,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: border, width: 1.2),
          ),
          child: check
              ? const Icon(Icons.check, color: Colors.white, size: 11)
              : null,
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: _ink,
          ),
        ),
      ],
    );
  }

  Widget buildLegendRow() {
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        buildLegend(_teal, _teal, "Selected", check: true),
        buildLegend(_freeFill, _freeBorder, "Available"),
        buildLegend(_classFill, _classBorder, "Class"),
        buildLegend(_rescheduleFill, _rescheduleBorder, "Re/Pre-schedule"),
      ],
    );
  }

  // Day header chip
  Widget buildDayHeader(String day) {
    final bool daySelected = isDaySelected(day);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => selectDay(day),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2.5, 0, 2.5, 6),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: daySelected ? _teal : _tealSoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              day,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: daySelected ? Colors.white : _teal,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Time label cell
  Widget buildTimeCell(String time) {
    final bool timeSelected = isTimeSelected(time);

    // "8:00-9:00 am" -> start "8:00", end "9:00 am"
    final parts = time.split("-");
    final String start = parts.first.trim();
    final String end = parts.length > 1 ? parts[1].trim() : "";

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => selectTime(time),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 2.5, 4, 2.5),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 5),
          decoration: BoxDecoration(
            color: timeSelected ? _tealSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                start,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: timeSelected ? _teal : _ink,
                ),
              ),
              Text(
                end,
                style: const TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w600,
                  color: _muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Single slot cell
  Widget buildSlot(String day, String time) {
    final key = slotKey(day, time);
    final String status = slotStatuses[key] ?? "green";
    final bool booked = status == "red" || status == "yellow";
    final bool selected = selectedSlots.contains(key);

    Color fill;
    Color border;
    Widget? icon;

    if (status == "red") {
      fill = _classFill;
      border = _classBorder;
      icon = const Icon(Icons.lock_outline, color: _classIcon, size: 14);
    } else if (status == "yellow") {
      fill = _rescheduleFill;
      border = _rescheduleBorder;
      icon = const Icon(Icons.event_repeat, color: _rescheduleIcon, size: 14);
    } else if (selected) {
      fill = _teal;
      border = _teal;
      icon = const Icon(Icons.check, color: Colors.white, size: 16);
    } else {
      fill = _freeFill;
      border = _freeBorder;
      icon = null;
    }

    return Padding(
      padding: const EdgeInsets.all(2.5),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: booked ? null : () => selectSlot(day, time),
        child: AspectRatio(
          aspectRatio: 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: border, width: 1.2),
            ),
            child: icon == null ? null : Center(child: icon),
          ),
        ),
      ),
    );
  }

  // Schedule grid card
  Widget buildScheduleCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Row(
              children: [
                const Text(
                  "Weekly schedule",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Tap a day or time to select all",
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: _muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            columnWidths: const {
              0: FixedColumnWidth(46),
              1: FlexColumnWidth(),
              2: FlexColumnWidth(),
              3: FlexColumnWidth(),
              4: FlexColumnWidth(),
              5: FlexColumnWidth(),
              6: FlexColumnWidth(),
              7: FlexColumnWidth(),
            },
            children: [
              TableRow(
                children: [
                  const SizedBox(),
                  ...days.map(buildDayHeader),
                ],
              ),
              ...times.map((time) {
                return TableRow(
                  children: [
                    buildTimeCell(time),
                    ...days.map((day) => buildSlot(day, time)),
                  ],
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  // Bottom action bar
  Widget buildActionBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: _ink,
                side: const BorderSide(color: Color(0xFFCFDAD7)),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: saving ? null : clearAllSlots,
              child: const Text(
                "Clear all",
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _teal,
                disabledBackgroundColor: _teal.withAlpha(150),
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: saving ? null : saveSchedule,
              child: saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.2,
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_outline,
                            color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          "Save schedule",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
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

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: scaffoldKey,
      backgroundColor: _bg,

      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded, color: _ink),
          onPressed: () {
            scaffoldKey.currentState!.openDrawer();
          },
        ),
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              "assets/images/logo.png",
              height: 30,
            ),
            const SizedBox(width: 8),
            const Text(
              "House of Tutor",
              style: TextStyle(
                color: _ink,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1_outlined, color: _ink),
            onPressed: openAddFriend,
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded, color: _ink),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const StudentNotfications(),
                ),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: _line),
        ),
      ),

      drawer: const StudentDrawer(),

      body: loading
          ? const Center(
              child: CircularProgressIndicator(color: _teal),
            )
          : SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: RefreshIndicator(
                      color: _teal,
                      onRefresh: () => fetchSchedule(silent: true),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            buildSummaryCard(),
                            const SizedBox(height: 16),
                            buildLegendRow(),
                            const SizedBox(height: 14),
                            buildScheduleCard(),
                          ],
                        ),
                      ),
                    ),
                  ),
                  buildActionBar(),
                ],
              ),
            ),

      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: _line)),
        ),
        child: BottomNavigationBar(
          currentIndex: selectedIndex,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          elevation: 0,
          selectedItemColor: _teal,
          unselectedItemColor: const Color(0xFF93A5A1),
          selectedLabelStyle: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
          onTap: onTapBottom,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today_outlined),
              activeIcon: Icon(Icons.calendar_today),
              label: "Schedule",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.add_box_outlined),
              activeIcon: Icon(Icons.add_box),
              label: "Add courses",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.menu_book_outlined),
              activeIcon: Icon(Icons.menu_book),
              label: "My courses",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.class_outlined),
              activeIcon: Icon(Icons.class_),
              label: "Classes",
            ),
          ],
        ),
      ),
    );
  }
}




















































// import 'dart:convert';

// import 'package:flutter/material.dart';
// import 'package:house_of_tutor/StudentAddCourses.dart';
// import 'package:house_of_tutor/StudentAddFriend.dart';
// import 'package:house_of_tutor/StudentAllClasses.dart';
// import 'package:house_of_tutor/StudentCourses.dart';
// import 'package:house_of_tutor/StudentDrawer.dart';
// import 'package:house_of_tutor/StudentNotfications.dart';
// import 'package:house_of_tutor/services/api_client.dart';

// class StudentHome extends StatefulWidget {
//   const StudentHome({super.key});

//   @override
//   State<StudentHome> createState() => _StudentHomeState();
// }

// class _StudentHomeState extends State<StudentHome> {
//   final GlobalKey<ScaffoldState> scaffoldKey =
//       GlobalKey<ScaffoldState>();

//   int selectedIndex = 0;

//   bool loading = true;
//   bool saving = false;

//   final List<String> days = [
//     "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun",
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

//   // ============================================================
//   // SLOT STATUS
//   //
//   // green  = Available
//   // red    = Normal Class
//   // yellow = Re-Schedule / Pre-Schedule
//   // ============================================================

//   final Map<String, String> slotStatuses = {};

//   // Only green slots can be selected for availability.
//   final Set<String> selectedSlots = {};

//   String slotKey(String day, String time) {
//     return "${normalizeDay(day)}_$time";
//   }

//   String normalizeDay(String day) {
//     final value = day.trim().toLowerCase();

//     if (value.startsWith("mon")) return "Mon";
//     if (value.startsWith("tue")) return "Tue";
//     if (value.startsWith("wed")) return "Wed";
//     if (value.startsWith("thu")) return "Thu";
//     if (value.startsWith("fri")) return "Fri";
//     if (value.startsWith("sat")) return "Sat";
//     if (value.startsWith("sun")) return "Sun";

//     return day.trim();
//   }

//   // ============================================================
//   // GET SLOT COLOR
//   // ============================================================

//   Color getSlotColor(String day, String time) {
//     final key = slotKey(day, time);
//     final status = slotStatuses[key] ?? "green";

//     switch (status) {
//       case "red":
//         return Colors.red;

//       case "yellow":
//         return Colors.amber;

//       case "green":
//       default:
//         return Colors.green;
//     }
//   }

//   bool isBookedSlot(String day, String time) {
//     final status = slotStatuses[slotKey(day, time)] ?? "green";

//     return status == "red" || status == "yellow";
//   }

//   bool isAvailableSlot(String day, String time) {
//     return !isBookedSlot(day, time);
//   }

//   // ============================================================
//   // SELECTED COUNT
//   // ============================================================

//   int get selectedCount => selectedSlots.length;

//   int get freeCount {
//     return slotStatuses.values.where((s) => s == "green").length;
//   }

//   // ============================================================
//   // CHECK DAY SELECTION
//   // ============================================================

//   bool isDaySelected(String day) {
//     final availableTimes = times.where(
//       (time) => isAvailableSlot(day, time),
//     );

//     if (availableTimes.isEmpty) return false;

//     return availableTimes.every(
//       (time) => selectedSlots.contains(slotKey(day, time)),
//     );
//   }

//   // ============================================================
//   // CHECK TIME SELECTION
//   // ============================================================

//   bool isTimeSelected(String time) {
//     final availableDays = days.where(
//       (day) => isAvailableSlot(day, time),
//     );

//     if (availableDays.isEmpty) return false;

//     return availableDays.every(
//       (day) => selectedSlots.contains(slotKey(day, time)),
//     );
//   }

//   @override
//   void initState() {
//     super.initState();
//     fetchSchedule();
//   }

//   // ============================================================
//   // FETCH STUDENT SCHEDULE
//   // ============================================================

//   Future<void> fetchSchedule() async {
//     if (!mounted) return;

//     setState(() {
//       loading = true;
//     });

//     try {
//       final response = await ApiClient.get(
//         "/api/Student/get-student-schedules",
//       );

//       if (response.statusCode == 200) {
//         final data = jsonDecode(
//           utf8.decode(response.bodyBytes),
//         );

//         final Map<String, String> loadedStatuses = {};
//         final Set<String> loadedSelected = {};

//         if (data is List) {
//           for (var item in data) {
//             if (item is! Map) continue;

//             final day = normalizeDay(
//               item["day"]?.toString() ?? "",
//             );

//             final time = normalizeTime(
//               item["time"]?.toString() ?? "",
//             );

//             if (day.isEmpty || time.isEmpty) continue;

//             final key = slotKey(day, time);

//             String status =
//                 item["slot_status"]?.toString().toLowerCase() ??
//                 "green";

//             if (!["green", "red", "yellow"].contains(status)) {
//               status = "green";
//             }

//             loadedStatuses[key] = status;

//             // Only free slots are selectable.
//             // Existing booked slots remain protected.
//             if (status == "green") {
//               loadedSelected.add(key);
//             }
//           }
//         }

//         if (!mounted) return;

//         setState(() {
//           slotStatuses
//             ..clear()
//             ..addAll(loadedStatuses);

//           selectedSlots
//             ..clear()
//             ..addAll(loadedSelected);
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
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text("Error: $e"),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     }

//     if (mounted) {
//       setState(() {
//         loading = false;
//       });
//     }
//   }

//   // ============================================================
//   // NORMALIZE TIME
//   // ============================================================

//   String normalizeTime(String value) {
//     return value
//         .trim()
//         .toLowerCase()
//         .replaceAll("–", "-")
//         .replaceAll("—", "-")
//         .replaceAll(RegExp(r'\s+'), "");
//   }

//   // ============================================================
//   // SAVE STUDENT SCHEDULE
//   // ============================================================

//   Future<void> saveSchedule() async {
//     if (saving) return;

//     if (selectedSlots.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text("Please select available schedule slots"),
//         ),
//       );
//       return;
//     }

//     setState(() {
//       saving = true;
//     });

//     try {
//       List<Map<String, dynamic>> slots = [];

//       for (final key in selectedSlots) {
//         final parts = key.split("_");

//         if (parts.length >= 2) {
//           slots.add({
//             "day": parts[0],
//             "time": parts.sublist(1).join("_"),
//           });
//         }
//       }

//       final body = {
//         "slots": slots,
//       };

//       final response = await ApiClient.post(
//         "/api/Student/save-student-schedule",
//         body,
//       );

//       if (response.statusCode == 200) {
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(
//               content: Text("Schedule Saved Successfully"),
//               backgroundColor: Colors.green,
//             ),
//           );
//         }

//         await fetchSchedule();
//       } else {
//         String errorMessage = "Save Failed";

//         try {
//           final data = jsonDecode(
//             utf8.decode(response.bodyBytes),
//           );

//           if (data is Map) {
//             errorMessage =
//                 data["error"]?.toString() ??
//                 data["message"]?.toString() ??
//                 "Save Failed";
//           }
//         } catch (_) {
//           if (response.body.isNotEmpty) {
//             errorMessage = response.body;
//           }
//         }

//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text(errorMessage),
//               backgroundColor: Colors.red,
//             ),
//           );
//         }
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text("Error: $e"),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     }

//     if (mounted) {
//       setState(() {
//         saving = false;
//       });
//     }
//   }

//   // ============================================================
//   // SELECT INDIVIDUAL SLOT
//   // ============================================================

//   void selectSlot(String day, String time) {
//     if (saving) return;

//     // Booked slots cannot be changed.
//     if (!isAvailableSlot(day, time)) return;

//     final key = slotKey(day, time);

//     setState(() {
//       if (selectedSlots.contains(key)) {
//         selectedSlots.remove(key);
//       } else {
//         selectedSlots.add(key);
//       }
//     });
//   }

//   // ============================================================
//   // SELECT ALL FREE SLOTS OF A DAY
//   // ============================================================

//   void selectDay(String day) {
//     if (saving) return;

//     final availableTimes = times.where(
//       (time) => isAvailableSlot(day, time),
//     );

//     if (availableTimes.isEmpty) return;

//     final allSelected = availableTimes.every(
//       (time) => selectedSlots.contains(slotKey(day, time)),
//     );

//     setState(() {
//       for (final time in availableTimes) {
//         final key = slotKey(day, time);

//         if (allSelected) {
//           selectedSlots.remove(key);
//         } else {
//           selectedSlots.add(key);
//         }
//       }
//     });
//   }

//   // ============================================================
//   // SELECT SAME TIME FOR ALL DAYS
//   // ============================================================

//   void selectTime(String time) {
//     if (saving) return;

//     final availableDays = days.where(
//       (day) => isAvailableSlot(day, time),
//     );

//     if (availableDays.isEmpty) return;

//     final allSelected = availableDays.every(
//       (day) => selectedSlots.contains(slotKey(day, time)),
//     );

//     setState(() {
//       for (final day in availableDays) {
//         final key = slotKey(day, time);

//         if (allSelected) {
//           selectedSlots.remove(key);
//         } else {
//           selectedSlots.add(key);
//         }
//       }
//     });
//   }

//   // ============================================================
//   // CLEAR ALL SELECTABLE SLOTS
//   // ============================================================

//   void clearAllSlots() {
//     if (saving) return;

//     setState(() {
//       selectedSlots.clear();
//     });
//   }

//   // ============================================================
//   // BOTTOM NAVIGATION
//   // ============================================================

//   void onTapBottom(int index) {
//     setState(() {
//       selectedIndex = index;
//     });

//     if (index == 1) {
//       Navigator.push(
//         context,
//         MaterialPageRoute(
//           builder: (context) => const StudentAddCourses(),
//         ),
//       );
//     } else if (index == 2) {
//       Navigator.push(
//         context,
//         MaterialPageRoute(
//           builder: (context) => const StudentCourses(),
//         ),
//       );
//     } else if (index == 3) {
//       Navigator.push(
//         context,
//         MaterialPageRoute(
//           builder: (context) => const StudentAllClasses(),
//         ),
//       );
//     }
//   }

//   // ============================================================
//   // ADD FRIEND
//   // ============================================================

//   void openAddFriend() {
//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (context) => const StudentAddFriend(),
//       ),
//     );
//   }

//   // ============================================================
//   // COLOR LEGEND
//   // ============================================================

//   Widget buildLegend(Color color, String label) {
//     return Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Container(
//           height: 13,
//           width: 13,
//           decoration: BoxDecoration(
//             color: color,
//             borderRadius: BorderRadius.circular(3),
//           ),
//         ),
//         const SizedBox(width: 5),
//         Text(
//           label,
//           style: const TextStyle(
//             fontSize: 10,
//             fontWeight: FontWeight.w600,
//           ),
//         ),
//       ],
//     );
//   }

//   // ============================================================
//   // BUILD
//   // ============================================================

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       key: scaffoldKey,
//       backgroundColor: const Color(0xfff5f5f5),

//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 1,
//         leading: IconButton(
//           icon: const Icon(
//             Icons.menu,
//             color: Colors.black87,
//           ),
//           onPressed: () {
//             scaffoldKey.currentState!.openDrawer();
//           },
//         ),
//         centerTitle: true,
//         title: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Image.asset(
//               "assets/images/logo.png",
//               height: 32,
//             ),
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
//         actions: [
//           IconButton(
//             icon: const Icon(
//               Icons.person_add_alt_1,
//               color: Colors.black87,
//               size: 25,
//             ),
//             onPressed: openAddFriend,
//           ),
//           IconButton(
//             icon: const Icon(
//               Icons.notifications_none,
//               color: Colors.black87,
//               size: 26,
//             ),
//             onPressed: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) => const StudentNotfications(),
//                 ),
//               );
//             },
//           ),
//         ],
//       ),

//       drawer: const StudentDrawer(),

//       body: loading
//           ? const Center(
//               child: CircularProgressIndicator(),
//             )
//           : SafeArea(
//               child: Column(
//                 children: [
//                   // HEADER
//                   Padding(
//                     padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
//                     child: Row(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Expanded(
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               const Text(
//                                 "Manage Availability",
//                                 style: TextStyle(
//                                   fontSize: 22,
//                                   color: Colors.black87,
//                                   fontWeight: FontWeight.bold,
//                                 ),
//                               ),
//                               const SizedBox(height: 4),
//                               Text(
//                                 "Select the time slots you are available for learning",
//                                 style: TextStyle(
//                                   fontSize: 13,
//                                   color: Colors.grey.shade600,
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                         const SizedBox(width: 10),
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 12,
//                             vertical: 6,
//                           ),
//                           decoration: BoxDecoration(
//                             color: Colors.green.withOpacity(0.1),
//                             borderRadius: BorderRadius.circular(20),
//                           ),
//                           child: Text(
//                             "$selectedCount Selected",
//                             style: const TextStyle(
//                               color: Colors.green,
//                               fontSize: 12,
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),

//                   // COLOR LEGEND
//                   Padding(
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 16,
//                       vertical: 8,
//                     ),
//                     child: Wrap(
//                       spacing: 14,
//                       runSpacing: 8,
//                       children: [
//                         buildLegend(Colors.green, "Available"),
//                         buildLegend(Colors.red, "Normal Class"),
//                         buildLegend(Colors.amber, "Re/Pre-Schedule"),
//                       ],
//                     ),
//                   ),

//                   // SCHEDULE TABLE
//                   Expanded(
//                     child: SingleChildScrollView(
//                       padding: const EdgeInsets.symmetric(horizontal: 16),
//                       child: Container(
//                         padding: const EdgeInsets.all(12),
//                         decoration: BoxDecoration(
//                           color: Colors.white,
//                           borderRadius: BorderRadius.circular(16),
//                           boxShadow: [
//                             BoxShadow(
//                               color: Colors.black.withOpacity(0.06),
//                               blurRadius: 8,
//                               offset: const Offset(0, 2),
//                             ),
//                           ],
//                         ),
//                         child: Column(
//                           children: [
//                             Row(
//                               children: [
//                                 const Text(
//                                   "WEEKLY SCHEDULE",
//                                   style: TextStyle(
//                                     fontSize: 11,
//                                     fontWeight: FontWeight.bold,
//                                     color: Colors.grey,
//                                   ),
//                                 ),
//                                 const Spacer(),
//                                 Text(
//                                   "Tap day or time to select free slots",
//                                   style: TextStyle(
//                                     fontSize: 10,
//                                     color: Colors.grey.shade500,
//                                   ),
//                                 ),
//                               ],
//                             ),

//                             const SizedBox(height: 10),

//                             Table(
//                               columnWidths: const {
//                                 0: FixedColumnWidth(46),
//                                 1: FlexColumnWidth(),
//                                 2: FlexColumnWidth(),
//                                 3: FlexColumnWidth(),
//                                 4: FlexColumnWidth(),
//                                 5: FlexColumnWidth(),
//                                 6: FlexColumnWidth(),
//                                 7: FlexColumnWidth(),
//                               },
//                               children: [
//                                 // DAYS HEADER
//                                 TableRow(
//                                   children: [
//                                     const SizedBox(),
//                                     ...days.map((day) {
//                                       final bool daySelected =
//                                           isDaySelected(day);

//                                       return GestureDetector(
//                                         behavior: HitTestBehavior.opaque,
//                                         onTap: () => selectDay(day),
//                                         child: Container(
//                                           padding: const EdgeInsets.symmetric(
//                                             vertical: 8,
//                                           ),
//                                           decoration: BoxDecoration(
//                                             color: daySelected
//                                                 ? Colors.teal
//                                                 : Colors.teal.shade50,
//                                             borderRadius:
//                                                 BorderRadius.circular(6),
//                                           ),
//                                           child: Center(
//                                             child: Text(
//                                               day,
//                                               style: TextStyle(
//                                                 fontSize: 12,
//                                                 fontWeight: FontWeight.bold,
//                                                 color: daySelected
//                                                     ? Colors.white
//                                                     : Colors.teal,
//                                               ),
//                                             ),
//                                           ),
//                                         ),
//                                       );
//                                     }),
//                                   ],
//                                 ),

//                                 // TIME ROWS
//                                 ...times.map((time) {
//                                   final bool timeSelected =
//                                       isTimeSelected(time);

//                                   return TableRow(
//                                     children: [
//                                       // TIME COLUMN
//                                       GestureDetector(
//                                         behavior: HitTestBehavior.opaque,
//                                         onTap: () => selectTime(time),
//                                         child: Container(
//                                           padding: const EdgeInsets.symmetric(
//                                             vertical: 4,
//                                           ),
//                                           alignment: Alignment.center,
//                                           decoration: BoxDecoration(
//                                             color: timeSelected
//                                                 ? Colors.teal.shade100
//                                                 : Colors.grey.shade50,
//                                             borderRadius:
//                                                 BorderRadius.circular(6),
//                                           ),
//                                           child: Text(
//                                             time.replaceAll(' ', '\n'),
//                                             textAlign: TextAlign.center,
//                                             style: TextStyle(
//                                               fontSize: 9,
//                                               fontWeight: FontWeight.w700,
//                                               color: timeSelected
//                                                   ? Colors.teal.shade900
//                                                   : Colors.black87,
//                                             ),
//                                           ),
//                                         ),
//                                       ),

//                                       // DAY SLOTS
//                                       ...days.map((day) {
//                                         final key = slotKey(day, time);

//                                         final String status =
//                                             slotStatuses[key] ?? "green";

//                                         final bool booked =
//                                             status == "red" ||
//                                             status == "yellow";

//                                         final bool selected =
//                                             selectedSlots.contains(key);

//                                         final Color slotColor =
//                                             status == "red"
//                                                 ? Colors.red
//                                                 : status == "yellow"
//                                                     ? Colors.amber
//                                                     : Colors.green;

//                                         return Padding(
//                                           padding: const EdgeInsets.all(2),
//                                           child: GestureDetector(
//                                             behavior: HitTestBehavior.opaque,
//                                             onTap: booked
//                                                 ? null
//                                                 : () => selectSlot(day, time),
//                                             child: AspectRatio(
//                                               aspectRatio: 1,
//                                               child: Container(
//                                                 decoration: BoxDecoration(
//                                                   color: slotColor,
//                                                   borderRadius:
//                                                       BorderRadius.circular(8),
//                                                   border: selected
//                                                       ? Border.all(
//                                                           color: Colors.teal,
//                                                           width: 2,
//                                                         )
//                                                       : null,
//                                                 ),
//                                                 child: status == "red"
//                                                     ? const Icon(
//                                                         Icons.lock,
//                                                         color: Colors.white,
//                                                         size: 13,
//                                                       )
//                                                     : status == "yellow"
//                                                         ? const Icon(
//                                                             Icons
//                                                                 .event_repeat,
//                                                             color: Colors.white,
//                                                             size: 14,
//                                                           )
//                                                         : selected
//                                                             ? const Icon(
//                                                                 Icons.check,
//                                                                 color: Colors.white,
//                                                                 size: 16,
//                                                               )
//                                                             : null,
//                                               ),
//                                             ),
//                                           ),
//                                         );
//                                       }),
//                                     ],
//                                   );
//                                 }),
//                               ],
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),
//                   ),

//                   // BUTTONS
//                   Padding(
//                     padding: const EdgeInsets.all(16),
//                     child: Row(
//                       children: [
//                         Expanded(
//                           child: OutlinedButton(
//                             style: OutlinedButton.styleFrom(
//                               padding: const EdgeInsets.symmetric(
//                                 vertical: 16,
//                               ),
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(30),
//                               ),
//                             ),
//                             onPressed: saving ? null : clearAllSlots,
//                             child: const Text(
//                               "Clear All",
//                               style: TextStyle(fontSize: 16),
//                             ),
//                           ),
//                         ),

//                         const SizedBox(width: 14),

//                         Expanded(
//                           flex: 2,
//                           child: ElevatedButton(
//                             style: ElevatedButton.styleFrom(
//                               backgroundColor: Colors.teal,
//                               padding: const EdgeInsets.symmetric(
//                                 vertical: 16,
//                               ),
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(30),
//                               ),
//                             ),
//                             onPressed: saving ? null : saveSchedule,
//                             child: saving
//                                 ? const SizedBox(
//                                     height: 20,
//                                     width: 20,
//                                     child: CircularProgressIndicator(
//                                       color: Colors.white,
//                                       strokeWidth: 2,
//                                     ),
//                                   )
//                                 : const Row(
//                                     mainAxisAlignment: MainAxisAlignment.center,
//                                     children: [
//                                       Icon(
//                                         Icons.check_circle,
//                                         color: Colors.white,
//                                         size: 20,
//                                       ),
//                                       SizedBox(width: 8),
//                                       Text(
//                                         "Save Schedule",
//                                         style: TextStyle(
//                                           color: Colors.white,
//                                           fontSize: 16,
//                                           fontWeight: FontWeight.bold,
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),

//       // BOTTOM NAVIGATION
//       bottomNavigationBar: BottomNavigationBar(
//         currentIndex: selectedIndex,
//         type: BottomNavigationBarType.fixed,
//         selectedItemColor: Colors.teal,
//         unselectedItemColor: Colors.grey,
//         onTap: onTapBottom,
//         items: const [
//           BottomNavigationBarItem(
//             icon: Icon(Icons.calendar_today),
//             label: "Schedule",
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.add_box),
//             label: "Add Courses",
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.menu_book),
//             label: "My Courses",
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.class_),
//             label: "Classes",
//           ),
//         ],
//       ),
//     );
//   }
// }






























// import 'dart:convert';

// import 'package:flutter/material.dart';
// import 'package:house_of_tutor/StudentAddCourses.dart';
// import 'package:house_of_tutor/StudentAddFriend.dart';
// import 'package:house_of_tutor/StudentAllClasses.dart';
// import 'package:house_of_tutor/StudentCourses.dart';
// import 'package:house_of_tutor/StudentDrawer.dart';
// import 'package:house_of_tutor/StudentNotfications.dart';
// import 'package:house_of_tutor/services/api_client.dart';

// class StudentHome extends StatefulWidget {
// const StudentHome({super.key});

// @override
// State<StudentHome> createState() => _StudentHomeState();
// }

// class _StudentHomeState extends State<StudentHome> {
// final GlobalKey<ScaffoldState> scaffoldKey =
// GlobalKey<ScaffoldState>();

// int selectedIndex = 0;

// bool loading = true;
// bool saving = false;

// final List<String> days = [
// "Mon",
// "Tue",
// "Wed",
// "Thu",
// "Fri",
// "Sat",
// "Sun",
// ];

// final List<String> times = [
// "8:00-9:00 am",
// "9:00-10:00 am",
// "10:00-11:00 am",
// "11:00-12:00 pm",
// "12:00-1:00 pm",
// "1:00-2:00 pm",
// "2:00-3:00 pm",
// "3:00-4:00 pm",
// "4:00-5:00 pm",
// "5:00-6:00 pm",
// "6:00-7:00 pm",
// "7:00-8:00 pm",
// "8:00-9:00 pm",
// "9:00-10:00 pm",
// ];

// final Map<String, bool> selectedSlots = {};

// int get selectedCount {
// return selectedSlots.values
// .where((value) => value == true)
// .length;
// }

// @override
// void initState() {
// super.initState();
// fetchSchedule();
// }

// // ============================================================
// // FETCH STUDENT SCHEDULE
// // ============================================================

// Future<void> fetchSchedule() async {
// setState(() {
// loading = true;
// });


// try {
//   final response = await ApiClient.get(
//     "/api/Student/get-student-schedules",
//   );

//   if (response.statusCode == 200) {
//     final data = jsonDecode(
//       utf8.decode(response.bodyBytes),
//     );

//     selectedSlots.clear();

//     if (data is List && data.isNotEmpty) {
//       for (var item in data) {
//         String day = item["day"];
//         String time = item["time"];

//         String key = "${day}_$time";

//         selectedSlots[key] = true;
//       }
//     }
//   }
// } catch (e) {
//   if (mounted) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text("Error: $e"),
//       ),
//     );
//   }
// }

// if (mounted) {
//   setState(() {
//     loading = false;
//   });
// }


// }

// // ============================================================
// // SAVE STUDENT SCHEDULE
// // ============================================================

// Future<void> saveSchedule() async {
// if (selectedSlots.isEmpty) {
// ScaffoldMessenger.of(context).showSnackBar(
// const SnackBar(
// content: Text("Please select schedule slots"),
// ),
// );


//   return;
// }

// setState(() {
//   saving = true;
// });

// try {
//   List<Map<String, dynamic>> slots = [];

//   selectedSlots.forEach((key, value) {
//     if (value == true) {
//       List<String> parts = key.split("_");

//       slots.add({
//         "day": parts[0],
//         "time": parts[1],
//       });
//     }
//   });

//   final body = {
//     "slots": slots,
//   };

//   final response = await ApiClient.post(
//     "/api/Student/save-student-schedule",
//     body,
//   );

//   if (response.statusCode == 200) {
//     if (mounted) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             "Schedule Saved Successfully",
//           ),
//         ),
//       );
//     }

//     fetchSchedule();
//   } else {
//     final data = jsonDecode(response.body);

//     String errorMessage =
//         data["error"]?.toString() ??
//         data["message"]?.toString() ??
//         "Save Failed";

//     if (mounted) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(errorMessage),
//         ),
//       );
//     }
//   }
// } catch (e) {
//   if (mounted) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text("Error: $e"),
//       ),
//     );
//   }
// }

// if (mounted) {
//   setState(() {
//     saving = false;
//   });
// }


// }

// // ============================================================
// // BOTTOM NAVIGATION
// // ============================================================

// void onTapBottom(int index) {
// setState(() {
// selectedIndex = index;
// });


// // Add Courses
// if (index == 1) {
//   Navigator.push(
//     context,
//     MaterialPageRoute(
//       builder: (context) => const StudentAddCourses(),
//     ),
//   );
// }

// // Courses
// else if (index == 2) {
//   Navigator.push(
//     context,
//     MaterialPageRoute(
//       builder: (context) => const StudentCourses(),
//     ),
//   );
// }

// // Classes
// else if (index == 3) {
//   Navigator.push(
//     context,
//     MaterialPageRoute(
//       builder: (context) => const StudentAllClasses(),
//     ),
//   );
// }


// }

// // ============================================================
// // SELECT / DESELECT SLOT
// // ============================================================

// void selectSlot(String day, String time) {
// String key = "${day}_$time";


// bool isSelected = selectedSlots[key] ?? false;

// setState(() {
//   if (isSelected) {
//     selectedSlots.remove(key);
//   } else {
//     selectedSlots[key] = true;
//   }
// });


// }

// // ============================================================
// // CLEAR ALL
// // ============================================================

// void clearAllSlots() {
// setState(() {
// selectedSlots.clear();
// });
// }

// // // ============================================================
// // // ADD FRIEND NAVIGATION
// // // ============================================================

// void openAddFriend() {
// Navigator.push(
// context,
// MaterialPageRoute(
// builder: (context) => const StudentAddFriend(),
// ),
// );
// }

// @override
// Widget build(BuildContext context) {
// return Scaffold(
// key: scaffoldKey,


//   backgroundColor: const Color(0xfff5f5f5),

//   // ==========================================================
//   // APP BAR
//   // ==========================================================

//   appBar: AppBar(
//     backgroundColor: Colors.white,
//     elevation: 1,

//     // MENU BUTTON
//     leading: IconButton(
//       icon: const Icon(
//         Icons.menu,
//         color: Colors.black87,
//       ),
//       onPressed: () {
//         scaffoldKey.currentState!.openDrawer();
//       },
//     ),

//     centerTitle: true,

//     // APP BAR TITLE
//     title: Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Image.asset(
//           "assets/images/logo.png",
//           height: 32,
//         ),

//         const SizedBox(width: 8),

//         const Text(
//           "House of Tutor",
//           style: TextStyle(
//             color: Colors.black87,
//             fontSize: 18,
//             fontWeight: FontWeight.bold,
//           ),
//         ),
//       ],
//     ),

//     // ========================================================
//     // APP BAR ACTIONS
//     // ========================================================

//     actions: [
//       // ======================================================
//       // ADD FRIEND ICON
//       // ======================================================

//       IconButton(
//         icon: const Icon(
//           Icons.person_add_alt_1,
//           color: Colors.black87,
//           size: 25,
//         ),

//         // When clicked -> StudentAddFriend
//         onPressed: openAddFriend,
//       ),

//       // ======================================================
//       // NOTIFICATION ICON
//       // ======================================================

//       IconButton(
//         icon: const Icon(
//           Icons.notifications_none,
//           color: Colors.black87,
//           size: 26,
//         ),

//         onPressed: () {
//           Navigator.push(
//             context,
//             MaterialPageRoute(
//               builder: (context) =>
//                   const StudentNotfications(),
//             ),
//           );
//         },
//       ),
//     ],
//   ),

//   drawer: const StudentDrawer(),

//   // ==========================================================
//   // BODY
//   // ==========================================================

//   body: loading
//       ? const Center(
//           child: CircularProgressIndicator(),
//         )
//       : SafeArea(
//           child: Column(
//             children: [
//               // ==================================================
//               // HEADER
//               // ==================================================

//               Padding(
//                 padding: const EdgeInsets.fromLTRB(
//                   16,
//                   16,
//                   16,
//                   8,
//                 ),
//                 child: Row(
//                   crossAxisAlignment:
//                       CrossAxisAlignment.start,
//                   children: [
//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment:
//                             CrossAxisAlignment.start,
//                         children: [
//                           const Text(
//                             "Manage Availability",
//                             style: TextStyle(
//                               fontSize: 22,
//                               color: Colors.black87,
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),

//                           const SizedBox(height: 4),

//                           Text(
//                             "Select the time slots you are available for learning",
//                             style: TextStyle(
//                               fontSize: 13,
//                               color: Colors.grey.shade600,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),

//                     const SizedBox(width: 10),

//                     Container(
//                       padding:
//                           const EdgeInsets.symmetric(
//                         horizontal: 12,
//                         vertical: 6,
//                       ),
//                       decoration: BoxDecoration(
//                         color:
//                             Colors.teal.withOpacity(0.1),
//                         borderRadius:
//                             BorderRadius.circular(20),
//                       ),
//                       child: Text(
//                         "$selectedCount Selected",
//                         style: const TextStyle(
//                           color: Colors.teal,
//                           fontSize: 12,
//                           fontWeight: FontWeight.bold,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),

//               // ==================================================
//               // SCHEDULE TABLE
//               // ==================================================

//               Expanded(
//                 child: SingleChildScrollView(
//                   padding:
//                       const EdgeInsets.symmetric(
//                     horizontal: 16,
//                   ),
//                   child: Container(
//                     padding: const EdgeInsets.all(12),

//                     decoration: BoxDecoration(
//                       color: Colors.white,
//                       borderRadius:
//                           BorderRadius.circular(16),
//                       boxShadow: [
//                         BoxShadow(
//                           color: Colors.black
//                               .withOpacity(0.06),
//                           blurRadius: 8,
//                           offset:
//                               const Offset(0, 2),
//                         ),
//                       ],
//                     ),

//                     child: Column(
//                       children: [
//                         // TABLE HEADER
//                         Row(
//                           children: [
//                             const Text(
//                               "WEEKLY SCHEDULE",
//                               style: TextStyle(
//                                 fontSize: 11,
//                                 fontWeight:
//                                     FontWeight.bold,
//                                 color: Colors.grey,
//                               ),
//                             ),

//                             const Spacer(),

//                             Text(
//                               "Tap to select/deselect",
//                               style: TextStyle(
//                                 fontSize: 11,
//                                 color:
//                                     Colors.grey.shade500,
//                               ),
//                             ),
//                           ],
//                         ),

//                         const SizedBox(height: 10),

//                         // SCHEDULE TABLE
//                         Table(
//                           columnWidths: const {
//                             0: FixedColumnWidth(46),
//                             1: FlexColumnWidth(),
//                             2: FlexColumnWidth(),
//                             3: FlexColumnWidth(),
//                             4: FlexColumnWidth(),
//                             5: FlexColumnWidth(),
//                             6: FlexColumnWidth(),
//                             7: FlexColumnWidth(),
//                           },

//                           children: [
//                             // DAYS HEADER
//                             TableRow(
//                               children: [
//                                 const SizedBox(),

//                                 ...days.map(
//                                   (day) {
//                                     return Padding(
//                                       padding:
//                                           const EdgeInsets
//                                               .symmetric(
//                                         vertical: 6,
//                                       ),
//                                       child: Center(
//                                         child: Text(
//                                           day,
//                                           style:
//                                               const TextStyle(
//                                             fontSize: 12,
//                                             fontWeight:
//                                                 FontWeight
//                                                     .bold,
//                                           ),
//                                         ),
//                                       ),
//                                     );
//                                   },
//                                 ),
//                               ],
//                             ),

//                             // TIME SLOTS
//                             ...times.map(
//                               (time) {
//                                 return TableRow(
//                                   children: [
//                                     Padding(
//                                       padding:
//                                           const EdgeInsets
//                                               .symmetric(
//                                         vertical: 4,
//                                       ),
//                                       child: Text(
//                                         time.replaceAll(
//                                           ' ',
//                                           '\n',
//                                         ),
//                                         style:
//                                             const TextStyle(
//                                           fontSize: 9,
//                                         ),
//                                       ),
//                                     ),

//                                     ...days.map(
//                                       (day) {
//                                         String key =
//                                             "${day}_$time";

//                                         bool selected =
//                                             selectedSlots[
//                                                     key] ??
//                                                 false;

//                                         return Padding(
//                                           padding:
//                                               const EdgeInsets
//                                                   .all(2),
//                                           child:
//                                               GestureDetector(
//                                             onTap: () {
//                                               selectSlot(
//                                                 day,
//                                                 time,
//                                               );
//                                             },
//                                             child:
//                                                 AspectRatio(
//                                               aspectRatio: 1,
//                                               child:
//                                                   Container(
//                                                 decoration:
//                                                     BoxDecoration(
//                                                   color:
//                                                       selected
//                                                           ? Colors.teal
//                                                           : Colors.grey.shade200,
//                                                   borderRadius:
//                                                       BorderRadius.circular(
//                                                     8,
//                                                   ),
//                                                 ),
//                                                 child: selected
//                                                     ? const Icon(
//                                                         Icons.check,
//                                                         color:
//                                                             Colors.white,
//                                                         size: 16,
//                                                       )
//                                                     : null,
//                                               ),
//                                             ),
//                                           ),
//                                         );
//                                       },
//                                     ),
//                                   ],
//                                 );
//                               },
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),

//               // ==================================================
//               // BUTTONS
//               // ==================================================

//               Padding(
//                 padding: const EdgeInsets.all(16),
//                 child: Row(
//                   children: [
//                     // CLEAR BUTTON
//                     Expanded(
//                       child: OutlinedButton(
//                         style:
//                             OutlinedButton.styleFrom(
//                           padding:
//                               const EdgeInsets.symmetric(
//                             vertical: 16,
//                           ),
//                           shape:
//                               RoundedRectangleBorder(
//                             borderRadius:
//                                 BorderRadius.circular(
//                               30,
//                             ),
//                           ),
//                         ),
//                         onPressed: clearAllSlots,
//                         child: const Text(
//                           "Clear All",
//                           style: TextStyle(
//                             fontSize: 16,
//                           ),
//                         ),
//                       ),
//                     ),

//                     const SizedBox(width: 14),

//                     // SAVE BUTTON
//                     Expanded(
//                       flex: 2,
//                       child: ElevatedButton(
//                         style:
//                             ElevatedButton.styleFrom(
//                           backgroundColor:
//                               Colors.teal,
//                           padding:
//                               const EdgeInsets.symmetric(
//                             vertical: 16,
//                           ),
//                           shape:
//                               RoundedRectangleBorder(
//                             borderRadius:
//                                 BorderRadius.circular(
//                               30,
//                             ),
//                           ),
//                         ),
//                         onPressed: saving
//                             ? null
//                             : saveSchedule,
//                         child: saving
//                             ? const SizedBox(
//                                 height: 20,
//                                 width: 20,
//                                 child:
//                                     CircularProgressIndicator(
//                                   color: Colors.white,
//                                   strokeWidth: 2,
//                                 ),
//                               )
//                             : const Row(
//                                 mainAxisAlignment:
//                                     MainAxisAlignment
//                                         .center,
//                                 children: [
//                                   Icon(
//                                     Icons.check_circle,
//                                     color: Colors.white,
//                                     size: 20,
//                                   ),

//                                   SizedBox(width: 8),

//                                   Text(
//                                     "Save Schedule",
//                                     style: TextStyle(
//                                       color: Colors.white,
//                                       fontSize: 16,
//                                       fontWeight:
//                                           FontWeight.bold,
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//         ),

//   // ==========================================================
//   // BOTTOM NAVIGATION
//   // ==========================================================

//   bottomNavigationBar:
//       BottomNavigationBar(
//     currentIndex: selectedIndex,

//     type: BottomNavigationBarType.fixed,

//     selectedItemColor: Colors.teal,

//     unselectedItemColor: Colors.grey,

//     onTap: onTapBottom,

//     items: const [
//       // Schedule
//       BottomNavigationBarItem(
//         icon: Icon(Icons.calendar_today),
//         label: "Schedule",
//       ),

//       // Add Courses
//       BottomNavigationBarItem(
//         icon: Icon(Icons.add_box),
//         label: "Add Courses",
//       ),

//       // Courses
//       BottomNavigationBarItem(
//         icon: Icon(Icons.menu_book),
//         label: "My Courses",
//       ),

//       // Classes
//       BottomNavigationBarItem(
//         icon: Icon(Icons.class_),
//         label: "Classes",
//       ),
//     ],
//   ),
// );
// }
// }

