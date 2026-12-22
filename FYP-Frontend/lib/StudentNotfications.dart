
import 'package:flutter/material.dart';
import 'package:house_of_tutor/AttendanceUpdates.dart';
import 'package:house_of_tutor/AttendanceWidgets.dart';
import 'package:house_of_tutor/services/api_client.dart';

class StudentNotfications extends StatefulWidget {
  const StudentNotfications({Key? key}) : super(key: key);

  @override
  State<StudentNotfications> createState() =>
      _StudentNotficationsState();
}

class _StudentNotficationsState extends State<StudentNotfications> {
  bool isLoading = true;

  List<dynamic> requestList = [];

  String errorMessage = '';

  int? processingRequestId;

  int totalRequests = 0;

  @override
  void initState() {
    super.initState();
    fetchRequests();
  }

  // ============================================================
  // FETCH RESCHEDULE / PRESCHEDULE REQUESTS
  // ============================================================

  Future<void> fetchRequests() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      final response = await ApiClient.get(
        '/api/Student/pre-reschedule-requests',
      );

      if (response.statusCode == 200) {
        final data = await ApiClient.decodeJson(response);

        // Backend response:
        // {
        //   "totalRequests": 2,
        //   "requests": [...]
        // }

        if (data is Map) {
          final requests = data['requests'];

          if (!mounted) return;

          setState(() {
            requestList = requests is List ? requests : [];

            totalRequests =
                int.tryParse(data['totalRequests']?.toString() ?? '') ??
                requestList.length;

            isLoading = false;
            errorMessage = '';
          });
        } else {
          if (!mounted) return;

          setState(() {
            requestList = [];
            totalRequests = 0;
            isLoading = false;
            errorMessage = 'Invalid response received from server.';
          });
        }
      } else {
        final message = ApiClient.messageFromBody(response.body) ??
            'Failed to load requests: ${response.statusCode}';

        if (!mounted) return;

        setState(() {
          errorMessage = message;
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
  // ACCEPT REQUEST
  // ============================================================

  Future<void> handleAccept(
    int requestId,
    String requestType,
  ) async {
    if (processingRequestId != null) return;

    final type = requestType.trim().toLowerCase();

    String endpoint;

    if (type == 'reschedule') {
      endpoint = '/api/Student/accept-reschedule/$requestId';
    } else if (type == 'preschedule') {
      endpoint = '/api/Student/accept-preschedule/$requestId';
    } else {
      showMessage(
        'Invalid request type: $requestType',
        isError: true,
      );
      return;
    }

    setState(() {
      processingRequestId = requestId;
    });

    try {
      final response = await ApiClient.post(
        endpoint,
        null,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage(
          '$requestType request accepted successfully.',
        );

        await fetchRequests();
      } else {
        final message =
            ApiClient.messageFromBody(response.body) ??
            'Failed to accept request.';

        showMessage(message, isError: true);
      }
    } catch (e) {
      if (mounted) {
        showMessage(
          'Error accepting request: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          processingRequestId = null;
        });
      }
    }
  }

  // ============================================================
  // REJECT REQUEST
  // ============================================================

  Future<void> handleReject(int requestId) async {
    if (processingRequestId != null) return;

    setState(() {
      processingRequestId = requestId;
    });

    try {
      final response = await ApiClient.post(
        '/api/Student/reject-request/$requestId',
        null,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage('Schedule request rejected successfully.');

        await fetchRequests();
      } else {
        final message =
            ApiClient.messageFromBody(response.body) ??
            'Failed to reject request.';

        showMessage(message, isError: true);
      }
    } catch (e) {
      if (mounted) {
        showMessage(
          'Error rejecting request: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          processingRequestId = null;
        });
      }
    }
  }

  // ============================================================
  // SHOW MESSAGE
  // ============================================================

  void showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ============================================================
  // FORMAT DATE
  // ============================================================

  String formatDate(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return 'Not provided';
    }

    try {
      final date = DateTime.parse(value.toString());

      return '${date.day.toString().padLeft(2, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.year}';
    } catch (_) {
      return value.toString();
    }
  }

  // ============================================================
  // BUILD DETAIL ROW
  // ============================================================

  Widget buildDetailRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 17,
          color: Colors.grey.shade600,
        ),

        const SizedBox(width: 8),

        SizedBox(
          width: 105,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),

        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black87,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // REQUEST CARD
  // ============================================================

  Widget buildRequestCard(dynamic req) {
    final requestType =
        req['request_type']?.toString() ?? 'Request';

    final status =
        req['status']?.toString() ?? 'Unknown';

    final day = req['day']?.toString() ?? '';

    final time = req['time']?.toString() ?? '';

    final classDate = formatDate(req['class_date']);

    final originalClassDate =
        formatDate(req['original_class_date']);

    final tutorName =
        req['tutor_name']?.toString() ?? 'Not provided';

    final courseName =
        req['course_name']?.toString() ?? 'Not provided';

    final requestDate =
        formatDate(req['request_date']);

    final requestId = int.tryParse(
      req['request_id']?.toString() ?? '',
    );

    final type = requestType.toLowerCase();

    final bool isReschedule = type == 'reschedule';

    final bool isPreschedule = type == 'preschedule';

    final bool isProcessing =
        requestId != null &&
        processingRequestId == requestId;

    final bool isPending = status == 'RequestedByTutor';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(16),

        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          // ==================================================
          // REQUEST TYPE AND STATUS
          // ==================================================

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,

            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),

                decoration: BoxDecoration(
                  color: Colors.teal.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),

                child: Row(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    Icon(
                      isReschedule
                          ? Icons.update
                          : Icons.event_available,

                      size: 15,

                      color: Colors.teal,
                    ),

                    const SizedBox(width: 5),

                    Text(
                      requestType,

                      style: const TextStyle(
                        color: Colors.teal,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),

                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),

                child: Row(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    const Icon(
                      Icons.circle,
                      size: 8,
                      color: Colors.amber,
                    ),

                    const SizedBox(width: 5),

                    Text(
                      status,

                      style: const TextStyle(
                        color: Colors.amber,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ==================================================
          // NEW CLASS TIME
          // ==================================================

          const Text(
            'New Class Schedule',

            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            '$day, $time',

            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),

          const SizedBox(height: 14),

          // ==================================================
          // REQUEST DETAILS
          // ==================================================

          Container(
            padding: const EdgeInsets.all(12),

            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
            ),

            child: Column(
              children: [
                buildDetailRow(
                  Icons.calendar_today_outlined,
                  'New Date:',
                  classDate,
                ),

                const SizedBox(height: 10),

                buildDetailRow(
                  Icons.event_busy_outlined,
                  'Original Date:',
                  originalClassDate,
                ),

                const SizedBox(height: 10),

                buildDetailRow(
                  Icons.person_outline,
                  'Tutor:',
                  tutorName,
                ),

                const SizedBox(height: 10),

                buildDetailRow(
                  Icons.book_outlined,
                  'Course:',
                  courseName,
                ),

                const SizedBox(height: 10),

                buildDetailRow(
                  Icons.access_time,
                  'Request Date:',
                  requestDate,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ==================================================
          // ACCEPT / REJECT BUTTONS
          // ==================================================

          if (isPending && requestId != null)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: processingRequestId != null
                        ? null
                        : () => handleAccept(
                              requestId,
                              requestType,
                            ),

                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white,
                      elevation: 0,

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),

                      padding: const EdgeInsets.symmetric(
                        vertical: 13,
                      ),
                    ),

                    icon: isProcessing
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(
                            Icons.check,
                            size: 17,
                          ),

                    label: const Text(
                      'Accept',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: processingRequestId != null
                        ? null
                        : () => handleReject(requestId),

                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,

                      side: const BorderSide(
                        color: Colors.redAccent,
                      ),

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),

                      padding: const EdgeInsets.symmetric(
                        vertical: 13,
                      ),
                    ),

                    icon: const Icon(
                      Icons.close,
                      size: 17,
                    ),

                    label: const Text(
                      'Reject',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),

              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),

              child: const Text(
                'This request is no longer pending.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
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
      backgroundColor: Colors.grey[100],

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,

        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios,
            color: Colors.black87,
          ),

          onPressed: () => Navigator.pop(context),
        ),

        title: Row(
          mainAxisSize: MainAxisSize.min,

          children: const [
            Icon(
              Icons.school,
              color: Colors.teal,
            ),

            SizedBox(width: 8),

            Text(
              'House of Tutor',

              style: TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),

        centerTitle: true,

        actions: [
          IconButton(
            onPressed: fetchRequests,

            icon: const Icon(
              Icons.refresh,
              color: Colors.teal,
            ),
          ),
        ],
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Colors.teal,
              ),
            )

          : errorMessage.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),

                    child: Column(
                      mainAxisSize: MainAxisSize.min,

                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 45,
                        ),

                        const SizedBox(height: 12),

                        Text(
                          errorMessage,

                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 14,
                          ),

                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 16),

                        ElevatedButton.icon(
                          onPressed: fetchRequests,

                          icon: const Icon(Icons.refresh),

                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )

              : RefreshIndicator(
                  color: Colors.teal,
                  onRefresh: fetchRequests,

                  child: Padding(
                    padding: const EdgeInsets.all(16),

                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        const Text(
                          'Schedule Requests',

                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),

                        const SizedBox(height: 4),

                        const Text(
                          'Review and manage class pre-schedule and reschedule requests.',

                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey,
                          ),
                        ),

                        const SizedBox(height: 12),

                        // MAKE-UP CLASS NOTIFICATIONS
                        const AttendanceUpdatesBanner(
                          role: AttendanceRole.student,
                        ),

                        // REQUEST COUNT
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),

                          decoration: BoxDecoration(
                            color: Colors.teal.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),

                          child: Row(
                            children: [
                              const Icon(
                                Icons.notifications_active_outlined,
                                color: Colors.teal,
                                size: 18,
                              ),

                              const SizedBox(width: 8),

                              Text(
                                '$totalRequests Schedule Requests',

                                style: const TextStyle(
                                  color: Colors.teal,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        Expanded(
                          child: requestList.isEmpty
                              ? ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),

                                  children: const [
                                    SizedBox(height: 120),

                                    Icon(
                                      Icons.event_available,
                                      size: 55,
                                      color: Colors.grey,
                                    ),

                                    SizedBox(height: 12),

                                    Center(
                                      child: Text(
                                        'No pending schedule requests found.',

                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ],
                                )

                              : ListView.builder(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),

                                  itemCount: requestList.length,

                                  itemBuilder: (context, index) {
                                    return buildRequestCard(
                                      requestList[index],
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

// class StudentNotifications extends StatefulWidget {
//   const StudentNotifications({super.key});

//   @override
//   State<StudentNotifications> createState() =>
//       _StudentNotificationsState();
// }

// class _StudentNotificationsState
//     extends State<StudentNotifications> {

//   bool loading = true;

//   List requests = [];

//   @override
//   void initState() {
//     super.initState();
//     fetchRequests();
//   }

//   // ================= FETCH =================

//   Future<void> fetchRequests() async {

//     setState(() {
//       loading = true;
//     });

//     try {

//       final response = await ApiClient.get(
//         "/api/Student/pre-reschedule-requests",
//       );

//       print(response.body);

//       if (response.statusCode == 200) {

//         final data = jsonDecode(
//           utf8.decode(response.bodyBytes),
//         );

//         setState(() {
//           requests = data;
//         });
//       }

//     } catch (e) {

//       print(e);

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(e.toString()),
//         ),
//       );
//     }

//     setState(() {
//       loading = false;
//     });
//   }

//   // ================= ACCEPT =================

//   Future<void> acceptRequest(
//     int requestId,
//     String type,
//   ) async {

//     try {

//       String endpoint = "";

//       if (type == "Preschedule") {

//         endpoint =
//             "/api/Student/accept-preschedule/$requestId";

//       } else {

//         endpoint =
//             "/api/Student/accept-reschedule/$requestId";
//       }

//       final response =
//           await ApiClient.post(endpoint, {});

//       print(response.body);

//       if (response.statusCode == 200) {

//         ScaffoldMessenger.of(context)
//             .showSnackBar(

//           const SnackBar(
//             content:
//                 Text("Request Accepted"),
//           ),
//         );

//         fetchRequests();

//       } else {

//         ScaffoldMessenger.of(context)
//             .showSnackBar(

//           const SnackBar(
//             content:
//                 Text("Accept Failed"),
//           ),
//         );
//       }

//     } catch (e) {

//       ScaffoldMessenger.of(context)
//           .showSnackBar(
//         SnackBar(
//           content: Text(e.toString()),
//         ),
//       );
//     }
//   }

//   // ================= REJECT =================

//   Future<void> rejectRequest(
//     int requestId,
//   ) async {

//     try {

//       final response = await ApiClient.post(
//         "/api/Student/reject-request/$requestId",
//         {},
//       );

//       print(response.body);

//       if (response.statusCode == 200) {

//         ScaffoldMessenger.of(context)
//             .showSnackBar(

//           const SnackBar(
//             content:
//                 Text("Request Rejected"),
//           ),
//         );

//         fetchRequests();

//       } else {

//         ScaffoldMessenger.of(context)
//             .showSnackBar(

//           const SnackBar(
//             content:
//                 Text("Reject Failed"),
//           ),
//         );
//       }

//     } catch (e) {

//       ScaffoldMessenger.of(context)
//           .showSnackBar(

//         SnackBar(
//           content: Text(e.toString()),
//         ),
//       );
//     }
//   }

//   @override
//   Widget build(BuildContext context) {

//     return Scaffold(

//       backgroundColor:
//           const Color(0xfff5f5f5),

//       appBar: AppBar(

//         backgroundColor: Colors.white,

//         elevation: 1,

//         leading: IconButton(

//           icon: const Icon(
//             Icons.arrow_back,
//             color: Colors.black,
//           ),

//           onPressed: () {
//             Navigator.pop(context);
//           },
//         ),

//         centerTitle: true,

//         title: Column(
//           children: [

//             Image.asset(
//               "assets/images/logo.png",
//               height: 35,
//             ),

//             const SizedBox(height: 4),

//             const Text(

//               "House of Tutor",

//               style: TextStyle(
//                 color: Colors.teal,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//           ],
//         ),
//       ),

//       body: loading

//           ? const Center(
//               child:
//                   CircularProgressIndicator(),
//             )

//           : requests.isEmpty

//               ? const Center(

//                   child: Text(
//                     "No Requests Found",
//                     style: TextStyle(
//                       fontSize: 18,
//                     ),
//                   ),
//                 )

//               : ListView.builder(

//                   padding:
//                       const EdgeInsets.all(16),

//                   itemCount: requests.length,

//                   itemBuilder: (context, index) {

//                     final item = requests[index];

//                     return Container(

//                       margin:
//                           const EdgeInsets.only(
//                         bottom: 20,
//                       ),

//                       padding:
//                           const EdgeInsets.all(20),

//                       decoration: BoxDecoration(

//                         color: Colors.white,

//                         borderRadius:
//                             BorderRadius.circular(
//                                 24),

//                         boxShadow: [

//                           BoxShadow(

//                             color: Colors.black
//                                 .withOpacity(0.08),

//                             blurRadius: 8,

//                             offset:
//                                 const Offset(0, 3),
//                           )
//                         ],
//                       ),

//                       child: Column(

//                         crossAxisAlignment:
//                             CrossAxisAlignment.start,

//                         children: [

//                           // ================= TYPE =================

//                           Container(

//                             padding:
//                                 const EdgeInsets.symmetric(
//                               horizontal: 18,
//                               vertical: 8,
//                             ),

//                             decoration: BoxDecoration(

//                               color:
//                                   item["request_type"] ==
//                                           "Reschedule"
//                                       ? Colors.orange
//                                       : Colors.teal,

//                               borderRadius:
//                                   BorderRadius.circular(
//                                       30),
//                             ),

//                             child: Text(

//                               item["request_type"],

//                               style: const TextStyle(
//                                 color: Colors.white,
//                                 fontWeight:
//                                     FontWeight.bold,
//                               ),
//                             ),
//                           ),

//                           const SizedBox(height: 22),

//                           // ================= TIME =================

//                           Text(

//                             "${item["day"]} , ${item["time"]}",

//                             style: const TextStyle(

//                               fontSize: 30,

//                               color: Colors.teal,

//                               fontWeight:
//                                   FontWeight.bold,
//                             ),
//                           ),

//                           const SizedBox(height: 18),

//                           // ================= DATE =================

//                           Text(

//                             "📅 Date : ${item["class_date"]}",

//                             style: const TextStyle(
//                               fontSize: 18,
//                             ),
//                           ),

//                           const SizedBox(height: 10),

//                           // ================= TUTOR =================

//                           Text(

//                             "🧑‍🏫 Tutor : ${item["tutor_name"]}",

//                             style: const TextStyle(
//                               fontSize: 18,
//                             ),
//                           ),

//                           const SizedBox(height: 10),

//                           // ================= COURSE =================

//                           Text(

//                             "📘 Course : ${item["course_name"]}",

//                             style: const TextStyle(
//                               fontSize: 18,
//                             ),
//                           ),

//                           const SizedBox(height: 18),

//                           const Text(

//                             "• Pending",

//                             style: TextStyle(

//                               color: Colors.orange,

//                               fontSize: 18,

//                               fontWeight:
//                                   FontWeight.bold,
//                             ),
//                           ),

//                           const SizedBox(height: 25),

//                           Row(
//                             children: [

//                               // ================= ACCEPT =================

//                               Expanded(

//                                 child: ElevatedButton(

//                                   style:
//                                       ElevatedButton
//                                           .styleFrom(

//                                     backgroundColor:
//                                         Colors.teal,

//                                     padding:
//                                         const EdgeInsets.symmetric(
//                                       vertical: 16,
//                                     ),

//                                     shape:
//                                         RoundedRectangleBorder(
//                                       borderRadius:
//                                           BorderRadius.circular(
//                                               40),
//                                     ),
//                                   ),

//                                   onPressed: () {

//                                     acceptRequest(

//                                       item["request_id"],

//                                       item["request_type"],
//                                     );
//                                   },

//                                   child: const Text(

//                                     "✓ Accept",

//                                     style: TextStyle(

//                                       color: Colors.white,

//                                       fontSize: 18,

//                                       fontWeight:
//                                           FontWeight.bold,
//                                     ),
//                                   ),
//                                 ),
//                               ),

//                               const SizedBox(width: 16),

//                               // ================= REJECT =================

//                               Expanded(

//                                 child: OutlinedButton(

//                                   style:
//                                       OutlinedButton
//                                           .styleFrom(

//                                     padding:
//                                         const EdgeInsets.symmetric(
//                                       vertical: 16,
//                                     ),

//                                     side: const BorderSide(
//                                       color: Colors.red,
//                                     ),

//                                     shape:
//                                         RoundedRectangleBorder(
//                                       borderRadius:
//                                           BorderRadius.circular(
//                                               40),
//                                     ),
//                                   ),

//                                   onPressed: () {

//                                     rejectRequest(
//                                       item["request_id"],
//                                     );
//                                   },

//                                   child: const Text(

//                                     "✕ Reject",

//                                     style: TextStyle(

//                                       color: Colors.red,

//                                       fontSize: 18,

//                                       fontWeight:
//                                           FontWeight.bold,
//                                     ),
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ],
//                       ),
//                     );
//                   },
//                 ),
//     );
//   }
// }


















// import 'package:flutter/material.dart';
// import 'package:house_of_tutor/services/api_client.dart';

// class StudentNotfications extends StatefulWidget {
//   const StudentNotfications({Key? key}) : super(key: key);

//   @override
//   State<StudentNotfications> createState() =>
//       _StudentNotficationsState();
// }

// class _StudentNotficationsState extends State<StudentNotfications> {
//   bool isLoading = true;

//   List<dynamic> requestList = [];

//   String errorMessage = '';

//   int? processingRequestId;

//   int totalRequests = 0;

//   @override
//   void initState() {
//     super.initState();
//     fetchRequests();
//   }

//   // ============================================================
//   // FETCH RESCHEDULE / PRESCHEDULE REQUESTS
//   // ============================================================

//   Future<void> fetchRequests() async {
//     if (!mounted) return;

//     setState(() {
//       isLoading = true;
//       errorMessage = '';
//     });

//     try {
//       final response = await ApiClient.get(
//         '/api/Student/pre-reschedule-requests',
//       );

//       if (response.statusCode == 200) {
//         final data = await ApiClient.decodeJson(response);

//         // Backend response:
//         // {
//         //   "totalRequests": 2,
//         //   "requests": [...]
//         // }

//         if (data is Map) {
//           final requests = data['requests'];

//           if (!mounted) return;

//           setState(() {
//             requestList = requests is List ? requests : [];

//             totalRequests =
//                 int.tryParse(data['totalRequests']?.toString() ?? '') ??
//                 requestList.length;

//             isLoading = false;
//             errorMessage = '';
//           });
//         } else {
//           if (!mounted) return;

//           setState(() {
//             requestList = [];
//             totalRequests = 0;
//             isLoading = false;
//             errorMessage = 'Invalid response received from server.';
//           });
//         }
//       } else {
//         final message = ApiClient.messageFromBody(response.body) ??
//             'Failed to load requests: ${response.statusCode}';

//         if (!mounted) return;

//         setState(() {
//           errorMessage = message;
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
//   // ACCEPT REQUEST
//   // ============================================================

//   Future<void> handleAccept(
//     int requestId,
//     String requestType,
//   ) async {
//     if (processingRequestId != null) return;

//     final type = requestType.trim().toLowerCase();

//     String endpoint;

//     if (type == 'reschedule') {
//       endpoint = '/api/Student/accept-reschedule/$requestId';
//     } else if (type == 'preschedule') {
//       endpoint = '/api/Student/accept-preschedule/$requestId';
//     } else {
//       showMessage(
//         'Invalid request type: $requestType',
//         isError: true,
//       );
//       return;
//     }

//     setState(() {
//       processingRequestId = requestId;
//     });

//     try {
//       final response = await ApiClient.post(
//         endpoint,
//         null,
//       );

//       if (!mounted) return;

//       if (response.statusCode == 200) {
//         showMessage(
//           '$requestType request accepted successfully.',
//         );

//         await fetchRequests();
//       } else {
//         final message =
//             ApiClient.messageFromBody(response.body) ??
//             'Failed to accept request.';

//         showMessage(message, isError: true);
//       }
//     } catch (e) {
//       if (mounted) {
//         showMessage(
//           'Error accepting request: $e',
//           isError: true,
//         );
//       }
//     } finally {
//       if (mounted) {
//         setState(() {
//           processingRequestId = null;
//         });
//       }
//     }
//   }

//   // ============================================================
//   // REJECT REQUEST
//   // ============================================================

//   Future<void> handleReject(int requestId) async {
//     if (processingRequestId != null) return;

//     setState(() {
//       processingRequestId = requestId;
//     });

//     try {
//       final response = await ApiClient.post(
//         '/api/Student/reject-request/$requestId',
//         null,
//       );

//       if (!mounted) return;

//       if (response.statusCode == 200) {
//         showMessage('Schedule request rejected successfully.');

//         await fetchRequests();
//       } else {
//         final message =
//             ApiClient.messageFromBody(response.body) ??
//             'Failed to reject request.';

//         showMessage(message, isError: true);
//       }
//     } catch (e) {
//       if (mounted) {
//         showMessage(
//           'Error rejecting request: $e',
//           isError: true,
//         );
//       }
//     } finally {
//       if (mounted) {
//         setState(() {
//           processingRequestId = null;
//         });
//       }
//     }
//   }

//   // ============================================================
//   // SHOW MESSAGE
//   // ============================================================

//   void showMessage(
//     String message, {
//     bool isError = false,
//   }) {
//     if (!mounted) return;

//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(message),
//         backgroundColor: isError ? Colors.red : Colors.green,
//         behavior: SnackBarBehavior.floating,
//       ),
//     );
//   }

//   // ============================================================
//   // FORMAT DATE
//   // ============================================================

//   String formatDate(dynamic value) {
//     if (value == null || value.toString().isEmpty) {
//       return 'Not provided';
//     }

//     try {
//       final date = DateTime.parse(value.toString());

//       return '${date.day.toString().padLeft(2, '0')}-'
//           '${date.month.toString().padLeft(2, '0')}-'
//           '${date.year}';
//     } catch (_) {
//       return value.toString();
//     }
//   }

//   // ============================================================
//   // BUILD DETAIL ROW
//   // ============================================================

//   Widget buildDetailRow(
//     IconData icon,
//     String label,
//     String value,
//   ) {
//     return Row(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Icon(
//           icon,
//           size: 17,
//           color: Colors.grey.shade600,
//         ),

//         const SizedBox(width: 8),

//         SizedBox(
//           width: 105,
//           child: Text(
//             label,
//             style: const TextStyle(
//               fontSize: 12,
//               color: Colors.grey,
//               fontWeight: FontWeight.w500,
//             ),
//           ),
//         ),

//         Expanded(
//           child: Text(
//             value,
//             style: const TextStyle(
//               fontSize: 13,
//               color: Colors.black87,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   // ============================================================
//   // REQUEST CARD
//   // ============================================================

//   Widget buildRequestCard(dynamic req) {
//     final requestType =
//         req['request_type']?.toString() ?? 'Request';

//     final status =
//         req['status']?.toString() ?? 'Unknown';

//     final day = req['day']?.toString() ?? '';

//     final time = req['time']?.toString() ?? '';

//     final classDate = formatDate(req['class_date']);

//     final originalClassDate =
//         formatDate(req['original_class_date']);

//     final tutorName =
//         req['tutor_name']?.toString() ?? 'Not provided';

//     final courseName =
//         req['course_name']?.toString() ?? 'Not provided';

//     final requestDate =
//         formatDate(req['request_date']);

//     final requestId = int.tryParse(
//       req['request_id']?.toString() ?? '',
//     );

//     final type = requestType.toLowerCase();

//     final bool isReschedule = type == 'reschedule';

//     final bool isPreschedule = type == 'preschedule';

//     final bool isProcessing =
//         requestId != null &&
//         processingRequestId == requestId;

//     final bool isPending = status == 'RequestedByTutor';

//     return Container(
//       margin: const EdgeInsets.only(bottom: 16),

//       padding: const EdgeInsets.all(16),

//       decoration: BoxDecoration(
//         color: Colors.white,

//         borderRadius: BorderRadius.circular(16),

//         boxShadow: [
//           BoxShadow(
//             color: Colors.grey.withOpacity(0.1),
//             spreadRadius: 2,
//             blurRadius: 8,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),

//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,

//         children: [
//           // ==================================================
//           // REQUEST TYPE AND STATUS
//           // ==================================================

//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,

//             children: [
//               Container(
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 10,
//                   vertical: 6,
//                 ),

//                 decoration: BoxDecoration(
//                   color: Colors.teal.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(20),
//                 ),

//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,

//                   children: [
//                     Icon(
//                       isReschedule
//                           ? Icons.update
//                           : Icons.event_available,

//                       size: 15,

//                       color: Colors.teal,
//                     ),

//                     const SizedBox(width: 5),

//                     Text(
//                       requestType,

//                       style: const TextStyle(
//                         color: Colors.teal,
//                         fontWeight: FontWeight.bold,
//                         fontSize: 11,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),

//               Container(
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 10,
//                   vertical: 6,
//                 ),

//                 decoration: BoxDecoration(
//                   color: Colors.amber.withOpacity(0.15),
//                   borderRadius: BorderRadius.circular(20),
//                 ),

//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,

//                   children: [
//                     const Icon(
//                       Icons.circle,
//                       size: 8,
//                       color: Colors.amber,
//                     ),

//                     const SizedBox(width: 5),

//                     Text(
//                       status,

//                       style: const TextStyle(
//                         color: Colors.amber,
//                         fontWeight: FontWeight.bold,
//                         fontSize: 11,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),

//           const SizedBox(height: 16),

//           // ==================================================
//           // NEW CLASS TIME
//           // ==================================================

//           const Text(
//             'New Class Schedule',

//             style: TextStyle(
//               fontSize: 12,
//               color: Colors.grey,
//               fontWeight: FontWeight.w600,
//             ),
//           ),

//           const SizedBox(height: 5),

//           Text(
//             '$day, $time',

//             style: const TextStyle(
//               fontSize: 17,
//               fontWeight: FontWeight.bold,
//               color: Colors.black87,
//             ),
//           ),

//           const SizedBox(height: 14),

//           // ==================================================
//           // REQUEST DETAILS
//           // ==================================================

//           Container(
//             padding: const EdgeInsets.all(12),

//             decoration: BoxDecoration(
//               color: Colors.grey.shade50,
//               borderRadius: BorderRadius.circular(12),
//             ),

//             child: Column(
//               children: [
//                 buildDetailRow(
//                   Icons.calendar_today_outlined,
//                   'New Date:',
//                   classDate,
//                 ),

//                 const SizedBox(height: 10),

//                 buildDetailRow(
//                   Icons.event_busy_outlined,
//                   'Original Date:',
//                   originalClassDate,
//                 ),

//                 const SizedBox(height: 10),

//                 buildDetailRow(
//                   Icons.person_outline,
//                   'Tutor:',
//                   tutorName,
//                 ),

//                 const SizedBox(height: 10),

//                 buildDetailRow(
//                   Icons.book_outlined,
//                   'Course:',
//                   courseName,
//                 ),

//                 const SizedBox(height: 10),

//                 buildDetailRow(
//                   Icons.access_time,
//                   'Request Date:',
//                   requestDate,
//                 ),
//               ],
//             ),
//           ),

//           const SizedBox(height: 16),

//           // ==================================================
//           // ACCEPT / REJECT BUTTONS
//           // ==================================================

//           if (isPending && requestId != null)
//             Row(
//               children: [
//                 Expanded(
//                   child: ElevatedButton.icon(
//                     onPressed: processingRequestId != null
//                         ? null
//                         : () => handleAccept(
//                               requestId,
//                               requestType,
//                             ),

//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: Colors.teal,
//                       foregroundColor: Colors.white,
//                       elevation: 0,

//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(10),
//                       ),

//                       padding: const EdgeInsets.symmetric(
//                         vertical: 13,
//                       ),
//                     ),

//                     icon: isProcessing
//                         ? const SizedBox(
//                             height: 16,
//                             width: 16,
//                             child: CircularProgressIndicator(
//                               color: Colors.white,
//                               strokeWidth: 2,
//                             ),
//                           )
//                         : const Icon(
//                             Icons.check,
//                             size: 17,
//                           ),

//                     label: const Text(
//                       'Accept',
//                       style: TextStyle(
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//                 ),

//                 const SizedBox(width: 12),

//                 Expanded(
//                   child: OutlinedButton.icon(
//                     onPressed: processingRequestId != null
//                         ? null
//                         : () => handleReject(requestId),

//                     style: OutlinedButton.styleFrom(
//                       foregroundColor: Colors.redAccent,

//                       side: const BorderSide(
//                         color: Colors.redAccent,
//                       ),

//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(10),
//                       ),

//                       padding: const EdgeInsets.symmetric(
//                         vertical: 13,
//                       ),
//                     ),

//                     icon: const Icon(
//                       Icons.close,
//                       size: 17,
//                     ),

//                     label: const Text(
//                       'Reject',
//                       style: TextStyle(
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             )
//           else
//             Container(
//               width: double.infinity,
//               padding: const EdgeInsets.all(10),

//               decoration: BoxDecoration(
//                 color: Colors.grey.shade100,
//                 borderRadius: BorderRadius.circular(10),
//               ),

//               child: const Text(
//                 'This request is no longer pending.',
//                 textAlign: TextAlign.center,
//                 style: TextStyle(
//                   color: Colors.grey,
//                   fontSize: 12,
//                 ),
//               ),
//             ),
//         ],
//       ),
//     );
//   }

//   // ============================================================
//   // BUILD
//   // ============================================================

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.grey[100],

//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,

//         leading: IconButton(
//           icon: const Icon(
//             Icons.arrow_back_ios,
//             color: Colors.black87,
//           ),

//           onPressed: () => Navigator.pop(context),
//         ),

//         title: Row(
//           mainAxisSize: MainAxisSize.min,

//           children: const [
//             Icon(
//               Icons.school,
//               color: Colors.teal,
//             ),

//             SizedBox(width: 8),

//             Text(
//               'House of Tutor',

//               style: TextStyle(
//                 color: Colors.black87,
//                 fontWeight: FontWeight.bold,
//                 fontSize: 16,
//               ),
//             ),
//           ],
//         ),

//         centerTitle: true,

//         actions: [
//           IconButton(
//             onPressed: fetchRequests,

//             icon: const Icon(
//               Icons.refresh,
//               color: Colors.teal,
//             ),
//           ),
//         ],
//       ),

//       body: isLoading
//           ? const Center(
//               child: CircularProgressIndicator(
//                 color: Colors.teal,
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

//                         const SizedBox(height: 12),

//                         Text(
//                           errorMessage,

//                           style: const TextStyle(
//                             color: Colors.red,
//                             fontSize: 14,
//                           ),

//                           textAlign: TextAlign.center,
//                         ),

//                         const SizedBox(height: 16),

//                         ElevatedButton.icon(
//                           onPressed: fetchRequests,

//                           icon: const Icon(Icons.refresh),

//                           label: const Text('Retry'),
//                         ),
//                       ],
//                     ),
//                   ),
//                 )

//               : RefreshIndicator(
//                   color: Colors.teal,
//                   onRefresh: fetchRequests,

//                   child: Padding(
//                     padding: const EdgeInsets.all(16),

//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,

//                       children: [
//                         const Text(
//                           'Schedule Requests',

//                           style: TextStyle(
//                             fontSize: 22,
//                             fontWeight: FontWeight.bold,
//                             color: Colors.black87,
//                           ),
//                         ),

//                         const SizedBox(height: 4),

//                         const Text(
//                           'Review and manage class pre-schedule and reschedule requests.',

//                           style: TextStyle(
//                             fontSize: 13,
//                             color: Colors.grey,
//                           ),
//                         ),

//                         const SizedBox(height: 12),

//                         // REQUEST COUNT
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 12,
//                             vertical: 8,
//                           ),

//                           decoration: BoxDecoration(
//                             color: Colors.teal.withOpacity(0.08),
//                             borderRadius: BorderRadius.circular(10),
//                           ),

//                           child: Row(
//                             children: [
//                               const Icon(
//                                 Icons.notifications_active_outlined,
//                                 color: Colors.teal,
//                                 size: 18,
//                               ),

//                               const SizedBox(width: 8),

//                               Text(
//                                 '$totalRequests Schedule Requests',

//                                 style: const TextStyle(
//                                   color: Colors.teal,
//                                   fontWeight: FontWeight.bold,
//                                   fontSize: 13,
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),

//                         const SizedBox(height: 16),

//                         Expanded(
//                           child: requestList.isEmpty
//                               ? ListView(
//                                   physics:
//                                       const AlwaysScrollableScrollPhysics(),

//                                   children: const [
//                                     SizedBox(height: 120),

//                                     Icon(
//                                       Icons.event_available,
//                                       size: 55,
//                                       color: Colors.grey,
//                                     ),

//                                     SizedBox(height: 12),

//                                     Center(
//                                       child: Text(
//                                         'No pending schedule requests found.',

//                                         style: TextStyle(
//                                           color: Colors.grey,
//                                           fontSize: 14,
//                                         ),
//                                       ),
//                                     ),
//                                   ],
//                                 )

//                               : ListView.builder(
//                                   physics:
//                                       const AlwaysScrollableScrollPhysics(),

//                                   itemCount: requestList.length,

//                                   itemBuilder: (context, index) {
//                                     return buildRequestCard(
//                                       requestList[index],
//                                     );
//                                   },
//                                 ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//     );
//   }
// }




















// // import 'dart:convert';

// // import 'package:flutter/material.dart';
// // import 'package:house_of_tutor/services/api_client.dart';

// // class StudentNotifications extends StatefulWidget {
// //   const StudentNotifications({super.key});

// //   @override
// //   State<StudentNotifications> createState() =>
// //       _StudentNotificationsState();
// // }

// // class _StudentNotificationsState
// //     extends State<StudentNotifications> {

// //   bool loading = true;

// //   List requests = [];

// //   @override
// //   void initState() {
// //     super.initState();
// //     fetchRequests();
// //   }

// //   // ================= FETCH =================

// //   Future<void> fetchRequests() async {

// //     setState(() {
// //       loading = true;
// //     });

// //     try {

// //       final response = await ApiClient.get(
// //         "/api/Student/pre-reschedule-requests",
// //       );

// //       print(response.body);

// //       if (response.statusCode == 200) {

// //         final data = jsonDecode(
// //           utf8.decode(response.bodyBytes),
// //         );

// //         setState(() {
// //           requests = data;
// //         });
// //       }

// //     } catch (e) {

// //       print(e);

// //       ScaffoldMessenger.of(context).showSnackBar(
// //         SnackBar(
// //           content: Text(e.toString()),
// //         ),
// //       );
// //     }

// //     setState(() {
// //       loading = false;
// //     });
// //   }

// //   // ================= ACCEPT =================

// //   Future<void> acceptRequest(
// //     int requestId,
// //     String type,
// //   ) async {

// //     try {

// //       String endpoint = "";

// //       if (type == "Preschedule") {

// //         endpoint =
// //             "/api/Student/accept-preschedule/$requestId";

// //       } else {

// //         endpoint =
// //             "/api/Student/accept-reschedule/$requestId";
// //       }

// //       final response =
// //           await ApiClient.post(endpoint, {});

// //       print(response.body);

// //       if (response.statusCode == 200) {

// //         ScaffoldMessenger.of(context)
// //             .showSnackBar(

// //           const SnackBar(
// //             content:
// //                 Text("Request Accepted"),
// //           ),
// //         );

// //         fetchRequests();

// //       } else {

// //         ScaffoldMessenger.of(context)
// //             .showSnackBar(

// //           const SnackBar(
// //             content:
// //                 Text("Accept Failed"),
// //           ),
// //         );
// //       }

// //     } catch (e) {

// //       ScaffoldMessenger.of(context)
// //           .showSnackBar(
// //         SnackBar(
// //           content: Text(e.toString()),
// //         ),
// //       );
// //     }
// //   }

// //   // ================= REJECT =================

// //   Future<void> rejectRequest(
// //     int requestId,
// //   ) async {

// //     try {

// //       final response = await ApiClient.post(
// //         "/api/Student/reject-request/$requestId",
// //         {},
// //       );

// //       print(response.body);

// //       if (response.statusCode == 200) {

// //         ScaffoldMessenger.of(context)
// //             .showSnackBar(

// //           const SnackBar(
// //             content:
// //                 Text("Request Rejected"),
// //           ),
// //         );

// //         fetchRequests();

// //       } else {

// //         ScaffoldMessenger.of(context)
// //             .showSnackBar(

// //           const SnackBar(
// //             content:
// //                 Text("Reject Failed"),
// //           ),
// //         );
// //       }

// //     } catch (e) {

// //       ScaffoldMessenger.of(context)
// //           .showSnackBar(

// //         SnackBar(
// //           content: Text(e.toString()),
// //         ),
// //       );
// //     }
// //   }

// //   @override
// //   Widget build(BuildContext context) {

// //     return Scaffold(

// //       backgroundColor:
// //           const Color(0xfff5f5f5),

// //       appBar: AppBar(

// //         backgroundColor: Colors.white,

// //         elevation: 1,

// //         leading: IconButton(

// //           icon: const Icon(
// //             Icons.arrow_back,
// //             color: Colors.black,
// //           ),

// //           onPressed: () {
// //             Navigator.pop(context);
// //           },
// //         ),

// //         centerTitle: true,

// //         title: Column(
// //           children: [

// //             Image.asset(
// //               "assets/images/logo.png",
// //               height: 35,
// //             ),

// //             const SizedBox(height: 4),

// //             const Text(

// //               "House of Tutor",

// //               style: TextStyle(
// //                 color: Colors.teal,
// //                 fontWeight: FontWeight.bold,
// //               ),
// //             ),
// //           ],
// //         ),
// //       ),

// //       body: loading

// //           ? const Center(
// //               child:
// //                   CircularProgressIndicator(),
// //             )

// //           : requests.isEmpty

// //               ? const Center(

// //                   child: Text(
// //                     "No Requests Found",
// //                     style: TextStyle(
// //                       fontSize: 18,
// //                     ),
// //                   ),
// //                 )

// //               : ListView.builder(

// //                   padding:
// //                       const EdgeInsets.all(16),

// //                   itemCount: requests.length,

// //                   itemBuilder: (context, index) {

// //                     final item = requests[index];

// //                     return Container(

// //                       margin:
// //                           const EdgeInsets.only(
// //                         bottom: 20,
// //                       ),

// //                       padding:
// //                           const EdgeInsets.all(20),

// //                       decoration: BoxDecoration(

// //                         color: Colors.white,

// //                         borderRadius:
// //                             BorderRadius.circular(
// //                                 24),

// //                         boxShadow: [

// //                           BoxShadow(

// //                             color: Colors.black
// //                                 .withOpacity(0.08),

// //                             blurRadius: 8,

// //                             offset:
// //                                 const Offset(0, 3),
// //                           )
// //                         ],
// //                       ),

// //                       child: Column(

// //                         crossAxisAlignment:
// //                             CrossAxisAlignment.start,

// //                         children: [

// //                           // ================= TYPE =================

// //                           Container(

// //                             padding:
// //                                 const EdgeInsets.symmetric(
// //                               horizontal: 18,
// //                               vertical: 8,
// //                             ),

// //                             decoration: BoxDecoration(

// //                               color:
// //                                   item["request_type"] ==
// //                                           "Reschedule"
// //                                       ? Colors.orange
// //                                       : Colors.teal,

// //                               borderRadius:
// //                                   BorderRadius.circular(
// //                                       30),
// //                             ),

// //                             child: Text(

// //                               item["request_type"],

// //                               style: const TextStyle(
// //                                 color: Colors.white,
// //                                 fontWeight:
// //                                     FontWeight.bold,
// //                               ),
// //                             ),
// //                           ),

// //                           const SizedBox(height: 22),

// //                           // ================= TIME =================

// //                           Text(

// //                             "${item["day"]} , ${item["time"]}",

// //                             style: const TextStyle(

// //                               fontSize: 30,

// //                               color: Colors.teal,

// //                               fontWeight:
// //                                   FontWeight.bold,
// //                             ),
// //                           ),

// //                           const SizedBox(height: 18),

// //                           // ================= DATE =================

// //                           Text(

// //                             "📅 Date : ${item["class_date"]}",

// //                             style: const TextStyle(
// //                               fontSize: 18,
// //                             ),
// //                           ),

// //                           const SizedBox(height: 10),

// //                           // ================= TUTOR =================

// //                           Text(

// //                             "🧑‍🏫 Tutor : ${item["tutor_name"]}",

// //                             style: const TextStyle(
// //                               fontSize: 18,
// //                             ),
// //                           ),

// //                           const SizedBox(height: 10),

// //                           // ================= COURSE =================

// //                           Text(

// //                             "📘 Course : ${item["course_name"]}",

// //                             style: const TextStyle(
// //                               fontSize: 18,
// //                             ),
// //                           ),

// //                           const SizedBox(height: 18),

// //                           const Text(

// //                             "• Pending",

// //                             style: TextStyle(

// //                               color: Colors.orange,

// //                               fontSize: 18,

// //                               fontWeight:
// //                                   FontWeight.bold,
// //                             ),
// //                           ),

// //                           const SizedBox(height: 25),

// //                           Row(
// //                             children: [

// //                               // ================= ACCEPT =================

// //                               Expanded(

// //                                 child: ElevatedButton(

// //                                   style:
// //                                       ElevatedButton
// //                                           .styleFrom(

// //                                     backgroundColor:
// //                                         Colors.teal,

// //                                     padding:
// //                                         const EdgeInsets.symmetric(
// //                                       vertical: 16,
// //                                     ),

// //                                     shape:
// //                                         RoundedRectangleBorder(
// //                                       borderRadius:
// //                                           BorderRadius.circular(
// //                                               40),
// //                                     ),
// //                                   ),

// //                                   onPressed: () {

// //                                     acceptRequest(

// //                                       item["request_id"],

// //                                       item["request_type"],
// //                                     );
// //                                   },

// //                                   child: const Text(

// //                                     "✓ Accept",

// //                                     style: TextStyle(

// //                                       color: Colors.white,

// //                                       fontSize: 18,

// //                                       fontWeight:
// //                                           FontWeight.bold,
// //                                     ),
// //                                   ),
// //                                 ),
// //                               ),

// //                               const SizedBox(width: 16),

// //                               // ================= REJECT =================

// //                               Expanded(

// //                                 child: OutlinedButton(

// //                                   style:
// //                                       OutlinedButton
// //                                           .styleFrom(

// //                                     padding:
// //                                         const EdgeInsets.symmetric(
// //                                       vertical: 16,
// //                                     ),

// //                                     side: const BorderSide(
// //                                       color: Colors.red,
// //                                     ),

// //                                     shape:
// //                                         RoundedRectangleBorder(
// //                                       borderRadius:
// //                                           BorderRadius.circular(
// //                                               40),
// //                                     ),
// //                                   ),

// //                                   onPressed: () {

// //                                     rejectRequest(
// //                                       item["request_id"],
// //                                     );
// //                                   },

// //                                   child: const Text(

// //                                     "✕ Reject",

// //                                     style: TextStyle(

// //                                       color: Colors.red,

// //                                       fontSize: 18,

// //                                       fontWeight:
// //                                           FontWeight.bold,
// //                                     ),
// //                                   ),
// //                                 ),
// //                               ),
// //                             ],
// //                           ),
// //                         ],
// //                       ),
// //                     );
// //                   },
// //                 ),
// //     );
// //   }
// // }