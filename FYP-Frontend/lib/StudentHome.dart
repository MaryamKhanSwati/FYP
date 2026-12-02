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
  final GlobalKey<ScaffoldState> scaffoldKey =
      GlobalKey<ScaffoldState>();

  int selectedIndex = 0;

  bool loading = true;
  bool saving = false;

  final List<String> days = [
    "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun",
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

  String slotKey(String day, String time) {
    return "${normalizeDay(day)}_$time";
  }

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

  // ============================================================
  // GET SLOT COLOR
  // ============================================================

  Color getSlotColor(String day, String time) {
    final key = slotKey(day, time);
    final status = slotStatuses[key] ?? "green";

    switch (status) {
      case "red":
        return Colors.red;

      case "yellow":
        return Colors.amber;

      case "green":
      default:
        return Colors.green;
    }
  }

  bool isBookedSlot(String day, String time) {
    final status = slotStatuses[slotKey(day, time)] ?? "green";

    return status == "red" || status == "yellow";
  }

  bool isAvailableSlot(String day, String time) {
    return !isBookedSlot(day, time);
  }

  // ============================================================
  // SELECTED COUNT
  // ============================================================

  int get selectedCount => selectedSlots.length;

  int get freeCount {
    return slotStatuses.values.where((s) => s == "green").length;
  }

  // ============================================================
  // CHECK DAY SELECTION
  // ============================================================

  bool isDaySelected(String day) {
    final availableTimes = times.where(
      (time) => isAvailableSlot(day, time),
    );

    if (availableTimes.isEmpty) return false;

    return availableTimes.every(
      (time) => selectedSlots.contains(slotKey(day, time)),
    );
  }

  // ============================================================
  // CHECK TIME SELECTION
  // ============================================================

  bool isTimeSelected(String time) {
    final availableDays = days.where(
      (day) => isAvailableSlot(day, time),
    );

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

  Future<void> fetchSchedule() async {
    if (!mounted) return;

    setState(() {
      loading = true;
    });

    try {
      final response = await ApiClient.get(
        "/api/Student/get-student-schedules",
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(
          utf8.decode(response.bodyBytes),
        );

        final Map<String, String> loadedStatuses = {};
        final Set<String> loadedSelected = {};

        if (data is List) {
          for (var item in data) {
            if (item is! Map) continue;

            final day = normalizeDay(
              item["day"]?.toString() ?? "",
            );

            final time = normalizeTime(
              item["time"]?.toString() ?? "",
            );

            if (day.isEmpty || time.isEmpty) continue;

            final key = slotKey(day, time);

            String status =
                item["slot_status"]?.toString().toLowerCase() ??
                "green";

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
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Unable to load schedule (${response.statusCode})",
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    if (mounted) {
      setState(() {
        loading = false;
      });
    }
  }

  // ============================================================
  // NORMALIZE TIME
  // ============================================================

  String normalizeTime(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll("–", "-")
        .replaceAll("—", "-")
        .replaceAll(RegExp(r'\s+'), "");
  }

  // ============================================================
  // SAVE STUDENT SCHEDULE
  // ============================================================

  Future<void> saveSchedule() async {
    if (saving) return;

    if (selectedSlots.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select available schedule slots"),
        ),
      );
      return;
    }

    setState(() {
      saving = true;
    });

    try {
      List<Map<String, dynamic>> slots = [];

      for (final key in selectedSlots) {
        final parts = key.split("_");

        if (parts.length >= 2) {
          slots.add({
            "day": parts[0],
            "time": parts.sublist(1).join("_"),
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
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Schedule Saved Successfully"),
              backgroundColor: Colors.green,
            ),
          );
        }

        await fetchSchedule();
      } else {
        String errorMessage = "Save Failed";

        try {
          final data = jsonDecode(
            utf8.decode(response.bodyBytes),
          );

          if (data is Map) {
            errorMessage =
                data["error"]?.toString() ??
                data["message"]?.toString() ??
                "Save Failed";
          }
        } catch (_) {
          if (response.body.isNotEmpty) {
            errorMessage = response.body;
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    if (mounted) {
      setState(() {
        saving = false;
      });
    }
  }

  // ============================================================
  // SELECT INDIVIDUAL SLOT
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

  // ============================================================
  // SELECT ALL FREE SLOTS OF A DAY
  // ============================================================

  void selectDay(String day) {
    if (saving) return;

    final availableTimes = times.where(
      (time) => isAvailableSlot(day, time),
    );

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

  // ============================================================
  // SELECT SAME TIME FOR ALL DAYS
  // ============================================================

  void selectTime(String time) {
    if (saving) return;

    final availableDays = days.where(
      (day) => isAvailableSlot(day, time),
    );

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

  // ============================================================
  // CLEAR ALL SELECTABLE SLOTS
  // ============================================================

  void clearAllSlots() {
    if (saving) return;

    setState(() {
      selectedSlots.clear();
    });
  }

  // ============================================================
  // BOTTOM NAVIGATION
  // ============================================================

  void onTapBottom(int index) {
    setState(() {
      selectedIndex = index;
    });

    if (index == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const StudentAddCourses(),
        ),
      );
    } else if (index == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const StudentCourses(),
        ),
      );
    } else if (index == 3) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const StudentAllClasses(),
        ),
      );
    }
  }

  // ============================================================
  // ADD FRIEND
  // ============================================================

  void openAddFriend() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const StudentAddFriend(),
      ),
    );
  }

  // ============================================================
  // COLOR LEGEND
  // ============================================================

  Widget buildLegend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 13,
          width: 13,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: scaffoldKey,
      backgroundColor: const Color(0xfff5f5f5),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(
            Icons.menu,
            color: Colors.black87,
          ),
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
              height: 32,
            ),
            const SizedBox(width: 8),
            const Text(
              "House of Tutor",
              style: TextStyle(
                color: Colors.black87,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.person_add_alt_1,
              color: Colors.black87,
              size: 25,
            ),
            onPressed: openAddFriend,
          ),
          IconButton(
            icon: const Icon(
              Icons.notifications_none,
              color: Colors.black87,
              size: 26,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const StudentNotfications(),
                ),
              );
            },
          ),
        ],
      ),

      drawer: const StudentDrawer(),

      body: loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : SafeArea(
              child: Column(
                children: [
                  // HEADER
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Manage Availability",
                                style: TextStyle(
                                  fontSize: 22,
                                  color: Colors.black87,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Select the time slots you are available for learning",
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            "$selectedCount Selected",
                            style: const TextStyle(
                              color: Colors.green,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // COLOR LEGEND
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Wrap(
                      spacing: 14,
                      runSpacing: 8,
                      children: [
                        buildLegend(Colors.green, "Available"),
                        buildLegend(Colors.red, "Normal Class"),
                        buildLegend(Colors.amber, "Re/Pre-Schedule"),
                      ],
                    ),
                  ),

                  // SCHEDULE TABLE
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.06),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                const Text(
                                  "WEEKLY SCHEDULE",
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  "Tap day or time to select free slots",
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 10),

                            Table(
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
                                // DAYS HEADER
                                TableRow(
                                  children: [
                                    const SizedBox(),
                                    ...days.map((day) {
                                      final bool daySelected =
                                          isDaySelected(day);

                                      return GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => selectDay(day),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: daySelected
                                                ? Colors.teal
                                                : Colors.teal.shade50,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Center(
                                            child: Text(
                                              day,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: daySelected
                                                    ? Colors.white
                                                    : Colors.teal,
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                  ],
                                ),

                                // TIME ROWS
                                ...times.map((time) {
                                  final bool timeSelected =
                                      isTimeSelected(time);

                                  return TableRow(
                                    children: [
                                      // TIME COLUMN
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => selectTime(time),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 4,
                                          ),
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: timeSelected
                                                ? Colors.teal.shade100
                                                : Colors.grey.shade50,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            time.replaceAll(' ', '\n'),
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700,
                                              color: timeSelected
                                                  ? Colors.teal.shade900
                                                  : Colors.black87,
                                            ),
                                          ),
                                        ),
                                      ),

                                      // DAY SLOTS
                                      ...days.map((day) {
                                        final key = slotKey(day, time);

                                        final String status =
                                            slotStatuses[key] ?? "green";

                                        final bool booked =
                                            status == "red" ||
                                            status == "yellow";

                                        final bool selected =
                                            selectedSlots.contains(key);

                                        final Color slotColor =
                                            status == "red"
                                                ? Colors.red
                                                : status == "yellow"
                                                    ? Colors.amber
                                                    : Colors.green;

                                        return Padding(
                                          padding: const EdgeInsets.all(2),
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: booked
                                                ? null
                                                : () => selectSlot(day, time),
                                            child: AspectRatio(
                                              aspectRatio: 1,
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  color: slotColor,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: selected
                                                      ? Border.all(
                                                          color: Colors.teal,
                                                          width: 2,
                                                        )
                                                      : null,
                                                ),
                                                child: status == "red"
                                                    ? const Icon(
                                                        Icons.lock,
                                                        color: Colors.white,
                                                        size: 13,
                                                      )
                                                    : status == "yellow"
                                                        ? const Icon(
                                                            Icons
                                                                .event_repeat,
                                                            color: Colors.white,
                                                            size: 14,
                                                          )
                                                        : selected
                                                            ? const Icon(
                                                                Icons.check,
                                                                color: Colors.white,
                                                                size: 16,
                                                              )
                                                            : null,
                                              ),
                                            ),
                                          ),
                                        );
                                      }),
                                    ],
                                  );
                                }),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // BUTTONS
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            onPressed: saving ? null : clearAllSlots,
                            child: const Text(
                              "Clear All",
                              style: TextStyle(fontSize: 16),
                            ),
                          ),
                        ),

                        const SizedBox(width: 14),

                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.teal,
                              padding: const EdgeInsets.symmetric(
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            onPressed: saving ? null : saveSchedule,
                            child: saving
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.check_circle,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        "Save Schedule",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

      // BOTTOM NAVIGATION
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.teal,
        unselectedItemColor: Colors.grey,
        onTap: onTapBottom,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today),
            label: "Schedule",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_box),
            label: "Add Courses",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book),
            label: "My Courses",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.class_),
            label: "Classes",
          ),
        ],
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

