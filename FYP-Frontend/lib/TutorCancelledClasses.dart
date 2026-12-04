import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:house_of_tutor/services/api_client.dart';

class TutorCancelledClasses extends StatefulWidget {
  const TutorCancelledClasses({super.key});

  @override
  State<TutorCancelledClasses> createState() => _TutorCancelledClassesState();
}

class _TutorCancelledClassesState extends State<TutorCancelledClasses> {
  // =========================================================
  // STATE VARIABLES
  // =========================================================

  bool isLoading = false;
  List<dynamic> cancelledClassesList = [];

  @override
  void initState() {
    super.initState();
    fetchCancelledClasses();
  }

  // =========================================================
  // FETCH CANCELLED CLASSES API
  // =========================================================

  Future<void> fetchCancelledClasses() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      final response = await ApiClient.get("/api/Tutor/cancel-classes");

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        if (decoded["success"] == true) {
          setState(() {
            cancelledClassesList = decoded["data"] ?? [];
          });
        }
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to load cancelled classes (${response.statusCode})"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
          backgroundColor: Colors.red,
        ),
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
  // RESCHEDULE CLASS
  //
  // INTEGRATION FIX:
  // The updated backend has NO "POST /api/Tutor/reschedule"
  // route (that call always 404'd). Rescheduling now works in
  // two steps, exactly like the Student side:
  //
  //   1) GET  /api/Tutor/available-slots/{requestId}/{requestType}
  //      -> { availableSlots: [ { day, time, classDate }, ... ] }
  //
  //   2) POST /api/Tutor/create-reschedule    (or create-preschedule)
  //      body (RescheduleRequestDto):
  //      {
  //        "parentRequestId": <id of the cancelled request>,
  //        "newClassDate":    "yyyy-MM-dd",
  //        "day":             "Monday",
  //        "time":            "10:00-11:00"
  //      }
  // =========================================================

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  Future<void> rescheduleClass(int requestId, String requestType) async {
    if (requestId <= 0) {
      _showSnack("Invalid request id. Please refresh the list.", isError: true);
      return;
    }

    final String type =
        requestType.trim().isEmpty ? "Reschedule" : requestType.trim();

    // ---------------------------------------------------------
    // STEP 1: FETCH AVAILABLE SLOTS
    // ---------------------------------------------------------

    List<dynamic> slots = [];

    try {
      final response = await ApiClient.get(
        "/api/Tutor/available-slots/$requestId/$type",
      );

      if (response.statusCode != 200) {
        _showSnack(
          ApiClient.messageFromBody(response.body) ??
              "Failed to load available slots (${response.statusCode})",
          isError: true,
        );
        return;
      }

      final decoded = jsonDecode(response.body);

      if (decoded is Map && decoded["availableSlots"] is List) {
        slots = decoded["availableSlots"];
      } else if (decoded is List) {
        slots = decoded;
      }

      if (slots.isEmpty) {
        _showSnack(
          "No available slots found for this class.",
          isError: true,
        );
        return;
      }
    } catch (e) {
      _showSnack("Error loading slots: $e", isError: true);
      return;
    }

    if (!mounted) return;

    // ---------------------------------------------------------
    // STEP 2: SLOT PICKER DIALOG
    // ---------------------------------------------------------

    String? selectedKey;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Row(
                children: [
                  Icon(Icons.refresh, color: Color(0xFF5C6BC0)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Reschedule Class",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: slots.map((slot) {
                      if (slot is! Map) {
                        return const SizedBox.shrink();
                      }

                      final String day =
                          slot["day"]?.toString() ?? "";
                      final String time =
                          slot["time"]?.toString() ?? "";
                      final String classDate =
                          (slot["classDate"] ?? slot["class_date"])
                                  ?.toString() ??
                              "";
                      final String dateOnly =
                          classDate.split("T").first;
                      final String key = "$dateOnly|$day|$time";
                      final bool isSelected = selectedKey == key;

                      return RadioListTile<String>(
                        value: key,
                        groupValue: selectedKey,
                        activeColor: const Color(0xFF5C6BC0),
                        contentPadding: EdgeInsets.zero,
                        onChanged: (value) {
                          setDialogState(() {
                            selectedKey = value;
                          });
                        },
                        title: Text(
                          "$day, $dateOnly",
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          time,
                          style: const TextStyle(fontSize: 13),
                        ),
                        selected: isSelected,
                      );
                    }).toList(),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5C6BC0),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: selectedKey == null
                      ? null
                      : () => Navigator.pop(dialogContext, true),
                  child: const Text("Confirm"),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true || selectedKey == null || !mounted) return;

    // ---------------------------------------------------------
    // STEP 3: CREATE THE RESCHEDULE / PRESCHEDULE REQUEST
    // ---------------------------------------------------------

    final List<String> parts = selectedKey!.split("|");

    final Map<String, dynamic> body = {
      "parentRequestId": requestId,
      "newClassDate": parts.isNotEmpty ? parts[0] : "",
      "day": parts.length > 1 ? parts[1] : "",
      "time": parts.length > 2 ? parts[2] : "",
    };

    try {
      final String endpoint = type.toLowerCase() == "preschedule"
          ? "/api/Tutor/create-preschedule"
          : "/api/Tutor/create-reschedule";

      final response = await ApiClient.post(endpoint, body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        String message = "Class rescheduled successfully.";

        try {
          final decoded = jsonDecode(response.body);

          if (decoded is Map && decoded["message"] != null) {
            message = decoded["message"].toString();
          }
        } catch (_) {}

        _showSnack(message);

        fetchCancelledClasses(); // Refresh list
      } else {
        String message = "Failed to reschedule class";

        try {
          final decoded = jsonDecode(response.body);

          if (decoded is Map && decoded["message"] != null) {
            message = decoded["message"].toString();
          }
        } catch (_) {
          message =
              ApiClient.messageFromBody(response.body) ?? message;
        }

        _showSnack(message, isError: true);
      }
    } catch (e) {
      _showSnack("Error: $e", isError: true);
    }
  }

  // =========================================================
  // GET INITIALS FOR AVATAR
  // =========================================================

  String _getInitials(String name) {
    if (name.trim().isEmpty) return "S";
    List<String> parts = name.trim().split(" ");
    if (parts.isNotEmpty) {
      return parts[0][0].toUpperCase();
    }
    return "S";
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 20),
          onPressed: () => Navigator.pop(context),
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
        child: isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF009688),
                ),
              )
            : Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // HEADER TITLE & SUBTITLE
                    const Text(
                      "Cancelled Classes",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Manage and reschedule missed sessions",
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // CANCELLED CLASSES LIST VIEW
                    Expanded(
                      child: cancelledClassesList.isEmpty
                          ? Center(
                              child: Text(
                                "No cancelled classes found",
                                style: TextStyle(
                                  fontSize: 15,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            )
                          : ListView.builder(
                              itemCount: cancelledClassesList.length,
                              itemBuilder: (context, index) {
                                final item = cancelledClassesList[index];

                                final int requestId = item["request_id"] ?? 0;
                                final String studentName = item["student_name"] ?? "Student Name";
                                final String courseName = item["course_name"] ?? "Course Name";
                                final String rawDate = item["class_date"]?.toString().split("T")[0] ?? "";
                                final String day = item["day"] ?? "";
                                final String time = item["time"] ?? "";
                                final String requestType = item["request_type"] ?? "Reschedule";
                                final String status = item["status"] ?? "Cancelled";

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 16),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: Colors.grey.shade200),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.03),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // TOP HEADER: AVATAR + NAME + STATUS BADGE
                                      Row(
                                        children: [
                                          Container(
                                            height: 45,
                                            width: 45,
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
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  studentName,
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.black87,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  courseName,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey.shade600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          // STATUS BADGE
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.red.shade50,
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              status,
                                              style: const TextStyle(
                                                color: Colors.redAccent,
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),

                                      // DATE & TIME CHIPS ROW
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: Colors.grey.shade100,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.calendar_today_outlined, size: 13, color: Colors.grey.shade700),
                                                const SizedBox(width: 6),
                                                Text(
                                                  rawDate,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey.shade800,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                              decoration: BoxDecoration(
                                                color: Colors.grey.shade100,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(Icons.access_time_outlined, size: 13, color: Colors.grey.shade700),
                                                  const SizedBox(width: 6),
                                                  Flexible(
                                                    child: Text(
                                                      "$day, $time",
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color: Colors.grey.shade800,
                                                        fontWeight: FontWeight.w500,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),

                                      // REQUEST TYPE CHIP
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade100,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.bookmark_border, size: 13, color: Colors.grey.shade700),
                                            const SizedBox(width: 6),
                                            Text(
                                              requestType,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey.shade800,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),

                                      const Padding(
                                        padding: EdgeInsets.symmetric(vertical: 12),
                                        child: Divider(height: 1),
                                      ),

                                      // RESCHEDULE CLASS BUTTON
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF5C6BC0),
                                            elevation: 0,
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                          ),
                                          onPressed: () => rescheduleClass(requestId, requestType),
                                          child: const Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(Icons.refresh, color: Colors.white, size: 16),
                                              SizedBox(width: 6),
                                              Text(
                                                "Reschedule Class",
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
                              },
                            ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
















































// import 'dart:convert';

// import 'package:flutter/material.dart';
// import 'package:house_of_tutor/services/api_client.dart';

// class TutorCancelledClasses extends StatefulWidget {
//   const TutorCancelledClasses({super.key});

//   @override
//   State<TutorCancelledClasses> createState() => _TutorCancelledClassesState();
// }

// class _TutorCancelledClassesState extends State<TutorCancelledClasses> {
//   // =========================================================
//   // STATE VARIABLES
//   // =========================================================

//   bool isLoading = false;
//   List<dynamic> cancelledClassesList = [];

//   @override
//   void initState() {
//     super.initState();
//     fetchCancelledClasses();
//   }

//   // =========================================================
//   // FETCH CANCELLED CLASSES API
//   // =========================================================

//   Future<void> fetchCancelledClasses() async {
//     if (!mounted) return;

//     setState(() {
//       isLoading = true;
//     });

//     try {
//       final response = await ApiClient.get("/api/Tutor/cancel-classes");

//       if (response.statusCode == 200) {
//         final decoded = jsonDecode(response.body);

//         if (decoded["success"] == true) {
//           setState(() {
//             cancelledClassesList = decoded["data"] ?? [];
//           });
//         }
//       } else {
//         if (!mounted) return;
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text("Failed to load cancelled classes (${response.statusCode})"),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text("Error: $e"),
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

//   // =========================================================
//   // RESCHEDULE CLASS API
//   // =========================================================

//   Future<void> rescheduleClass(int requestId) async {
//     try {
//       final response = await ApiClient.post(
//         "/api/Tutor/reschedule",
//         {
//           "requestId": requestId,
//         },
//       );

//       if (response.statusCode == 200) {
//         final decoded = jsonDecode(response.body);
//         final message = decoded["message"] ?? "Class rescheduled successfully.";

//         if (!mounted) return;
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(message),
//             backgroundColor: Colors.green,
//           ),
//         );
//         fetchCancelledClasses(); // Refresh list
//       } else {
//         final decoded = jsonDecode(response.body);
//         final message = decoded["message"] ?? "Failed to reschedule class";
//         if (!mounted) return;
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(message),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text("Error: $e"),
//           backgroundColor: Colors.red,
//         ),
//       );
//     }
//   }

//   // =========================================================
//   // GET INITIALS FOR AVATAR
//   // =========================================================

//   String _getInitials(String name) {
//     if (name.trim().isEmpty) return "S";
//     List<String> parts = name.trim().split(" ");
//     if (parts.isNotEmpty) {
//       return parts[0][0].toUpperCase();
//     }
//     return "S";
//   }

//   // =========================================================
//   // BUILD
//   // =========================================================

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFFF5F7FA),
//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         centerTitle: true,
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 20),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Container(
//               height: 28,
//               width: 28,
//               decoration: BoxDecoration(
//                 color: Colors.teal.shade50,
//                 borderRadius: BorderRadius.circular(6),
//               ),
//               child: const Icon(
//                 Icons.school,
//                 color: Color(0xFF00695C),
//                 size: 18,
//               ),
//             ),
//             const SizedBox(width: 8),
//             const Text(
//               "House of Tutor",
//               style: TextStyle(
//                 color: Colors.black87,
//                 fontSize: 16,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//           ],
//         ),
//       ),
//       body: SafeArea(
//         child: isLoading
//             ? const Center(
//                 child: CircularProgressIndicator(
//                   color: Color(0xFF009688),
//                 ),
//               )
//             : Padding(
//                 padding: const EdgeInsets.all(16.0),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     // HEADER TITLE & SUBTITLE
//                     const Text(
//                       "Cancelled Classes",
//                       style: TextStyle(
//                         fontSize: 22,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.black87,
//                       ),
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       "Manage and reschedule missed sessions",
//                       style: TextStyle(
//                         fontSize: 13,
//                         color: Colors.grey.shade600,
//                       ),
//                     ),
//                     const SizedBox(height: 16),

//                     // CANCELLED CLASSES LIST VIEW
//                     Expanded(
//                       child: cancelledClassesList.isEmpty
//                           ? Center(
//                               child: Text(
//                                 "No cancelled classes found",
//                                 style: TextStyle(
//                                   fontSize: 15,
//                                   color: Colors.grey.shade600,
//                                 ),
//                               ),
//                             )
//                           : ListView.builder(
//                               itemCount: cancelledClassesList.length,
//                               itemBuilder: (context, index) {
//                                 final item = cancelledClassesList[index];

//                                 final int requestId = item["request_id"] ?? 0;
//                                 final String studentName = item["student_name"] ?? "Student Name";
//                                 final String courseName = item["course_name"] ?? "Course Name";
//                                 final String rawDate = item["class_date"]?.toString().split("T")[0] ?? "";
//                                 final String day = item["day"] ?? "";
//                                 final String time = item["time"] ?? "";
//                                 final String requestType = item["request_type"] ?? "Reschedule";
//                                 final String status = item["status"] ?? "Cancelled";

//                                 return Container(
//                                   margin: const EdgeInsets.only(bottom: 16),
//                                   padding: const EdgeInsets.all(16),
//                                   decoration: BoxDecoration(
//                                     color: Colors.white,
//                                     borderRadius: BorderRadius.circular(16),
//                                     border: Border.all(color: Colors.grey.shade200),
//                                     boxShadow: [
//                                       BoxShadow(
//                                         color: Colors.black.withOpacity(0.03),
//                                         blurRadius: 8,
//                                         offset: const Offset(0, 2),
//                                       ),
//                                     ],
//                                   ),
//                                   child: Column(
//                                     crossAxisAlignment: CrossAxisAlignment.start,
//                                     children: [
//                                       // TOP HEADER: AVATAR + NAME + STATUS BADGE
//                                       Row(
//                                         children: [
//                                           Container(
//                                             height: 45,
//                                             width: 45,
//                                             decoration: BoxDecoration(
//                                               color: Colors.indigo.shade50,
//                                               borderRadius: BorderRadius.circular(25),
//                                             ),
//                                             child: Center(
//                                               child: Text(
//                                                 _getInitials(studentName),
//                                                 style: TextStyle(
//                                                   color: Colors.indigo.shade700,
//                                                   fontWeight: FontWeight.bold,
//                                                   fontSize: 15,
//                                                 ),
//                                               ),
//                                             ),
//                                           ),
//                                           const SizedBox(width: 12),
//                                           Expanded(
//                                             child: Column(
//                                               crossAxisAlignment: CrossAxisAlignment.start,
//                                               children: [
//                                                 Text(
//                                                   studentName,
//                                                   style: const TextStyle(
//                                                     fontSize: 16,
//                                                     fontWeight: FontWeight.bold,
//                                                     color: Colors.black87,
//                                                   ),
//                                                 ),
//                                                 const SizedBox(height: 2),
//                                                 Text(
//                                                   courseName,
//                                                   style: TextStyle(
//                                                     fontSize: 12,
//                                                     color: Colors.grey.shade600,
//                                                   ),
//                                                 ),
//                                               ],
//                                             ),
//                                           ),
//                                           // STATUS BADGE
//                                           Container(
//                                             padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//                                             decoration: BoxDecoration(
//                                               color: Colors.red.shade50,
//                                               borderRadius: BorderRadius.circular(20),
//                                             ),
//                                             child: Text(
//                                               status,
//                                               style: const TextStyle(
//                                                 color: Colors.redAccent,
//                                                 fontSize: 11,
//                                                 fontWeight: FontWeight.bold,
//                                               ),
//                                             ),
//                                           ),
//                                         ],
//                                       ),
//                                       const SizedBox(height: 14),

//                                       // DATE & TIME CHIPS ROW
//                                       Row(
//                                         children: [
//                                           Container(
//                                             padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
//                                             decoration: BoxDecoration(
//                                               color: Colors.grey.shade100,
//                                               borderRadius: BorderRadius.circular(8),
//                                             ),
//                                             child: Row(
//                                               mainAxisSize: MainAxisSize.min,
//                                               children: [
//                                                 Icon(Icons.calendar_today_outlined, size: 13, color: Colors.grey.shade700),
//                                                 const SizedBox(width: 6),
//                                                 Text(
//                                                   rawDate,
//                                                   style: TextStyle(
//                                                     fontSize: 12,
//                                                     color: Colors.grey.shade800,
//                                                     fontWeight: FontWeight.w500,
//                                                   ),
//                                                 ),
//                                               ],
//                                             ),
//                                           ),
//                                           const SizedBox(width: 8),
//                                           Expanded(
//                                             child: Container(
//                                               padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
//                                               decoration: BoxDecoration(
//                                                 color: Colors.grey.shade100,
//                                                 borderRadius: BorderRadius.circular(8),
//                                               ),
//                                               child: Row(
//                                                 mainAxisSize: MainAxisSize.min,
//                                                 children: [
//                                                   Icon(Icons.access_time_outlined, size: 13, color: Colors.grey.shade700),
//                                                   const SizedBox(width: 6),
//                                                   Flexible(
//                                                     child: Text(
//                                                       "$day, $time",
//                                                       overflow: TextOverflow.ellipsis,
//                                                       style: TextStyle(
//                                                         fontSize: 12,
//                                                         color: Colors.grey.shade800,
//                                                         fontWeight: FontWeight.w500,
//                                                       ),
//                                                     ),
//                                                   ),
//                                                 ],
//                                               ),
//                                             ),
//                                           ),
//                                         ],
//                                       ),
//                                       const SizedBox(height: 10),

//                                       // REQUEST TYPE CHIP
//                                       Container(
//                                         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
//                                         decoration: BoxDecoration(
//                                           color: Colors.grey.shade100,
//                                           borderRadius: BorderRadius.circular(8),
//                                         ),
//                                         child: Row(
//                                           mainAxisSize: MainAxisSize.min,
//                                           children: [
//                                             Icon(Icons.bookmark_border, size: 13, color: Colors.grey.shade700),
//                                             const SizedBox(width: 6),
//                                             Text(
//                                               requestType,
//                                               style: TextStyle(
//                                                 fontSize: 12,
//                                                 color: Colors.grey.shade800,
//                                                 fontWeight: FontWeight.w500,
//                                               ),
//                                             ),
//                                           ],
//                                         ),
//                                       ),

//                                       const Padding(
//                                         padding: EdgeInsets.symmetric(vertical: 12),
//                                         child: Divider(height: 1),
//                                       ),

//                                       // RESCHEDULE CLASS BUTTON
//                                       SizedBox(
//                                         width: double.infinity,
//                                         child: ElevatedButton(
//                                           style: ElevatedButton.styleFrom(
//                                             backgroundColor: const Color(0xFF5C6BC0),
//                                             elevation: 0,
//                                             padding: const EdgeInsets.symmetric(vertical: 12),
//                                             shape: RoundedRectangleBorder(
//                                               borderRadius: BorderRadius.circular(10),
//                                             ),
//                                           ),
//                                           onPressed: () => rescheduleClass(requestId),
//                                           child: const Row(
//                                             mainAxisAlignment: MainAxisAlignment.center,
//                                             children: [
//                                               Icon(Icons.refresh, color: Colors.white, size: 16),
//                                               SizedBox(width: 6),
//                                               Text(
//                                                 "Reschedule Class",
//                                                 style: TextStyle(
//                                                   color: Colors.white,
//                                                   fontWeight: FontWeight.bold,
//                                                   fontSize: 13,
//                                                 ),
//                                               ),
//                                             ],
//                                           ),
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                                 );
//                               },
//                             ),
//                     ),
//                   ],
//                 ),
//               ),
//       ),
//     );
//   }
// }