
import 'dart:convert';

import 'package:flutter/material.dart';
import 'services/api_client.dart';

// ============================================================
// COLORS
// ============================================================

const Color primaryColor = Color(0xFF16877A);
const Color secondaryColor = Color(0xFF0D6B61);
const Color backgroundColor = Color(0xFFF5F7FA);
const Color textColor = Color(0xFF263238);
const Color orangeColor = Color(0xFFEF8C35);
const Color greenColor = Color(0xFF21966F);
const Color redColor = Color(0xFFE45D5D);

// ============================================================
// STUDENT TODAY CLASSES SCREEN
// ============================================================

class StudentTodayClasses extends StatefulWidget {
  const StudentTodayClasses({super.key});

  @override
  State<StudentTodayClasses> createState() =>
      _StudentTodayClassesState();
}

class _StudentTodayClassesState extends State<StudentTodayClasses> {
  bool loading = false;

  List<TodayClass> classes = [];

  @override
  void initState() {
    super.initState();
    fetchTodayClasses();
  }

  // ==========================================================
  // FETCH TODAY CLASSES
  // ==========================================================

  Future<void> fetchTodayClasses() async {
    if (!mounted) return;

    setState(() {
      loading = true;
    });

    try {
      final response = await ApiClient.get(
        "/api/Student/today-classes",
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(
          utf8.decode(response.bodyBytes),
        );

        final List list = decoded["data"] ?? [];

        final result = list
            .map(
              (e) => TodayClass.fromJson(
                Map<String, dynamic>.from(e),
              ),
            )
            .toList();

        if (!mounted) return;

        setState(() {
          classes = result;
        });
      } else {
        _showMessage(
          ApiClient.messageFromBody(response.body) ??
              "Unable to load today's classes.",
          isError: true,
        );
      }
    } catch (e) {
      _showMessage(
        "Error loading classes: $e",
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  // ==========================================================
  // FETCH AVAILABLE SLOTS
  //
  // GET:
  // /api/Student/available-slots/{requestId}/{requestType}
  //
  // requestType:
  // Reschedule / Preschedule
  // ==========================================================

  Future<List<AvailableSlot>> fetchAvailableSlots({
    required int requestId,
    required String requestType,
  }) async {
    final response = await ApiClient.get(
      "/api/Student/available-slots/$requestId/$requestType",
    );

    final decoded = jsonDecode(
      utf8.decode(response.bodyBytes),
    );

    if (response.statusCode != 200) {
      throw Exception(
        decoded["message"] ??
            ApiClient.messageFromBody(response.body) ??
            "Unable to load available slots.",
      );
    }

    final List list = decoded["availableSlots"] ?? [];

    return list
        .map(
          (e) => AvailableSlot.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
        .toList();
  }

  // ==========================================================
  // OPEN RE-SCHEDULE SLOT SELECTION
  // ==========================================================

  Future<void> openRescheduleDialog(TodayClass item) async {
    await _openSlotSelection(
      item: item,
      requestType: "Reschedule",
    );
  }

  // ==========================================================
  // OPEN PRE-SCHEDULE SLOT SELECTION
  // ==========================================================

  Future<void> openPreScheduleDialog(TodayClass item) async {
    await _openSlotSelection(
      item: item,
      requestType: "Preschedule",
    );
  }

  // ==========================================================
  // COMMON SLOT SELECTION UI
  // ==========================================================

  Future<void> _openSlotSelection({
    required TodayClass item,
    required String requestType,
  }) async {
    final bool isReschedule = requestType == "Reschedule";

    final Future<List<AvailableSlot>> slotsFuture =
        fetchAvailableSlots(
      requestId: item.requestId,
      requestType: requestType,
    );

    AvailableSlot? selectedSlot;
    bool submitting = false;

    final bool? result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.78,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(25),
                ),
              ),
              child: Column(
                children: [

                  // ========================================
                  // HEADER
                  // ========================================

                  Container(
                    padding: const EdgeInsets.fromLTRB(
                      20, 15, 20, 20,
                    ),
                    decoration: BoxDecoration(
                      color: isReschedule
                          ? const Color(0xFFFFF5EA)
                          : const Color(0xFFEAF8F1),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(25),
                      ),
                    ),
                    child: Column(
                      children: [

                        Container(
                          width: 42,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade400,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),

                        const SizedBox(height: 20),

                        Row(
                          children: [
                            Container(
                              height: 48,
                              width: 48,
                              decoration: BoxDecoration(
                                color: isReschedule
                                    ? orangeColor.withOpacity(0.15)
                                    : greenColor.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                isReschedule
                                    ? Icons.event_repeat
                                    : Icons.event_available,
                                color: isReschedule
                                    ? orangeColor
                                    : greenColor,
                                size: 26,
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
                                        ? "Re-Schedule Class"
                                        : "Pre-Schedule Class",
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.bold,
                                      color: textColor,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    isReschedule
                                        ? "Choose a future available class slot."
                                        : "Choose an earlier available class slot.",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 15),

                        // ORIGINAL CLASS DETAILS

                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "ORIGINAL CLASS",
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey,
                                  letterSpacing: 1,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                item.courseName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                "${item.day} • ${item.classDate} • ${item.time}",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ========================================
                  // AVAILABLE SLOT LIST
                  // ========================================

                  Expanded(
                    child: FutureBuilder<List<AvailableSlot>>(
                      future: slotsFuture,
                      builder: (context, snapshot) {

                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(
                                  color: primaryColor,
                                ),
                                SizedBox(height: 15),
                                Text(
                                  "Finding available slots...",
                                  style: TextStyle(
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        if (snapshot.hasError) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(25),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    size: 55,
                                    color: redColor,
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    "Unable to load available slots",
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    snapshot.error.toString(),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 15),
                                  ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.pop(sheetContext);
                                      _openSlotSelection(
                                        item: item,
                                        requestType: requestType,
                                      );
                                    },
                                    icon: const Icon(Icons.refresh),
                                    label: const Text("Try Again"),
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

                        final slots = snapshot.data ?? [];

                        if (slots.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(25),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.event_busy,
                                    size: 65,
                                    color: Colors.grey.shade400,
                                  ),
                                  const SizedBox(height: 15),
                                  const Text(
                                    "No Available Slots",
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: textColor,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    isReschedule
                                        ? "No future common slots are available for this class."
                                        : "No earlier common slots are available for this class.",
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                20, 18, 20, 8,
                              ),
                              child: Row(
                                children: [
                                  const Text(
                                    "Available Slots",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: textColor,
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: primaryColor.withOpacity(0.1),
                                      borderRadius:
                                          BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      "${slots.length} slots",
                                      style: const TextStyle(
                                        color: primaryColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: Text(
                                "Select one slot to continue.",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ),

                            const SizedBox(height: 10),

                            Expanded(
                              child: ListView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                  16, 0, 16, 15,
                                ),
                                itemCount: slots.length,
                                itemBuilder: (context, index) {
                                  final slot = slots[index];

                                  final bool isSelected =
                                      selectedSlot == slot;

                                  return GestureDetector(
                                    onTap: submitting
                                        ? null
                                        : () {
                                            setSheetState(() {
                                              selectedSlot = slot;
                                            });
                                          },
                                    child: Container(
                                      margin: const EdgeInsets.only(
                                        bottom: 10,
                                      ),
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? primaryColor.withOpacity(0.08)
                                            : Colors.white,
                                        borderRadius:
                                            BorderRadius.circular(14),
                                        border: Border.all(
                                          color: isSelected
                                              ? primaryColor
                                              : Colors.grey.shade200,
                                          width: isSelected ? 1.8 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 43,
                                            height: 43,
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? primaryColor
                                                  : Colors.grey.shade100,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Icon(
                                              Icons.calendar_month,
                                              color: isSelected
                                                  ? Colors.white
                                                  : primaryColor,
                                            ),
                                          ),

                                          const SizedBox(width: 12),

                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  slot.day,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight:
                                                        FontWeight.bold,
                                                    color: textColor,
                                                  ),
                                                ),
                                                const SizedBox(height: 5),
                                                Text(
                                                  slot.formattedDate,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors
                                                        .grey.shade600,
                                                  ),
                                                ),
                                                const SizedBox(height: 5),
                                                Row(
                                                  children: [
                                                    const Icon(
                                                      Icons.access_time,
                                                      size: 14,
                                                      color: primaryColor,
                                                    ),
                                                    const SizedBox(width: 5),
                                                    Text(
                                                      slot.time,
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: primaryColor,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),

                                          Icon(
                                            isSelected
                                                ? Icons.check_circle
                                                : Icons
                                                    .radio_button_unchecked,
                                            color: isSelected
                                                ? primaryColor
                                                : Colors.grey.shade400,
                                            size: 23,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),

                  // ========================================
                  // BOTTOM CONFIRM BUTTON
                  // ========================================

                  Container(
                    padding: EdgeInsets.fromLTRB(
                      18,
                      12,
                      18,
                      MediaQuery.of(context).viewInsets.bottom + 18,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, -3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: submitting
                                ? null
                                : () => Navigator.pop(sheetContext),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                vertical: 15,
                              ),
                              foregroundColor: textColor,
                              side: BorderSide(
                                color: Colors.grey.shade300,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text("Cancel"),
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: selectedSlot == null ||
                                    submitting
                                ? null
                                : () async {
                                    setSheetState(() {
                                      submitting = true;
                                    });

                                    try {
                                      await _submitScheduleRequest(
                                        parentRequestId: item.requestId,
                                        slot: selectedSlot!,
                                        requestType: requestType,
                                      );

                                      if (!context.mounted) return;

                                      Navigator.pop(
                                        sheetContext,
                                        true,
                                      );
                                    } catch (e) {
                                      setSheetState(() {
                                        submitting = false;
                                      });

                                      _showMessage(
                                        e.toString().replaceFirst(
                                          "Exception: ",
                                          "",
                                        ),
                                        isError: true,
                                      );
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isReschedule
                                  ? orangeColor
                                  : greenColor,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor:
                                  Colors.grey.shade300,
                              padding: const EdgeInsets.symmetric(
                                vertical: 15,
                              ),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: submitting
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    isReschedule
                                        ? "Confirm Re-Schedule"
                                        : "Confirm Pre-Schedule",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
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
        );
      },
    );

    if (result == true && mounted) {
      _showMessage(
        isReschedule
            ? "Re-schedule request sent successfully!"
            : "Pre-schedule request sent successfully!",
      );

      await fetchTodayClasses();
    }
  }

  // ==========================================================
  // SUBMIT SELECTED SLOT
  //
  // POST:
  // /api/Student/create-reschedule
  //
  // OR
  //
  // /api/Student/create-preschedule
  // ==========================================================

  Future<void> _submitScheduleRequest({
    required int parentRequestId,
    required AvailableSlot slot,
    required String requestType,
  }) async {
    final bool isReschedule = requestType == "Reschedule";

    final String endpoint = isReschedule
        ? "/api/Student/create-reschedule"
        : "/api/Student/create-preschedule";

    // Backend expects:
    // ParentRequestId
    // NewClassDate
    // Day
    // Time

    final Map<String, dynamic> body = {
      "parentRequestId": parentRequestId,
      "newClassDate": slot.dateOnlyString,
      "day": slot.day,
      "time": slot.time,
    };

    final response = await ApiClient.post(
      endpoint,
      body,
    );

    final decoded = _decodeResponse(response.body);

    if (response.statusCode != 200) {
      throw Exception(
        decoded["message"] ??
            ApiClient.messageFromBody(response.body) ??
            "Unable to submit schedule request.",
      );
    }
  }

  // ==========================================================
  // RESPONSE DECODER
  // ==========================================================

  Map<String, dynamic> _decodeResponse(String body) {
    try {
      final decoded = jsonDecode(body);

      if (decoded is Map<String, dynamic>) {
        return decoded;
      }

      if (decoded is String) {
        return {"message": decoded};
      }

      return {};
    } catch (_) {
      return {};
    }
  }

  // ==========================================================
  // SNACKBAR
  // ==========================================================

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? redColor : greenColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
  }

  // ==========================================================
  // FORMAT DATE
  // ==========================================================

  String _dayName(int weekday) {
    const days = [
      "Monday",
      "Tuesday",
      "Wednesday",
      "Thursday",
      "Friday",
      "Saturday",
      "Sunday",
    ];

    return days[weekday - 1];
  }

  String _formatClassDate(String value) {
    if (value.isEmpty) return "Date not available";

    try {
      final date = DateTime.parse(value);

      return "${date.day.toString().padLeft(2, '0')}-"
          "${date.month.toString().padLeft(2, '0')}-"
          "${date.year}";
    } catch (_) {
      return value.split("T").first;
    }
  }

  // ==========================================================
  // CLASS CARD
  // ==========================================================

  Widget _buildClassCard(TodayClass item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // COURSE TITLE

            Row(
              children: [
                Expanded(
                  child: Text(
                    item.courseName,
                    style: const TextStyle(
                      fontSize: 17,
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
                    color: primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item.status,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            _detailRow(
              Icons.person_outline,
              "Tutor",
              item.tutorName,
            ),

            _detailRow(
              Icons.calendar_month_outlined,
              "Date",
              _formatClassDate(item.classDate),
            ),

            _detailRow(
              Icons.today_outlined,
              "Day",
              item.day,
            ),

            _detailRow(
              Icons.access_time,
              "Time",
              item.time,
            ),

            const SizedBox(height: 15),

            Divider(
              color: Colors.grey.shade200,
              height: 1,
            ),

            const SizedBox(height: 15),

            // SCHEDULE BUTTONS

            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => openRescheduleDialog(item),
                    icon: const Icon(
                      Icons.event_repeat,
                      size: 17,
                    ),
                    label: const Text(
                      "Re-Schedule",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: orangeColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => openPreScheduleDialog(item),
                    icon: const Icon(
                      Icons.event_available,
                      size: 17,
                    ),
                    label: const Text(
                      "Pre-Schedule",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: greenColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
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
  }

  // ==========================================================
  // CLASS DETAIL ROW
  // ==========================================================

  Widget _detailRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        children: [
          Icon(
            icon,
            color: primaryColor,
            size: 19,
          ),

          const SizedBox(width: 10),

          SizedBox(
            width: 55,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ),

          Expanded(
            child: Text(
              value.isEmpty ? "N/A" : value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        elevation: 0,
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text(
          "Today's Classes",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        actions: [
          IconButton(
            onPressed: fetchTodayClasses,
            icon: const Icon(Icons.refresh),
            tooltip: "Refresh",
          ),
        ],
      ),

      body: loading && classes.isEmpty
          ? const Center(
              child: CircularProgressIndicator(
                color: primaryColor,
              ),
            )
          : classes.isEmpty
              ? RefreshIndicator(
                  onRefresh: fetchTodayClasses,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.25,
                      ),
                      Icon(
                        Icons.event_note,
                        size: 75,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 15),
                      const Center(
                        child: Text(
                          "No Classes Today",
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Text(
                          "Your scheduled classes will appear here.",
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: fetchTodayClasses,
                  color: primaryColor,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      16, 18, 16, 25,
                    ),
                    children: [

                      // HEADER

                      Container(
                        padding: const EdgeInsets.all(17),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              primaryColor,
                              secondaryColor,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.school_outlined,
                              color: Colors.white,
                              size: 35,
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Your Learning Schedule",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    "${classes.length} scheduled "
                                    "${classes.length == 1 ? 'class' : 'classes'}",
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      const Text(
                        "Today's Classes",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),

                      const SizedBox(height: 13),

                      ...classes.map(
                        (item) => _buildClassCard(item),
                      ),
                    ],
                  ),
                ),
    );
  }
}

// ============================================================
// AVAILABLE SLOT MODEL
// ============================================================

class AvailableSlot {
  final String day;
  final String time;
  final String classDate;

  AvailableSlot({
    required this.day,
    required this.time,
    required this.classDate,
  });

  factory AvailableSlot.fromJson(Map<String, dynamic> json) {
    return AvailableSlot(
      day: json["day"]?.toString() ?? "",
      time: json["time"]?.toString() ?? "",
      classDate: json["classDate"]?.toString() ??
          json["class_date"]?.toString() ??
          "",
    );
  }

  // Date formatted for display.

  String get formattedDate {
    if (classDate.isEmpty) return "Date unavailable";

    try {
      final date = DateTime.parse(classDate);

      return "${date.day.toString().padLeft(2, '0')} "
          "${_monthName(date.month)} ${date.year}";
    } catch (_) {
      return classDate.split("T").first;
    }
  }

  // Date sent to backend as YYYY-MM-DD.

  String get dateOnlyString {
    if (classDate.isEmpty) return "";

    return classDate.split("T").first;
  }

  String _monthName(int month) {
    const months = [
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "Jun",
      "Jul",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec",
    ];

    return months[month - 1];
  }
}

// ============================================================
// TODAY CLASS MODEL
// ============================================================

class TodayClass {
  final int requestId;
  final int tutorId;
  final String tutorName;
  final int courseId;
  final String courseName;
  final String classDate;
  final String day;
  final String time;
  final String requestType;
  final String status;
  final String requestDate;

  TodayClass({
    required this.requestId,
    required this.tutorId,
    required this.tutorName,
    required this.courseId,
    required this.courseName,
    required this.classDate,
    required this.day,
    required this.time,
    required this.requestType,
    required this.status,
    required this.requestDate,
  });

  factory TodayClass.fromJson(Map<String, dynamic> json) {
    return TodayClass(
      requestId: int.tryParse(
            json["request_id"]?.toString() ?? "0",
          ) ??
          0,

      tutorId: int.tryParse(
            json["tutor_id"]?.toString() ?? "0",
          ) ??
          0,

      tutorName: json["tutor_name"]?.toString() ?? "",

      courseId: int.tryParse(
            json["course_id"]?.toString() ?? "0",
          ) ??
          0,

      courseName: json["course_name"]?.toString() ?? "",

      classDate: json["class_date"]?.toString() ?? "",

      day: json["day"]?.toString() ?? "",

      time: json["time"]?.toString() ?? "",

      requestType: json["request_type"]?.toString() ?? "",

      status: json["status"]?.toString() ?? "",

      requestDate: json["request_date"]?.toString() ?? "",
    );
  }
}










































































// import 'dart:convert';
// import 'package:flutter/material.dart';
// // --- ADDED IMPORT FOR DRAWER ---
// import 'package:house_of_tutor/StudentDrawer.dart'; 
// import 'services/api_client.dart';

// class StudentTodayClasses extends StatefulWidget {
//   const StudentTodayClasses({super.key});

//   @override
//   State<StudentTodayClasses> createState() => _StudentTodayClassesState();
// }

// class _StudentTodayClassesState extends State<StudentTodayClasses> {
//   bool loading = false;
//   List<TodayClass> classes = [];

//   @override
//   void initState() {
//     super.initState();
//     fetchTodayClasses();
//   }

//   //--------------------------------------------------------
//   // GET TODAY CLASSES
//   //--------------------------------------------------------
//   Future<void> fetchTodayClasses() async {
//     try {
//       if (mounted) {
//         setState(() {
//           loading = true;
//         });
//       }

//       final response = await ApiClient.get(
//         "/api/Student/today-classes",
//       );

//       if (response.statusCode == 200) {
//         final json = jsonDecode(utf8.decode(response.bodyBytes));
//         List list = json["data"] ?? [];

//         classes = list.map((e) => TodayClass.fromJson(e)).toList();

//         if (mounted) {
//           setState(() {});
//         }
//       } else {
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text(
//                 ApiClient.messageFromBody(response.body) ?? "Unable to load classes",
//               ),
//             ),
//           );
//         }
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text("Error : $e"),
//           ),
//         );
//       }
//     } finally {
//       if (mounted) {
//         setState(() {
//           loading = false;
//         });
//       }
//     }
//   }

//   //--------------------------------------------------------
//   // RESCHEDULE DIALOG
//   //--------------------------------------------------------
//   Future<void> openRescheduleDialog(TodayClass item) async {
//     DateTime? selectedDate;
//     final dayController = TextEditingController();
//     final timeController = TextEditingController();

//     await showDialog(
//       context: context,
//       builder: (dialogContext) {
//         return StatefulBuilder(
//           builder: (context, setDialogState) {
//             return AlertDialog(
//               title: const Text("Re-Schedule Class"),
//               content: SingleChildScrollView(
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Row(
//                       children: [
//                         Expanded(
//                           child: ElevatedButton.icon(
//                             icon: const Icon(Icons.calendar_month),
//                             onPressed: () async {
//                               DateTime? picked = await showDatePicker(
//                                 context: context,
//                                 initialDate: DateTime.now(),
//                                 firstDate: DateTime.now(),
//                                 lastDate: DateTime(2035),
//                               );

//                               if (picked != null) {
//                                 selectedDate = picked;
//                                 dayController.text = _dayName(picked.weekday);
//                                 setDialogState(() {});
//                               }
//                             },
//                             label: const Text("Select Date"),
//                           ),
//                         ),
//                         const SizedBox(width: 10),
//                         Expanded(
//                           child: ElevatedButton.icon(
//                             icon: const Icon(Icons.access_time),
//                             onPressed: () async {
//                               TimeOfDay? pickedTime = await showTimePicker(
//                                 context: context,
//                                 initialTime: TimeOfDay.now(),
//                               );

//                               if (pickedTime != null) {
//                                 if (mounted) {
//                                   timeController.text = pickedTime.format(context);
//                                 }
//                                 setDialogState(() {});
//                               }
//                             },
//                             label: const Text("Select Time"),
//                           ),
//                         ),
//                       ],
//                     ),
//                     if (selectedDate != null)
//                       Padding(
//                         padding: const EdgeInsets.only(top: 12, bottom: 12),
//                         child: Text(
//                           "Selected Date: ${selectedDate!.toString().split(" ")[0]}",
//                           style: const TextStyle(fontWeight: FontWeight.bold),
//                         ),
//                       ),
//                     const SizedBox(height: 10),
//                     TextField(
//                       controller: dayController,
//                       readOnly: true,
//                       decoration: const InputDecoration(
//                         labelText: "Day",
//                         border: OutlineInputBorder(),
//                       ),
//                     ),
//                     const SizedBox(height: 15),
//                     TextField(
//                       controller: timeController,
//                       readOnly: true, // Made read-only to accept picker input nicely
//                       decoration: const InputDecoration(
//                         labelText: "Time",
//                         hintText: "Click 'Select Time' above",
//                         border: OutlineInputBorder(),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               actions: [
//                 TextButton(
//                   onPressed: () => Navigator.pop(dialogContext),
//                   child: const Text("Cancel"),
//                 ),
//                 ElevatedButton(
//                   onPressed: () async {
//                     if (selectedDate == null || timeController.text.isEmpty) {
//                       ScaffoldMessenger.of(context).showSnackBar(
//                         const SnackBar(content: Text("Fill all fields")),
//                       );
//                       return;
//                     }

//                     await createReschedule(
//                       parentRequestId: item.requestId,
//                       newDate: selectedDate!,
//                       day: dayController.text,
//                       time: timeController.text,
//                     );

//                     if (mounted) {
//                       Navigator.pop(dialogContext);
//                     }
//                   },
//                   child: const Text("Send"),
//                 ),
//               ],
//             );
//           },
//         );
//       },
//     );
//   }

//   //--------------------------------------------------------
//   // PRE SCHEDULE DIALOG
//   //--------------------------------------------------------
//   Future<void> openPreScheduleDialog(TodayClass item) async {
//     DateTime? selectedDate;
//     final dayController = TextEditingController();
//     final timeController = TextEditingController();

//     await showDialog(
//       context: context,
//       builder: (dialogContext) {
//         return StatefulBuilder(
//           builder: (context, setDialogState) {
//             return AlertDialog(
//               title: const Text("Pre-Schedule Class"),
//               content: SingleChildScrollView(
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Row(
//                       children: [
//                         Expanded(
//                           child: ElevatedButton.icon(
//                             icon: const Icon(Icons.calendar_month),
//                             onPressed: () async {
//                               DateTime? picked = await showDatePicker(
//                                 context: context,
//                                 initialDate: DateTime.now(),
//                                 firstDate: DateTime.now(),
//                                 lastDate: DateTime(2035),
//                               );

//                               if (picked != null) {
//                                 selectedDate = picked;
//                                 dayController.text = _dayName(picked.weekday);
//                                 setDialogState(() {});
//                               }
//                             },
//                             label: const Text("Select Date"),
//                           ),
//                         ),
//                         const SizedBox(width: 10),
//                         Expanded(
//                           child: ElevatedButton.icon(
//                             icon: const Icon(Icons.access_time),
//                             onPressed: () async {
//                               TimeOfDay? pickedTime = await showTimePicker(
//                                 context: context,
//                                 initialTime: TimeOfDay.now(),
//                               );

//                               if (pickedTime != null) {
//                                 if (mounted) {
//                                   timeController.text = pickedTime.format(context);
//                                 }
//                                 setDialogState(() {});
//                               }
//                             },
//                             label: const Text("Select Time"),
//                           ),
//                         ),
//                       ],
//                     ),
//                     if (selectedDate != null)
//                       Padding(
//                         padding: const EdgeInsets.only(top: 12, bottom: 12),
//                         child: Text(
//                           "Selected Date: ${selectedDate!.toString().split(" ")[0]}",
//                           style: const TextStyle(fontWeight: FontWeight.bold),
//                         ),
//                       ),
//                     const SizedBox(height: 10),
//                     TextField(
//                       controller: dayController,
//                       readOnly: true,
//                       decoration: const InputDecoration(
//                         labelText: "Day",
//                         border: OutlineInputBorder(),
//                       ),
//                     ),
//                     const SizedBox(height: 15),
//                     TextField(
//                       controller: timeController,
//                       readOnly: true,
//                       decoration: const InputDecoration(
//                         labelText: "Time",
//                         hintText: "Click 'Select Time' above",
//                         border: OutlineInputBorder(),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               actions: [
//                 TextButton(
//                   onPressed: () => Navigator.pop(dialogContext),
//                   child: const Text("Cancel"),
//                 ),
//                 ElevatedButton(
//                   onPressed: () async {
//                     if (selectedDate == null || timeController.text.isEmpty) {
//                       ScaffoldMessenger.of(context).showSnackBar(
//                         const SnackBar(content: Text("Fill all fields")),
//                       );
//                       return;
//                     }

//                     await createPreSchedule(
//                       parentRequestId: item.requestId,
//                       newDate: selectedDate!,
//                       day: dayController.text,
//                       time: timeController.text,
//                     );

//                     if (mounted) {
//                       Navigator.pop(dialogContext);
//                     }
//                   },
//                   child: const Text("Send"),
//                 ),
//               ],
//             );
//           },
//         );
//       },
//     );
//   }

//   //--------------------------------------------------------
//   // POST API CALLS
//   //--------------------------------------------------------
//   Future<void> createReschedule({
//     required int parentRequestId,
//     required DateTime newDate,
//     required String day,
//     required String time,
//   }) async {
//     try {
//       final response = await ApiClient.post(
//         "/api/Student/create-reschedule",
//         {
//           "parentRequestId": parentRequestId,
//           "newClassDate": newDate.toIso8601String(),
//           "day": day,
//           "time": time,
//         },
//       );

//       if (response.statusCode == 200) {
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(content: Text("Reschedule request sent successfully")),
//           );
//           fetchTodayClasses();
//         }
//       } else {
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text(ApiClient.messageFromBody(response.body) ?? "Failed"),
//             ),
//           );
//         }
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text("$e")),
//         );
//       }
//     }
//   }

//   Future<void> createPreSchedule({
//     required int parentRequestId,
//     required DateTime newDate,
//     required String day,
//     required String time,
//   }) async {
//     try {
//       final response = await ApiClient.post(
//         "/api/Student/create-preschedule",
//         {
//           "parentRequestId": parentRequestId,
//           "newClassDate": newDate.toIso8601String(),
//           "day": day,
//           "time": time,
//         },
//       );

//       if (response.statusCode == 200) {
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(content: Text("Pre-schedule request sent successfully")),
//           );
//           fetchTodayClasses();
//         }
//       } else {
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text(ApiClient.messageFromBody(response.body) ?? "Failed"),
//             ),
//           );
//         }
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text("$e")),
//         );
//       }
//     }
//   }

//   String _dayName(int weekday) {
//     switch (weekday) {
//       case 1: return "Monday";
//       case 2: return "Tuesday";
//       case 3: return "Wednesday";
//       case 4: return "Thursday";
//       case 5: return "Friday";
//       case 6: return "Saturday";
//       default: return "Sunday";
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Today's Classes"),
//         centerTitle: true,
//         backgroundColor: Colors.teal,
//       ),
//       // --- ADDED THE DRAWER PROPERTY HERE ---
//       drawer: const StudentDrawer(), 
//       body: loading
//           ? const Center(child: CircularProgressIndicator())
//           : classes.isEmpty
//               ? const Center(child: Text("No classes today"))
//               : RefreshIndicator(
//                   onRefresh: fetchTodayClasses,
//                   child: ListView.builder(
//                     padding: const EdgeInsets.all(15),
//                     itemCount: classes.length,
//                     itemBuilder: (context, index) {
//                       final item = classes[index];
//                       return Card(
//                         margin: const EdgeInsets.only(bottom: 15),
//                         elevation: 4,
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(15),
//                         ),
//                         child: Padding(
//                           padding: const EdgeInsets.all(15),
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               Text(
//                                 item.courseName,
//                                 style: const TextStyle(
//                                   fontSize: 18,
//                                   fontWeight: FontWeight.bold,
//                                 ),
//                               ),
//                               const SizedBox(height: 10),
//                               Row(
//                                 children: [
//                                   const Icon(Icons.person, size: 18, color: Colors.teal),
//                                   const SizedBox(width: 8),
//                                   Expanded(child: Text(item.tutorName)),
//                                 ],
//                               ),
//                               const SizedBox(height: 8),
//                               Row(
//                                 children: [
//                                   const Icon(Icons.calendar_month, size: 18, color: Colors.blue),
//                                   const SizedBox(width: 8),
//                                   Text(item.classDate),
//                                 ],
//                               ),
//                               const SizedBox(height: 8),
//                               Row(
//                                 children: [
//                                   const Icon(Icons.today, size: 18, color: Colors.orange),
//                                   const SizedBox(width: 8),
//                                   Text(item.day),
//                                 ],
//                               ),
//                               const SizedBox(height: 8),
//                               Row(
//                                 children: [
//                                   const Icon(Icons.access_time, size: 18, color: Colors.red),
//                                   const SizedBox(width: 8),
//                                   Text(item.time),
//                                 ],
//                               ),
//                               const SizedBox(height: 8),
//                               Row(
//                                 children: [
//                                   const Icon(Icons.info, size: 18, color: Colors.grey),
//                                   const SizedBox(width: 8),
//                                   Text(item.status),
//                                 ],
//                               ),
//                               const SizedBox(height: 20),
//                               Row(
//                                 children: [
//                                   Expanded(
//                                     child: ElevatedButton(
//                                       style: ElevatedButton.styleFrom(
//                                         backgroundColor: Colors.orange,
//                                         foregroundColor: Colors.white,
//                                       ),
//                                       onPressed: () => openRescheduleDialog(item),
//                                       child: const Text("Re-Schedule"),
//                                     ),
//                                   ),
//                                   const SizedBox(width: 10),
//                                   Expanded(
//                                     child: ElevatedButton(
//                                       style: ElevatedButton.styleFrom(
//                                         backgroundColor: Colors.green,
//                                         foregroundColor: Colors.white,
//                                       ),
//                                       onPressed: () => openPreScheduleDialog(item),
//                                       child: const Text("Pre-Schedule"),
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ],
//                           ),
//                         ),
//                       );
//                     },
//                   ),
//                 ),
//     );
//   }
// }

// ////////////////////////////////////////////////////////////
// /// MODEL
// ////////////////////////////////////////////////////////////
// class TodayClass {
//   final int requestId;
//   final int tutorId;
//   final String tutorName;
//   final int courseId;
//   final String courseName;
//   final String classDate;
//   final String day;
//   final String time;
//   final String requestType;
//   final String status;
//   final String requestDate;

//   TodayClass({
//     required this.requestId,
//     required this.tutorId,
//     required this.tutorName,
//     required this.courseId,
//     required this.courseName,
//     required this.classDate,
//     required this.day,
//     required this.time,
//     required this.requestType,
//     required this.status,
//     required this.requestDate,
//   });

//   factory TodayClass.fromJson(Map<String, dynamic> json) {
//     return TodayClass(
//       requestId: json["request_id"] ?? 0,
//       tutorId: json["tutor_id"] ?? 0,
//       tutorName: json["tutor_name"] ?? "",
//       courseId: json["course_id"] ?? 0,
//       courseName: json["course_name"] ?? "",
//       classDate: json["class_date"]?.toString() ?? "",
//       day: json["day"] ?? "",
//       time: json["time"] ?? "",
//       requestType: json["request_type"] ?? "",
//       status: json["status"] ?? "",
//       requestDate: json["request_date"]?.toString() ?? "",
//     );
//   }
// }




















































// /// import 'dart:convert';
// // import 'package:flutter/material.dart';
// // import 'services/api_client.dart';

// // class StudentTodayClasses extends StatefulWidget {
// //   const StudentTodayClasses({super.key});

// //   @override
// //   State<StudentTodayClasses> createState() => _StudentTodayClassesState();
// // }

// // class _StudentTodayClassesState extends State<StudentTodayClasses> {
// //   bool loading = false;
// //   List<TodayClass> classes = [];

// //   @override
// //   void initState() {
// //     super.initState();
// //     fetchTodayClasses();
// //   }

// //   //--------------------------------------------------------
// //   // GET TODAY CLASSES
// //   //--------------------------------------------------------
// //   Future<void> fetchTodayClasses() async {
// //     try {
// //       if (mounted) {
// //         setState(() {
// //           loading = true;
// //         });
// //       }

// //       final response = await ApiClient.get(
// //         "/api/Student/today-classes",
// //       );

// //       if (response.statusCode == 200) {
// //         final json = jsonDecode(utf8.decode(response.bodyBytes));
// //         List list = json["data"] ?? [];

// //         classes = list.map((e) => TodayClass.fromJson(e)).toList();

// //         if (mounted) {
// //           setState(() {});
// //         }
// //       } else {
// //         if (mounted) {
// //           ScaffoldMessenger.of(context).showSnackBar(
// //             SnackBar(
// //               content: Text(
// //                 ApiClient.messageFromBody(response.body) ?? "Unable to load classes",
// //               ),
// //             ),
// //           );
// //         }
// //       }
// //     } catch (e) {
// //       if (mounted) {
// //         ScaffoldMessenger.of(context).showSnackBar(
// //           SnackBar(
// //             content: Text("Error : $e"),
// //           ),
// //         );
// //       }
// //     } finally {
// //       if (mounted) {
// //         setState(() {
// //           loading = false;
// //         });
// //       }
// //     }
// //   }

// //   //--------------------------------------------------------
// //   // RESCHEDULE DIALOG
// //   //--------------------------------------------------------
// //   Future<void> openRescheduleDialog(TodayClass item) async {
// //     DateTime? selectedDate;
// //     final dayController = TextEditingController();
// //     final timeController = TextEditingController();

// //     await showDialog(
// //       context: context,
// //       builder: (dialogContext) {
// //         return StatefulBuilder(
// //           builder: (context, setDialogState) {
// //             return AlertDialog(
// //               title: const Text("Re-Schedule Class"),
// //               content: SingleChildScrollView(
// //                 child: Column(
// //                   mainAxisSize: MainAxisSize.min,
// //                   children: [
// //                     ElevatedButton(
// //                       onPressed: () async {
// //                         DateTime? picked = await showDatePicker(
// //                           context: context,
// //                           initialDate: DateTime.now(),
// //                           firstDate: DateTime.now(),
// //                           lastDate: DateTime(2035),
// //                         );

// //                         if (picked != null) {
// //                           selectedDate = picked;
// //                           dayController.text = _dayName(picked.weekday);
// //                           setDialogState(() {});
// //                         }
// //                       },
// //                       child: const Text("Select Date"),
// //                     ),
// //                     if (selectedDate != null)
// //                       Padding(
// //                         padding: const EdgeInsets.only(top: 8),
// //                         child: Text(selectedDate!.toString().split(" ")[0]),
// //                       ),
// //                     const SizedBox(height: 15),
// //                     TextField(
// //                       controller: dayController,
// //                       readOnly: true,
// //                       decoration: const InputDecoration(
// //                         labelText: "Day",
// //                         border: OutlineInputBorder(),
// //                       ),
// //                     ),
// //                     const SizedBox(height: 15),
// //                     TextField(
// //                       controller: timeController,
// //                       decoration: const InputDecoration(
// //                         labelText: "Time",
// //                         hintText: "04:00 PM",
// //                         border: OutlineInputBorder(),
// //                       ),
// //                     ),
// //                   ],
// //                 ),
// //               ),
// //               actions: [
// //                 TextButton(
// //                   onPressed: () => Navigator.pop(dialogContext),
// //                   child: const Text("Cancel"),
// //                 ),
// //                 ElevatedButton(
// //                   onPressed: () async {
// //                     if (selectedDate == null || timeController.text.isEmpty) {
// //                       ScaffoldMessenger.of(context).showSnackBar(
// //                         const SnackBar(content: Text("Fill all fields")),
// //                       );
// //                       return;
// //                     }

// //                     await createReschedule(
// //                       parentRequestId: item.requestId,
// //                       newDate: selectedDate!,
// //                       day: dayController.text,
// //                       time: timeController.text,
// //                     );

// //                     if (mounted) {
// //                       Navigator.pop(dialogContext);
// //                     }
// //                   },
// //                   child: const Text("Send"),
// //                 ),
// //               ],
// //             );
// //           },
// //         );
// //       },
// //     );
// //   }

// //   //--------------------------------------------------------
// //   // PRE SCHEDULE DIALOG
// //   //--------------------------------------------------------
// //   Future<void> openPreScheduleDialog(TodayClass item) async {
// //     DateTime? selectedDate;
// //     final dayController = TextEditingController();
// //     final timeController = TextEditingController();

// //     await showDialog(
// //       context: context,
// //       builder: (dialogContext) {
// //         return StatefulBuilder(
// //           builder: (context, setDialogState) {
// //             return AlertDialog(
// //               title: const Text("Pre-Schedule Class"),
// //               content: SingleChildScrollView(
// //                 child: Column(
// //                   mainAxisSize: MainAxisSize.min,
// //                   children: [
// //                     ElevatedButton(
// //                       onPressed: () async {
// //                         DateTime? picked = await showDatePicker(
// //                           context: context,
// //                           initialDate: DateTime.now(),
// //                           firstDate: DateTime.now(),
// //                           lastDate: DateTime(2035),
// //                         );

// //                         if (picked != null) {
// //                           selectedDate = picked;
// //                           dayController.text = _dayName(picked.weekday);
// //                           setDialogState(() {});
// //                         }
// //                       },
// //                       child: const Text("Select Date"),
// //                     ),
// //                     if (selectedDate != null)
// //                       Padding(
// //                         padding: const EdgeInsets.only(top: 8),
// //                         child: Text(selectedDate!.toString().split(" ")[0]),
// //                       ),
// //                     const SizedBox(height: 15),
// //                     TextField(
// //                       controller: dayController,
// //                       readOnly: true,
// //                       decoration: const InputDecoration(
// //                         labelText: "Day",
// //                         border: OutlineInputBorder(),
// //                       ),
// //                     ),
// //                     const SizedBox(height: 15),
// //                     TextField(
// //                       controller: timeController,
// //                       decoration: const InputDecoration(
// //                         labelText: "Time",
// //                         hintText: "04:00 PM",
// //                         border: OutlineInputBorder(),
// //                       ),
// //                     ),
// //                   ],
// //                 ),
// //               ),
// //               actions: [
// //                 TextButton(
// //                   onPressed: () => Navigator.pop(dialogContext),
// //                   child: const Text("Cancel"),
// //                 ),
// //                 ElevatedButton(
// //                   onPressed: () async {
// //                     if (selectedDate == null || timeController.text.isEmpty) {
// //                       ScaffoldMessenger.of(context).showSnackBar(
// //                         const SnackBar(content: Text("Fill all fields")),
// //                       );
// //                       return;
// //                     }

// //                     await createPreSchedule(
// //                       parentRequestId: item.requestId,
// //                       newDate: selectedDate!,
// //                       day: dayController.text,
// //                       time: timeController.text,
// //                     );

// //                     if (mounted) {
// //                       Navigator.pop(dialogContext);
// //                     }
// //                   },
// //                   child: const Text("Send"),
// //                 ),
// //               ],
// //             );
// //           },
// //         );
// //       },
// //     );
// //   }

// //   //--------------------------------------------------------
// //   // POST API CALLS
// //   //--------------------------------------------------------
// //   Future<void> createReschedule({
// //     required int parentRequestId,
// //     required DateTime newDate,
// //     required String day,
// //     required String time,
// //   }) async {
// //     try {
// //       final response = await ApiClient.post(
// //         "/api/Student/create-reschedule",
// //         {
// //           "parentRequestId": parentRequestId,
// //           "newClassDate": newDate.toIso8601String(),
// //           "day": day,
// //           "time": time,
// //         },
// //       );

// //       if (response.statusCode == 200) {
// //         if (mounted) {
// //           ScaffoldMessenger.of(context).showSnackBar(
// //             const SnackBar(content: Text("Reschedule request sent successfully")),
// //           );
// //           fetchTodayClasses();
// //         }
// //       } else {
// //         if (mounted) {
// //           ScaffoldMessenger.of(context).showSnackBar(
// //             SnackBar(
// //               content: Text(ApiClient.messageFromBody(response.body) ?? "Failed"),
// //             ),
// //           );
// //         }
// //       }
// //     } catch (e) {
// //       if (mounted) {
// //         ScaffoldMessenger.of(context).showSnackBar(
// //           SnackBar(content: Text("$e")),
// //         );
// //       }
// //     }
// //   }

// //   Future<void> createPreSchedule({
// //     required int parentRequestId,
// //     required DateTime newDate,
// //     required String day,
// //     required String time,
// //   }) async {
// //     try {
// //       final response = await ApiClient.post(
// //         "/api/Student/create-preschedule",
// //         {
// //           "parentRequestId": parentRequestId,
// //           "newClassDate": newDate.toIso8601String(),
// //           "day": day,
// //           "time": time,
// //         },
// //       );

// //       if (response.statusCode == 200) {
// //         if (mounted) {
// //           ScaffoldMessenger.of(context).showSnackBar(
// //             const SnackBar(content: Text("Pre-schedule request sent successfully")),
// //           );
// //           fetchTodayClasses();
// //         }
// //       } else {
// //         if (mounted) {
// //           ScaffoldMessenger.of(context).showSnackBar(
// //             SnackBar(
// //               content: Text(ApiClient.messageFromBody(response.body) ?? "Failed"),
// //             ),
// //           );
// //         }
// //       }
// //     } catch (e) {
// //       if (mounted) {
// //         ScaffoldMessenger.of(context).showSnackBar(
// //           SnackBar(content: Text("$e")),
// //         );
// //       }
// //     }
// //   }

// //   String _dayName(int weekday) {
// //     switch (weekday) {
// //       case 1: return "Monday";
// //       case 2: return "Tuesday";
// //       case 3: return "Wednesday";
// //       case 4: return "Thursday";
// //       case 5: return "Friday";
// //       case 6: return "Saturday";
// //       default: return "Sunday";
// //     }
// //   }

// //   @override
// //   Widget build(BuildContext context) {
// //     return Scaffold(
// //       appBar: AppBar(
// //         title: const Text("Today's Classes"),
// //         backgroundColor: Colors.teal,
// //       ),
// //       body: loading
// //           ? const Center(child: CircularProgressIndicator())
// //           : classes.isEmpty
// //               ? const Center(child: Text("No classes today"))
// //               : RefreshIndicator(
// //                   onRefresh: fetchTodayClasses,
// //                   child: ListView.builder(
// //                     padding: const EdgeInsets.all(15),
// //                     itemCount: classes.length,
// //                     itemBuilder: (context, index) {
// //                       final item = classes[index];
// //                       return Card(
// //                         margin: const EdgeInsets.only(bottom: 15),
// //                         elevation: 4,
// //                         shape: RoundedRectangleBorder(
// //                           borderRadius: BorderRadius.circular(15),
// //                         ),
// //                         child: Padding(
// //                           padding: const EdgeInsets.all(15),
// //                           child: Column(
// //                             crossAxisAlignment: CrossAxisAlignment.start,
// //                             children: [
// //                               Text(
// //                                 item.courseName,
// //                                 style: const TextStyle(
// //                                   fontSize: 18,
// //                                   fontWeight: FontWeight.bold,
// //                                 ),
// //                               ),
// //                               const SizedBox(height: 10),
// //                               Row(
// //                                 children: [
// //                                   const Icon(Icons.person, size: 18),
// //                                   const SizedBox(width: 8),
// //                                   Expanded(child: Text(item.tutorName)),
// //                                 ],
// //                               ),
// //                               const SizedBox(height: 8),
// //                               Row(
// //                                 children: [
// //                                   const Icon(Icons.calendar_month, size: 18),
// //                                   const SizedBox(width: 8),
// //                                   Text(item.classDate),
// //                                 ],
// //                               ),
// //                               const SizedBox(height: 8),
// //                               Row(
// //                                 children: [
// //                                   const Icon(Icons.today, size: 18),
// //                                   const SizedBox(width: 8),
// //                                   Text(item.day),
// //                                 ],
// //                               ),
// //                               const SizedBox(height: 8),
// //                               Row(
// //                                 children: [
// //                                   const Icon(Icons.access_time, size: 18),
// //                                   const SizedBox(width: 8),
// //                                   Text(item.time),
// //                                 ],
// //                               ),
// //                               const SizedBox(height: 8),
// //                               Row(
// //                                 children: [
// //                                   const Icon(Icons.info, size: 18),
// //                                   const SizedBox(width: 8),
// //                                   Text(item.status),
// //                                 ],
// //                               ),
// //                               const SizedBox(height: 20),
// //                               Row(
// //                                 children: [
// //                                   Expanded(
// //                                     child: ElevatedButton(
// //                                       style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
// //                                       onPressed: () => openRescheduleDialog(item),
// //                                       child: const Text("Re-Schedule"),
// //                                     ),
// //                                   ),
// //                                   const SizedBox(width: 10),
// //                                   Expanded(
// //                                     child: ElevatedButton(
// //                                       style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
// //                                       onPressed: () => openPreScheduleDialog(item),
// //                                       child: const Text("Pre-Schedule"),
// //                                     ),
// //                                   ),
// //                                 ],
// //                               ),
// //                             ],
// //                           ),
// //                         ),
// //                       );
// //                     },
// //                   ),
// //                 ),
// //     );
// //   }
// // }

// // ////////////////////////////////////////////////////////////
// // /// MODEL
// // ////////////////////////////////////////////////////////////
// // class TodayClass {
// //   final int requestId;
// //   final int tutorId;
// //   final String tutorName;
// //   final int courseId;
// //   final String courseName;
// //   final String classDate;
// //   final String day;
// //   final String time;
// //   final String requestType;
// //   final String status;
// //   final String requestDate;

// //   TodayClass({
// //     required this.requestId,
// //     required this.tutorId,
// //     required this.tutorName,
// //     required this.courseId,
// //     required this.courseName,
// //     required this.classDate,
// //     required this.day,
// //     required this.time,
// //     required this.requestType,
// //     required this.status,
// //     required this.requestDate,
// //   });

// //   factory TodayClass.fromJson(Map<String, dynamic> json) {
// //     return TodayClass(
// //       requestId: json["request_id"],
// //       tutorId: json["tutor_id"],
// //       tutorName: json["tutor_name"] ?? "",
// //       courseId: json["course_id"],
// //       courseName: json["course_name"] ?? "",
// //       classDate: json["class_date"].toString(),
// //       day: json["day"] ?? "",
// //       time: json["time"] ?? "",
// //       requestType: json["request_type"] ?? "",
// //       status: json["status"] ?? "",
// //       requestDate: json["request_date"].toString(),
// //     );
// //   }
// // }