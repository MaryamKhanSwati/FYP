import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:house_of_tutor/services/api_client.dart';

class TutorPaymentScreen extends StatefulWidget {
  const TutorPaymentScreen({super.key});

  @override
  State<TutorPaymentScreen> createState() => _TutorPaymentScreenState();
}

class _TutorPaymentScreenState extends State<TutorPaymentScreen> {
  // =========================================================
  // COLORS
  // =========================================================

  static const Color primaryColor = Color(0xFF1E8E7E);
  static const Color backgroundColor = Color(0xFFF4F7F9);
  static const Color textColor = Color(0xFF263238);
  static const Color secondaryTextColor = Color(0xFF78909C);
  static const Color successColor = Color(0xFF15966B);
  static const Color warningColor = Color(0xFFE69A28);
  static const Color dangerColor = Color(0xFFE05252);

  // =========================================================
  // STATE VARIABLES
  // =========================================================

  bool isLoading = false;

  List<dynamic> paymentList = [];

  double totalCollected = 0;

  // Individual payment update loading
  int? updatingPaymentId;

  @override
  void initState() {
    super.initState();
    fetchPayments();
  }

  // =========================================================
  // SAFE CONVERSIONS
  // =========================================================

  double _toDouble(dynamic value) {
    if (value == null) return 0;

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(
          value.toString().replaceAll(',', '').trim(),
        ) ??
        0;
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? "") ?? 0;
  }

  // Reads the first available key from a payment item.
  dynamic _read(Map item, List<String> keys) {
    for (final key in keys) {
      if (item.containsKey(key) && item[key] != null) {
        return item[key];
      }
    }
    return null;
  }

  // =========================================================
  // FORMAT AMOUNT
  // =========================================================

  String _formatAmount(double amount) {
    return amount.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );
  }

  // =========================================================
  // SNACKBARS
  // =========================================================

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? dangerColor : successColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // =========================================================
  // FETCH PAYMENT LIST API
  // GET /api/Tutor/payment-list
  // =========================================================

  Future<void> fetchPayments({bool showLoader = true}) async {
    if (!mounted) return;

    if (showLoader) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final response = await ApiClient.get(
        "/api/Tutor/payment-list",
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        if (decoded is Map) {
          final dynamic rawPayments =
              decoded["payments"] ?? decoded["Payments"];

          final List<dynamic> payments =
              rawPayments is List ? rawPayments : [];

          // Received payments are excluded by the backend, so
          // totalCollected must come directly from the backend.
          final double collected = _toDouble(
            decoded["totalCollected"] ?? decoded["TotalCollected"],
          );

          if (!mounted) return;

          setState(() {
            paymentList = payments;
            totalCollected = collected;
          });
        } else {
          throw Exception("Invalid payment response format");
        }
      } else {
        throw Exception(
          "Failed to load payments (${response.statusCode})",
        );
      }
    } catch (e) {
      _showMessage("Unable to load payments: $e", isError: true);
    } finally {
      if (mounted && showLoader) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // =========================================================
  // UPDATE PAYMENT STATUS API
  // PUT /api/Tutor/payment-status
  // =========================================================

  Future<void> updatePaymentStatus(
    int paymentId,
    String status,
  ) async {
    if (updatingPaymentId != null || !mounted) return;

    setState(() {
      updatingPaymentId = paymentId;
    });

    try {
      final response = await ApiClient.put(
        "/api/Tutor/payment-status",
        {
          "paymentId": paymentId,
          "status": status,
        },
      );

      if (response.statusCode == 200) {
        _showMessage(
          status == "Received"
              ? "Payment marked as received successfully."
              : "Payment marked as not received.",
        );

        // Refresh the list. If the status becomes Received, the
        // backend removes that payment from the list and adds its
        // amount to totalCollected.
        await fetchPayments(showLoader: false);
      } else {
        String message = "Failed to update payment status.";

        try {
          final decoded = jsonDecode(response.body);

          if (decoded is Map && decoded["message"] != null) {
            message = decoded["message"].toString();
          }
        } catch (_) {
          if (response.body.trim().isNotEmpty) {
            message = response.body.trim();
          }
        }

        throw Exception(message);
      }
    } catch (e) {
      _showMessage(
        e.toString().replaceFirst("Exception: ", ""),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          updatingPaymentId = null;
        });
      }
    }
  }

  // =========================================================
  // CALCULATE PENDING CLEARANCE
  // =========================================================

  double _calculatePendingClearance() {
    double total = 0;

    for (final item in paymentList) {
      if (item is! Map) continue;

      total += _toDouble(_read(item, ["amount", "Amount"]));
    }

    return total;
  }

  // =========================================================
  // CONFIRMATION DIALOG
  // =========================================================

  Future<void> _confirmPaymentStatus(
    int paymentId,
    String status,
    String studentName,
  ) async {
    if (paymentId <= 0) {
      _showMessage("Invalid payment ID.", isError: true);
      return;
    }

    final bool isReceived = status == "Received";

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Icon(
                isReceived
                    ? Icons.check_circle_outline
                    : Icons.info_outline,
                color: isReceived ? successColor : dangerColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isReceived
                      ? "Confirm Payment"
                      : "Update Payment",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            isReceived
                ? "Have you received the payment from $studentName?"
                : "Are you sure you have not received the payment from $studentName?",
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: secondaryTextColor,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text(
                "Cancel",
                style: TextStyle(color: secondaryTextColor),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    isReceived ? successColor : dangerColor,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: Text(
                isReceived ? "Yes, Received" : "Confirm",
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      // Let the dialog finish closing before updating the screen.
      await Future.delayed(const Duration(milliseconds: 250));

      if (!mounted) return;

      await updatePaymentStatus(paymentId, status);
    }
  }

  // =========================================================
  // PAYMENT STATUS BADGE
  // =========================================================

  Widget _statusBadge(String status) {
    Color color;
    Color background;
    IconData icon;

    final String value = status.toLowerCase();

    if (value == "received") {
      color = successColor;
      background = const Color(0xFFE7F6EF);
      icon = Icons.check_circle;
    } else if (value == "sent") {
      color = primaryColor;
      background = const Color(0xFFE8F5F2);
      icon = Icons.send_rounded;
    } else if (value == "pending") {
      color = warningColor;
      background = const Color(0xFFFFF5E5);
      icon = Icons.access_time_rounded;
    } else {
      color = dangerColor;
      background = const Color(0xFFFDECEC);
      icon = Icons.error_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // SUMMARY CARD
  // =========================================================

  Widget _summaryCard({
    required String title,
    required String amount,
    required IconData icon,
    required Color color,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFEDF0F2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 38,
                width: 38,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 20,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.trending_up_rounded,
                color: color.withOpacity(0.7),
                size: 18,
              ),
            ],
          ),

          const SizedBox(height: 16),

          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: secondaryTextColor,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 7),

          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              "Rs. $amount",
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),

          const SizedBox(height: 5),

          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              color: secondaryTextColor,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // PAYMENT DETAIL ROW
  // =========================================================

  Widget _detailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: secondaryTextColor,
        ),

        const SizedBox(width: 8),

        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: secondaryTextColor,
          ),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ),
      ],
    );
  }

  // =========================================================
  // ACTION BUTTON CONTENT (always fits its width)
  // =========================================================

  Widget _buttonContent(IconData icon, String label) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // PAYMENT CARD
  // =========================================================

  Widget _paymentCard(dynamic rawItem) {
    if (rawItem is! Map) return const SizedBox.shrink();

    final Map item = rawItem;

    final int paymentId = _toInt(
      _read(item, ["paymentId", "PaymentId", "payment_id"]),
    );

    final String studentName =
        _read(item, ["student", "Student"])?.toString() ??
            "Unknown Student";

    final String courseTitle =
        _read(item, ["course", "Course"])?.toString() ??
            "Unknown Course";

    final double amount = _toDouble(
      _read(item, ["amount", "Amount"]),
    );

    final String paymentType =
        _read(item, ["paymentType", "PaymentType"])?.toString() ??
            "Full";

    final String parentStatus =
        _read(item, ["parentStatus", "ParentStatus"])?.toString() ??
            "Pending";

    final String tutorStatus =
        _read(item, ["tutorStatus", "TutorStatus"])?.toString() ??
            "Pending";

    final String paymentDate =
        _read(item, ["paymentDate", "PaymentDate"])
                ?.toString()
                .split("T")
                .first ??
            "N/A";

    final bool isUpdating = updatingPaymentId == paymentId;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: const Color(0xFFEDF0F2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // =================================================
          // STUDENT AND AMOUNT
          // =================================================

          Row(
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5F2),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: primaryColor,
                  size: 26,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      studentName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      courseTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 110),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      "AMOUNT",
                      style: TextStyle(
                        fontSize: 9,
                        color: secondaryTextColor,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.7,
                      ),
                    ),

                    const SizedBox(height: 5),

                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        "Rs. ${_formatAmount(amount)}",
                        style: const TextStyle(
                          fontSize: 15,
                          color: primaryColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 17),

          const Divider(
            height: 1,
            color: Color(0xFFEDF0F2),
          ),

          const SizedBox(height: 15),

          // =================================================
          // PAYMENT DETAILS
          // =================================================

          _detailRow(
            icon: Icons.payment_rounded,
            label: "Payment Type",
            value: paymentType,
          ),

          const SizedBox(height: 12),

          _detailRow(
            icon: Icons.calendar_month_rounded,
            label: "Transaction Date",
            value: paymentDate,
          ),

          const SizedBox(height: 17),

          // =================================================
          // PAYMENT STATUS
          // =================================================

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "PARENT STATUS",
                      style: TextStyle(
                        fontSize: 9,
                        color: secondaryTextColor,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),

                    const SizedBox(height: 7),

                    _statusBadge(parentStatus),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "YOUR STATUS",
                      style: TextStyle(
                        fontSize: 9,
                        color: secondaryTextColor,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),

                    const SizedBox(height: 7),

                    _statusBadge(tutorStatus),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 17),

          // =================================================
          // ACTION BUTTONS
          // =================================================

          if (isUpdating)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: SizedBox(
                  height: 26,
                  width: 26,
                  child: CircularProgressIndicator(
                    color: primaryColor,
                    strokeWidth: 2.5,
                  ),
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: updatingPaymentId != null
                        ? null
                        : () {
                            _confirmPaymentStatus(
                              paymentId,
                              "Received",
                              studentName,
                            );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: successColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        vertical: 13,
                        horizontal: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: _buttonContent(
                      Icons.check_circle_outline,
                      "Received",
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: OutlinedButton(
                    onPressed: updatingPaymentId != null
                        ? null
                        : () {
                            _confirmPaymentStatus(
                              paymentId,
                              "NotReceived",
                              studentName,
                            );
                          },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: dangerColor,
                      side: const BorderSide(
                        color: Color(0xFFFFD5D5),
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 13,
                        horizontal: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: _buttonContent(
                      Icons.cancel_outlined,
                      "Not Received",
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // =========================================================
  // EMPTY STATE
  // =========================================================

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 100,
              width: 100,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5F2),
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Icon(
                Icons.account_balance_wallet_outlined,
                color: primaryColor,
                size: 48,
              ),
            ),

            const SizedBox(height: 22),

            const Text(
              "No Pending Payments",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),

            const SizedBox(height: 9),

            const Text(
              "You don't have any payments awaiting confirmation right now.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: secondaryTextColor,
              ),
            ),

            const SizedBox(height: 20),

            OutlinedButton.icon(
              onPressed: () => fetchPayments(),
              icon: const Icon(Icons.refresh),
              label: const Text("Refresh"),
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryColor,
                side: const BorderSide(color: primaryColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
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
    final double pendingClearance = _calculatePendingClearance();

    return Scaffold(
      backgroundColor: backgroundColor,

      // =====================================================
      // APP BAR
      // =====================================================

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,

        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: textColor,
            size: 19,
          ),
          onPressed: () => Navigator.pop(context),
        ),

        title: Row(
          children: [
            // TUTOR LOGO
            Container(
              height: 39,
              width: 39,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5F2),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Image.asset(
                'assets/images/logo.png',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.school_rounded,
                    color: primaryColor,
                    size: 25,
                  );
                },
              ),
            ),

            const SizedBox(width: 10),

            const Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "House of Tutor",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  SizedBox(height: 2),

                  Text(
                    "Tutor Dashboard",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: secondaryTextColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        actions: [
          IconButton(
            onPressed: () => fetchPayments(),
            icon: const Icon(
              Icons.refresh_rounded,
              color: primaryColor,
            ),
            tooltip: "Refresh Payments",
          ),

          const SizedBox(width: 5),
        ],
      ),

      // =====================================================
      // BODY
      // =====================================================

      body: SafeArea(
        child: isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: primaryColor,
                ),
              )
            : RefreshIndicator(
                color: primaryColor,
                onRefresh: () => fetchPayments(
                  showLoader: false,
                ),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      17,
                      22,
                      17,
                      25,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // =====================================
                        // PAGE HEADER
                        // =====================================

                        Row(
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Payment Overview",
                                    style: TextStyle(
                                      fontSize: 23,
                                      fontWeight: FontWeight.w800,
                                      color: textColor,
                                    ),
                                  ),

                                  SizedBox(height: 6),

                                  Text(
                                    "Manage your earnings and payments",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(width: 8),

                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F5F2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                "${paymentList.length} Records",
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: primaryColor,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 22),

                        // =====================================
                        // SUMMARY CARDS
                        // =====================================

                        Row(
                          children: [
                            Expanded(
                              child: _summaryCard(
                                title: "Total Collected",
                                amount: _formatAmount(
                                  totalCollected,
                                ),
                                icon: Icons.account_balance_wallet_rounded,
                                color: successColor,
                                subtitle: "Successfully received",
                              ),
                            ),

                            const SizedBox(width: 12),

                            Expanded(
                              child: _summaryCard(
                                title: "Pending Clearance",
                                amount: _formatAmount(
                                  pendingClearance,
                                ),
                                icon: Icons.pending_actions_rounded,
                                color: warningColor,
                                subtitle: "Awaiting confirmation",
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 27),

                        // =====================================
                        // PAYMENT LIST HEADER
                        // =====================================

                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                "Payment Records",
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: textColor,
                                ),
                              ),
                            ),

                            Text(
                              "${paymentList.length} Pending",
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: secondaryTextColor,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 15),

                        // =====================================
                        // PAYMENT LIST
                        // =====================================

                        if (paymentList.isEmpty)
                          SizedBox(
                            height: 340,
                            child: _emptyState(),
                          )
                        else
                          ...paymentList.map(
                            (item) => _paymentCard(item),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
































// import 'dart:convert';

// import 'package:flutter/material.dart';
// import 'package:house_of_tutor/services/api_client.dart';

// class TutorPaymentScreen extends StatefulWidget {
//   const TutorPaymentScreen({super.key});

//   @override
//   State<TutorPaymentScreen> createState() => _TutorPaymentScreenState();
// }

// class _TutorPaymentScreenState extends State<TutorPaymentScreen> {
//   // =========================================================
//   // COLORS
//   // =========================================================

//   static const Color primaryColor = Color(0xFF1E8E7E);
//   static const Color backgroundColor = Color(0xFFF4F7F9);
//   static const Color textColor = Color(0xFF263238);
//   static const Color secondaryTextColor = Color(0xFF78909C);
//   static const Color successColor = Color(0xFF15966B);
//   static const Color warningColor = Color(0xFFE69A28);
//   static const Color dangerColor = Color(0xFFE05252);

//   // =========================================================
//   // STATE VARIABLES
//   // =========================================================

//   bool isLoading = false;

//   List<dynamic> paymentList = [];

//   double totalCollected = 0;

//   // Individual payment update loading
//   int? updatingPaymentId;

//   @override
//   void initState() {
//     super.initState();
//     fetchPayments();
//   }

//   // =========================================================
//   // SAFE NUMBER CONVERSION
//   // =========================================================

//   double _toDouble(dynamic value) {
//     if (value == null) return 0;

//     if (value is num) {
//       return value.toDouble();
//     }

//     return double.tryParse(value.toString()) ?? 0;
//   }

//   // =========================================================
//   // FORMAT AMOUNT
//   // =========================================================

//   String _formatAmount(double amount) {
//     return amount.toStringAsFixed(0).replaceAllMapped(
//       RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
//       (match) => '${match[1]},',
//     );
//   }

//   // =========================================================
//   // FETCH PAYMENT LIST API
//   // GET /api/Tutor/payment-list
//   // =========================================================

//   Future<void> fetchPayments({bool showLoader = true}) async {
//     if (!mounted) return;

//     if (showLoader) {
//       setState(() {
//         isLoading = true;
//       });
//     }

//     try {
//       final response = await ApiClient.get(
//         "/api/Tutor/payment-list",
//       );

//       if (response.statusCode == 200) {
//         final decoded = jsonDecode(response.body);

//         if (decoded is Map) {
//           final List<dynamic> payments =
//               decoded["payments"] is List
//                   ? decoded["payments"]
//                   : [];

//           // IMPORTANT:
//           // Received payments are excluded from the list
//           // by the backend.
//           //
//           // Therefore, totalCollected must come
//           // directly from the backend response.

//           final double collected =
//               _toDouble(decoded["totalCollected"]);

//           if (!mounted) return;

//           setState(() {
//             paymentList = payments;
//             totalCollected = collected;
//           });
//         } else {
//           throw Exception("Invalid payment response format");
//         }
//       } else {
//         throw Exception(
//           "Failed to load payments (${response.statusCode})",
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text("Unable to load payments: $e"),
//           backgroundColor: dangerColor,
//           behavior: SnackBarBehavior.floating,
//         ),
//       );
//     } finally {
//       if (mounted && showLoader) {
//         setState(() {
//           isLoading = false;
//         });
//       }
//     }
//   }

//   // =========================================================
//   // UPDATE PAYMENT STATUS API
//   // PUT /api/Tutor/payment-status
//   // =========================================================

//   Future<void> updatePaymentStatus(
//     int paymentId,
//     String status,
//   ) async {
//     if (updatingPaymentId != null) return;

//     setState(() {
//       updatingPaymentId = paymentId;
//     });

//     try {
//       final response = await ApiClient.put(
//         "/api/Tutor/payment-status",
//         {
//           "paymentId": paymentId,
//           "status": status,
//         },
//       );

//       if (response.statusCode == 200) {
//         if (!mounted) return;

//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(
//               status == "Received"
//                   ? "Payment marked as received successfully."
//                   : "Payment marked as not received.",
//             ),
//             backgroundColor: successColor,
//             behavior: SnackBarBehavior.floating,
//           ),
//         );

//         // Refresh the list.
//         //
//         // If status becomes Received, backend removes
//         // that payment from payments list and adds
//         // its amount to totalCollected.

//         await fetchPayments(showLoader: false);
//       } else {
//         String message = "Failed to update payment status.";

//         try {
//           final decoded = jsonDecode(response.body);

//           if (decoded is Map && decoded["message"] != null) {
//             message = decoded["message"].toString();
//           }
//         } catch (_) {}

//         throw Exception(message);
//       }
//     } catch (e) {
//       if (!mounted) return;

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text("Error: $e"),
//           backgroundColor: dangerColor,
//           behavior: SnackBarBehavior.floating,
//         ),
//       );
//     } finally {
//       if (mounted) {
//         setState(() {
//           updatingPaymentId = null;
//         });
//       }
//     }
//   }

//   // =========================================================
//   // CALCULATE PENDING CLEARANCE
//   // =========================================================

//   double _calculatePendingClearance() {
//     double total = 0;

//     for (var item in paymentList) {
//       total += _toDouble(item["amount"]);
//     }

//     return total;
//   }

//   // =========================================================
//   // CONFIRMATION DIALOG
//   // =========================================================

//   Future<void> _confirmPaymentStatus(
//     int paymentId,
//     String status,
//     String studentName,
//   ) async {
//     final bool isReceived = status == "Received";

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
//                 isReceived
//                     ? Icons.check_circle_outline
//                     : Icons.info_outline,
//                 color: isReceived ? successColor : dangerColor,
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: Text(
//                   isReceived
//                       ? "Confirm Payment"
//                       : "Update Payment",
//                   style: const TextStyle(
//                     fontSize: 18,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           content: Text(
//             isReceived
//                 ? "Have you received the payment from $studentName?"
//                 : "Are you sure you have not received the payment from $studentName?",
//             style: const TextStyle(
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
//                 "Cancel",
//                 style: TextStyle(color: secondaryTextColor),
//               ),
//             ),
//             ElevatedButton(
//               style: ElevatedButton.styleFrom(
//                 backgroundColor:
//                     isReceived ? successColor : dangerColor,
//                 foregroundColor: Colors.white,
//                 elevation: 0,
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//               ),
//               onPressed: () {
//                 Navigator.pop(dialogContext, true);
//               },
//               child: Text(
//                 isReceived ? "Yes, Received" : "Confirm",
//               ),
//             ),
//           ],
//         );
//       },
//     );

//     if (confirmed == true && mounted) {
//       await updatePaymentStatus(paymentId, status);
//     }
//   }

//   // =========================================================
//   // PAYMENT STATUS BADGE
//   // =========================================================

//   Widget _statusBadge(
//     String status, {
//     bool isParent = false,
//   }) {
//     Color color;
//     Color background;
//     IconData icon;

//     if (status.toLowerCase() == "received") {
//       color = successColor;
//       background = const Color(0xFFE7F6EF);
//       icon = Icons.check_circle;
//     } else if (status.toLowerCase() == "sent") {
//       color = primaryColor;
//       background = const Color(0xFFE8F5F2);
//       icon = Icons.send_rounded;
//     } else if (status.toLowerCase() == "pending") {
//       color = warningColor;
//       background = const Color(0xFFFFF5E5);
//       icon = Icons.access_time_rounded;
//     } else {
//       color = dangerColor;
//       background = const Color(0xFFFDECEC);
//       icon = Icons.error_outline;
//     }

//     return Container(
//       padding: const EdgeInsets.symmetric(
//         horizontal: 10,
//         vertical: 7,
//       ),
//       decoration: BoxDecoration(
//         color: background,
//         borderRadius: BorderRadius.circular(20),
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Icon(
//             icon,
//             size: 12,
//             color: color,
//           ),
//           const SizedBox(width: 5),
//           Flexible(
//             child: Text(
//               status,
//               overflow: TextOverflow.ellipsis,
//               style: TextStyle(
//                 color: color,
//                 fontSize: 11,
//                 fontWeight: FontWeight.w700,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // =========================================================
//   // SUMMARY CARD
//   // =========================================================

//   Widget _summaryCard({
//     required String title,
//     required String amount,
//     required IconData icon,
//     required Color color,
//     required String subtitle,
//   }) {
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(18),
//         border: Border.all(
//           color: const Color(0xFFEDF0F2),
//         ),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.025),
//             blurRadius: 12,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Container(
//                 height: 38,
//                 width: 38,
//                 decoration: BoxDecoration(
//                   color: color.withOpacity(0.10),
//                   borderRadius: BorderRadius.circular(11),
//                 ),
//                 child: Icon(
//                   icon,
//                   color: color,
//                   size: 20,
//                 ),
//               ),
//               const Spacer(),
//               Icon(
//                 Icons.trending_up_rounded,
//                 color: color.withOpacity(0.7),
//                 size: 18,
//               ),
//             ],
//           ),

//           const SizedBox(height: 16),

//           Text(
//             title,
//             style: const TextStyle(
//               fontSize: 12,
//               color: secondaryTextColor,
//               fontWeight: FontWeight.w600,
//             ),
//           ),

//           const SizedBox(height: 7),

//           FittedBox(
//             fit: BoxFit.scaleDown,
//             alignment: Alignment.centerLeft,
//             child: Text(
//               "Rs. $amount",
//               style: TextStyle(
//                 fontSize: 21,
//                 fontWeight: FontWeight.w800,
//                 color: color,
//               ),
//             ),
//           ),

//           const SizedBox(height: 5),

//           Text(
//             subtitle,
//             style: const TextStyle(
//               fontSize: 10,
//               color: secondaryTextColor,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // =========================================================
//   // PAYMENT DETAIL ROW
//   // =========================================================

//   Widget _detailRow({
//     required IconData icon,
//     required String label,
//     required String value,
//   }) {
//     return Row(
//       children: [
//         Icon(
//           icon,
//           size: 16,
//           color: secondaryTextColor,
//         ),

//         const SizedBox(width: 8),

//         Text(
//           label,
//           style: const TextStyle(
//             fontSize: 12,
//             color: secondaryTextColor,
//           ),
//         ),

//         const Spacer(),

//         Flexible(
//           child: Text(
//             value,
//             textAlign: TextAlign.end,
//             overflow: TextOverflow.ellipsis,
//             style: const TextStyle(
//               fontSize: 12,
//               fontWeight: FontWeight.w600,
//               color: textColor,
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   // =========================================================
//   // PAYMENT CARD
//   // =========================================================

//   Widget _paymentCard(dynamic item) {
//     final int paymentId =
//         int.tryParse(item["paymentId"]?.toString() ?? "0") ?? 0;

//     final String studentName =
//         item["student"]?.toString() ?? "Unknown Student";

//     final String courseTitle =
//         item["course"]?.toString() ?? "Unknown Course";

//     final double amount = _toDouble(item["amount"]);

//     final String paymentType =
//         item["paymentType"]?.toString() ?? "Full";

//     final String parentStatus =
//         item["parentStatus"]?.toString() ?? "Pending";

//     final String tutorStatus =
//         item["tutorStatus"]?.toString() ?? "Pending";

//     final String paymentDate =
//         item["paymentDate"]?.toString().split("T").first ?? "N/A";

//     final bool isUpdating = updatingPaymentId == paymentId;

//     return Container(
//       margin: const EdgeInsets.only(bottom: 16),
//       padding: const EdgeInsets.all(17),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(19),
//         border: Border.all(
//           color: const Color(0xFFEDF0F2),
//         ),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.025),
//             blurRadius: 12,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),

//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [

//           // =================================================
//           // STUDENT AND AMOUNT
//           // =================================================

//           Row(
//             children: [
//               Container(
//                 height: 48,
//                 width: 48,
//                 decoration: BoxDecoration(
//                   color: const Color(0xFFE8F5F2),
//                   borderRadius: BorderRadius.circular(15),
//                 ),
//                 child: const Icon(
//                   Icons.person_rounded,
//                   color: primaryColor,
//                   size: 26,
//                 ),
//               ),

//               const SizedBox(width: 12),

//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       studentName,
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                       style: const TextStyle(
//                         fontSize: 15,
//                         fontWeight: FontWeight.w800,
//                         color: textColor,
//                       ),
//                     ),

//                     const SizedBox(height: 4),

//                     Text(
//                       courseTitle,
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                       style: const TextStyle(
//                         fontSize: 12,
//                         color: secondaryTextColor,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),

//               const SizedBox(width: 8),

//               Column(
//                 crossAxisAlignment: CrossAxisAlignment.end,
//                 children: [
//                   const Text(
//                     "AMOUNT",
//                     style: TextStyle(
//                       fontSize: 9,
//                       color: secondaryTextColor,
//                       fontWeight: FontWeight.bold,
//                       letterSpacing: 0.7,
//                     ),
//                   ),

//                   const SizedBox(height: 5),

//                   Text(
//                     "Rs. ${_formatAmount(amount)}",
//                     style: const TextStyle(
//                       fontSize: 15,
//                       color: primaryColor,
//                       fontWeight: FontWeight.w800,
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),

//           const SizedBox(height: 17),

//           const Divider(
//             height: 1,
//             color: Color(0xFFEDF0F2),
//           ),

//           const SizedBox(height: 15),

//           // =================================================
//           // PAYMENT DETAILS
//           // =================================================

//           _detailRow(
//             icon: Icons.payment_rounded,
//             label: "Payment Type",
//             value: paymentType,
//           ),

//           const SizedBox(height: 12),

//           _detailRow(
//             icon: Icons.calendar_month_rounded,
//             label: "Transaction Date",
//             value: paymentDate,
//           ),

//           const SizedBox(height: 17),

//           // =================================================
//           // PAYMENT STATUS
//           // =================================================

//           Row(
//             children: [
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     const Text(
//                       "PARENT STATUS",
//                       style: TextStyle(
//                         fontSize: 9,
//                         color: secondaryTextColor,
//                         fontWeight: FontWeight.w800,
//                         letterSpacing: 0.5,
//                       ),
//                     ),

//                     const SizedBox(height: 7),

//                     _statusBadge(
//                       parentStatus,
//                       isParent: true,
//                     ),
//                   ],
//                 ),
//               ),

//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     const Text(
//                       "YOUR STATUS",
//                       style: TextStyle(
//                         fontSize: 9,
//                         color: secondaryTextColor,
//                         fontWeight: FontWeight.w800,
//                         letterSpacing: 0.5,
//                       ),
//                     ),

//                     const SizedBox(height: 7),

//                     _statusBadge(tutorStatus),
//                   ],
//                 ),
//               ),
//             ],
//           ),

//           const SizedBox(height: 17),

//           // =================================================
//           // ACTION BUTTONS
//           // =================================================

//           if (isUpdating)
//             const Center(
//               child: Padding(
//                 padding: EdgeInsets.symmetric(vertical: 10),
//                 child: CircularProgressIndicator(
//                   color: primaryColor,
//                   strokeWidth: 2.5,
//                 ),
//               ),
//             )
//           else
//             Row(
//               children: [
//                 Expanded(
//                   child: ElevatedButton.icon(
//                     onPressed: () {
//                       _confirmPaymentStatus(
//                         paymentId,
//                         "Received",
//                         studentName,
//                       );
//                     },

//                     icon: const Icon(
//                       Icons.check_circle_outline,
//                       size: 17,
//                     ),

//                     label: const Text(
//                       "Received",
//                       style: TextStyle(
//                         fontWeight: FontWeight.w700,
//                         fontSize: 12,
//                       ),
//                     ),

//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: successColor,
//                       foregroundColor: Colors.white,
//                       elevation: 0,
//                       padding: const EdgeInsets.symmetric(
//                         vertical: 13,
//                       ),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(11),
//                       ),
//                     ),
//                   ),
//                 ),

//                 const SizedBox(width: 10),

//                 Expanded(
//                   child: OutlinedButton.icon(
//                     onPressed: () {
//                       _confirmPaymentStatus(
//                         paymentId,
//                         "NotReceived",
//                         studentName,
//                       );
//                     },

//                     icon: const Icon(
//                       Icons.cancel_outlined,
//                       size: 17,
//                     ),

//                     label: const Text(
//                       "Not Received",
//                       style: TextStyle(
//                         fontWeight: FontWeight.w700,
//                         fontSize: 12,
//                       ),
//                     ),

//                     style: OutlinedButton.styleFrom(
//                       foregroundColor: dangerColor,
//                       side: const BorderSide(
//                         color: Color(0xFFFFD5D5),
//                       ),
//                       padding: const EdgeInsets.symmetric(
//                         vertical: 13,
//                       ),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(11),
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//         ],
//       ),
//     );
//   }

//   // =========================================================
//   // EMPTY STATE
//   // =========================================================

//   Widget _emptyState() {
//     return Center(
//       child: Padding(
//         padding: const EdgeInsets.all(25),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Container(
//               height: 100,
//               width: 100,
//               decoration: BoxDecoration(
//                 color: const Color(0xFFE8F5F2),
//                 borderRadius: BorderRadius.circular(30),
//               ),
//               child: const Icon(
//                 Icons.account_balance_wallet_outlined,
//                 color: primaryColor,
//                 size: 48,
//               ),
//             ),

//             const SizedBox(height: 22),

//             const Text(
//               "No Pending Payments",
//               style: TextStyle(
//                 fontSize: 18,
//                 fontWeight: FontWeight.w800,
//                 color: textColor,
//               ),
//             ),

//             const SizedBox(height: 9),

//             const Text(
//               "You don't have any payments awaiting confirmation right now.",
//               textAlign: TextAlign.center,
//               style: TextStyle(
//                 fontSize: 13,
//                 height: 1.5,
//                 color: secondaryTextColor,
//               ),
//             ),

//             const SizedBox(height: 20),

//             OutlinedButton.icon(
//               onPressed: () => fetchPayments(),
//               icon: const Icon(Icons.refresh),
//               label: const Text("Refresh"),
//               style: OutlinedButton.styleFrom(
//                 foregroundColor: primaryColor,
//                 side: const BorderSide(color: primaryColor),
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // =========================================================
//   // BUILD
//   // =========================================================

//   @override
//   Widget build(BuildContext context) {
//     final double pendingClearance =
//         _calculatePendingClearance();

//     return Scaffold(
//       backgroundColor: backgroundColor,

//       // =====================================================
//       // APP BAR
//       // =====================================================

//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         scrolledUnderElevation: 0,
//         centerTitle: false,

//         leading: IconButton(
//           icon: const Icon(
//             Icons.arrow_back_ios_new_rounded,
//             color: textColor,
//             size: 19,
//           ),
//           onPressed: () => Navigator.pop(context),
//         ),

//         title: Row(
//           children: [
//             // TUTOR LOGO
//             Container(
//               height: 39,
//               width: 39,
//               padding: const EdgeInsets.all(4),
//               decoration: BoxDecoration(
//                 color: const Color(0xFFE8F5F2),
//                 borderRadius: BorderRadius.circular(11),
//               ),
//               child: Image.asset(
//                 'assets/images/logo.png',
//                 fit: BoxFit.contain,
//                 errorBuilder: (context, error, stackTrace) {
//                   return const Icon(
//                     Icons.school_rounded,
//                     color: primaryColor,
//                     size: 25,
//                   );
//                 },
//               ),
//             ),

//             const SizedBox(width: 10),

//             const Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   "House of Tutor",
//                   style: TextStyle(
//                     color: textColor,
//                     fontSize: 15,
//                     fontWeight: FontWeight.w800,
//                   ),
//                 ),

//                 SizedBox(height: 2),

//                 Text(
//                   "Tutor Dashboard",
//                   style: TextStyle(
//                     color: secondaryTextColor,
//                     fontSize: 10,
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//               ],
//             ),
//           ],
//         ),

//         actions: [
//           IconButton(
//             onPressed: () => fetchPayments(),
//             icon: const Icon(
//               Icons.refresh_rounded,
//               color: primaryColor,
//             ),
//             tooltip: "Refresh Payments",
//           ),

//           const SizedBox(width: 5),
//         ],
//       ),

//       // =====================================================
//       // BODY
//       // =====================================================

//       body: SafeArea(
//         child: isLoading
//             ? const Center(
//                 child: CircularProgressIndicator(
//                   color: primaryColor,
//                 ),
//               )
//             : RefreshIndicator(
//                 color: primaryColor,
//                 onRefresh: () => fetchPayments(
//                   showLoader: false,
//                 ),

//                 child: SingleChildScrollView(
//                   physics: const AlwaysScrollableScrollPhysics(),

//                   child: Padding(
//                     padding: const EdgeInsets.fromLTRB(
//                       17,
//                       22,
//                       17,
//                       25,
//                     ),

//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [

//                         // =====================================
//                         // PAGE HEADER
//                         // =====================================

//                         Row(
//                           children: [
//                             const Expanded(
//                               child: Column(
//                                 crossAxisAlignment:
//                                     CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     "Payment Overview",
//                                     style: TextStyle(
//                                       fontSize: 23,
//                                       fontWeight: FontWeight.w800,
//                                       color: textColor,
//                                     ),
//                                   ),

//                                   SizedBox(height: 6),

//                                   Text(
//                                     "Manage your earnings and payments",
//                                     style: TextStyle(
//                                       fontSize: 12,
//                                       color: secondaryTextColor,
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ),

//                             Container(
//                               padding: const EdgeInsets.symmetric(
//                                 horizontal: 11,
//                                 vertical: 8,
//                               ),
//                               decoration: BoxDecoration(
//                                 color: const Color(0xFFE8F5F2),
//                                 borderRadius: BorderRadius.circular(10),
//                               ),
//                               child: Text(
//                                 "${paymentList.length} Records",
//                                 style: const TextStyle(
//                                   fontSize: 11,
//                                   color: primaryColor,
//                                   fontWeight: FontWeight.w800,
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),

//                         const SizedBox(height: 22),

//                         // =====================================
//                         // SUMMARY CARDS
//                         // =====================================

//                         Row(
//                           children: [
//                             Expanded(
//                               child: _summaryCard(
//                                 title: "Total Collected",
//                                 amount: _formatAmount(
//                                   totalCollected,
//                                 ),
//                                 icon: Icons.account_balance_wallet_rounded,
//                                 color: successColor,
//                                 subtitle: "Successfully received",
//                               ),
//                             ),

//                             const SizedBox(width: 12),

//                             Expanded(
//                               child: _summaryCard(
//                                 title: "Pending Clearance",
//                                 amount: _formatAmount(
//                                   pendingClearance,
//                                 ),
//                                 icon: Icons.pending_actions_rounded,
//                                 color: warningColor,
//                                 subtitle: "Awaiting confirmation",
//                               ),
//                             ),
//                           ],
//                         ),

//                         const SizedBox(height: 27),

//                         // =====================================
//                         // PAYMENT LIST HEADER
//                         // =====================================

//                         Row(
//                           children: [
//                             const Expanded(
//                               child: Text(
//                                 "Payment Records",
//                                 style: TextStyle(
//                                   fontSize: 17,
//                                   fontWeight: FontWeight.w800,
//                                   color: textColor,
//                                 ),
//                               ),
//                             ),

//                             Text(
//                               "${paymentList.length} Pending",
//                               style: const TextStyle(
//                                 fontSize: 11,
//                                 fontWeight: FontWeight.w600,
//                                 color: secondaryTextColor,
//                               ),
//                             ),
//                           ],
//                         ),

//                         const SizedBox(height: 15),

//                         // =====================================
//                         // PAYMENT LIST
//                         // =====================================

//                         if (paymentList.isEmpty)
//                           SizedBox(
//                             height: 340,
//                             child: _emptyState(),
//                           )
//                         else
//                           ...paymentList.map(
//                             (item) => _paymentCard(item),
//                           ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//       ),
//     );
//   }
// }






















// import 'dart:convert';

// import 'package:flutter/material.dart';
// import 'package:house_of_tutor/services/api_client.dart';

// class TutorPaymentScreen extends StatefulWidget {
//   const TutorPaymentScreen({super.key});

//   @override
//   State<TutorPaymentScreen> createState() => _TutorPaymentScreenState();
// }

// class _TutorPaymentScreenState extends State<TutorPaymentScreen> {
//   // =========================================================
//   // STATE VARIABLES
//   // =========================================================

//   bool isLoading = false;
//   List<dynamic> paymentList = [];

//   @override
//   void initState() {
//     super.initState();
//     fetchPayments();
//   }

//   // =========================================================
//   // FETCH PAYMENT LIST API
//   // =========================================================

//   Future<void> fetchPayments() async {
//     if (!mounted) return;

//     setState(() {
//       isLoading = true;
//     });

//     try {
//       final response = await ApiClient.get("/api/Tutor/payment-list");

//       if (response.statusCode == 200) {
//         final decoded = jsonDecode(response.body);

//         if (decoded is List) {
//           setState(() {
//             paymentList = decoded;
//           });
//         } else if (decoded is Map && decoded["data"] != null) {
//           setState(() {
//             paymentList = decoded["data"];
//           });
//         }
//       } else {
//         if (!mounted) return;
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text("Failed to load payments (${response.statusCode})"),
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
//   // UPDATE PAYMENT STATUS API (Received / NotReceived)
//   // =========================================================

//   Future<void> updatePaymentStatus(int paymentId, String status) async {
//     try {
//       final response = await ApiClient.put(
//         "/api/Tutor/payment-status",
//         {
//           "paymentId": paymentId,
//           "status": status,
//         },
//       );

//       if (response.statusCode == 200) {
//         if (!mounted) return;
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text("Payment status updated to $status"),
//             backgroundColor: Colors.green,
//           ),
//         );
//         fetchPayments(); // Refresh list
//       } else {
//         if (!mounted) return;
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text("Failed to update payment status"),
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
//   // CALCULATE TOTAL COLLECTED & PENDING
//   // =========================================================

//   double _calculateTotalCollected() {
//     double total = 0;
//     for (var item in paymentList) {
//       if (item["tutorStatus"] == "Received") {
//         total += (item["amount"] ?? 0).toDouble();
//       }
//     }
//     return total;
//   }

//   double _calculatePendingClearance() {
//     double total = 0;
//     for (var item in paymentList) {
//       if (item["tutorStatus"] != "Received") {
//         total += (item["amount"] ?? 0).toDouble();
//       }
//     }
//     return total;
//   }

//   // =========================================================
//   // BUILD
//   // =========================================================

//   @override
//   Widget build(BuildContext context) {
//     final double totalCollected = _calculateTotalCollected();
//     final double pendingClearance = _calculatePendingClearance();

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
//                     // HEADER TITLE ROW
//                     Row(
//                       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                       children: [
//                         const Text(
//                           "Payment Overview",
//                           style: TextStyle(
//                             fontSize: 20,
//                             fontWeight: FontWeight.bold,
//                             color: Colors.black87,
//                           ),
//                         ),
//                         Text(
//                           "${paymentList.length} Record${paymentList.length == 1 ? '' : 's'}",
//                           style: TextStyle(
//                             fontSize: 13,
//                             color: Colors.grey.shade600,
//                             fontWeight: FontWeight.w500,
//                           ),
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 16),

//                     // SUMMARY OVERVIEW CARD
//                     Container(
//                       padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
//                       decoration: BoxDecoration(
//                         color: Colors.white,
//                         borderRadius: BorderRadius.circular(16),
//                         border: Border.all(color: Colors.grey.shade200),
//                         boxShadow: [
//                           BoxShadow(
//                             color: Colors.black.withOpacity(0.03),
//                             blurRadius: 8,
//                             offset: const Offset(0, 2),
//                           ),
//                         ],
//                       ),
//                       child: Row(
//                         children: [
//                           Expanded(
//                             child: Column(
//                               children: [
//                                 const Text(
//                                   "TOTAL COLLECTED",
//                                   style: TextStyle(
//                                     fontSize: 10,
//                                     color: Colors.grey,
//                                     fontWeight: FontWeight.bold,
//                                     letterSpacing: 0.5,
//                                   ),
//                                 ),
//                                 const SizedBox(height: 6),
//                                 Text(
//                                   "Rs. ${totalCollected.toStringAsFixed(0)}",
//                                   style: const TextStyle(
//                                     fontSize: 16,
//                                     fontWeight: FontWeight.bold,
//                                     color: Color(0xFF009688),
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                           Container(
//                             height: 35,
//                             width: 1,
//                             color: Colors.grey.shade200,
//                           ),
//                           Expanded(
//                             child: Column(
//                               children: [
//                                 const Text(
//                                   "PENDING CLEARANCE",
//                                   style: TextStyle(
//                                     fontSize: 10,
//                                     color: Colors.grey,
//                                     fontWeight: FontWeight.bold,
//                                     letterSpacing: 0.5,
//                                   ),
//                                 ),
//                                 const SizedBox(height: 6),
//                                 Text(
//                                   "Rs. ${pendingClearance.toStringAsFixed(0)}",
//                                   style: const TextStyle(
//                                     fontSize: 16,
//                                     fontWeight: FontWeight.bold,
//                                     color: Colors.amber,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                     const SizedBox(height: 16),

//                     // PAYMENT LIST VIEW
//                     Expanded(
//                       child: paymentList.isEmpty
//                           ? Center(
//                               child: Text(
//                                 "No payment records found",
//                                 style: TextStyle(
//                                   fontSize: 15,
//                                   color: Colors.grey.shade600,
//                                 ),
//                               ),
//                             )
//                           : ListView.builder(
//                               itemCount: paymentList.length,
//                               itemBuilder: (context, index) {
//                                 final item = paymentList[index];

//                                 final int paymentId = item["paymentId"] ?? 0;
//                                 final String studentName = item["student"] ?? "Student Name";
//                                 final String courseTitle = item["course"] ?? "Course Title";
//                                 final double amount = (item["amount"] ?? 0).toDouble();
//                                 final String paymentType = item["paymentType"] ?? "Full";
//                                 final String parentStatus = item["parentStatus"] ?? "Sent";
//                                 final String tutorStatus = item["tutorStatus"] ?? "NotReceived";
//                                 final String paymentDate =
//                                     item["paymentDate"]?.toString().split("T")[0] ?? "";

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
//                                       // TOP ITEM HEADER: Avatar/Name + Amount
//                                       Row(
//                                         children: [
//                                           Container(
//                                             height: 45,
//                                             width: 45,
//                                             decoration: BoxDecoration(
//                                               color: const Color(0xFF009688),
//                                               borderRadius: BorderRadius.circular(25),
//                                             ),
//                                             child: const Icon(
//                                               Icons.person,
//                                               color: Colors.white,
//                                               size: 24,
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
//                                                   courseTitle,
//                                                   style: TextStyle(
//                                                     fontSize: 12,
//                                                     color: Colors.grey.shade600,
//                                                   ),
//                                                 ),
//                                               ],
//                                             ),
//                                           ),
//                                           Column(
//                                             crossAxisAlignment: CrossAxisAlignment.end,
//                                             children: [
//                                               const Text(
//                                                 "AMOUNT",
//                                                 style: TextStyle(
//                                                   fontSize: 9,
//                                                   color: Colors.grey,
//                                                   fontWeight: FontWeight.bold,
//                                                 ),
//                                               ),
//                                               const SizedBox(height: 2),
//                                               Text(
//                                                 "Rs. ${amount.toStringAsFixed(0)}",
//                                                 style: const TextStyle(
//                                                   fontSize: 15,
//                                                   fontWeight: FontWeight.bold,
//                                                   color: Color(0xFF009688),
//                                                 ),
//                                               ),
//                                             ],
//                                           ),
//                                         ],
//                                       ),

//                                       const Padding(
//                                         padding: EdgeInsets.symmetric(vertical: 12),
//                                         child: Divider(height: 1),
//                                       ),

//                                       // DETAILS ROW: Payment Method & Date
//                                       _detailRow(
//                                         icon: Icons.payment_outlined,
//                                         label: "Payment Method",
//                                         value: paymentType,
//                                       ),
//                                       const SizedBox(height: 8),
//                                       _detailRow(
//                                         icon: Icons.calendar_today_outlined,
//                                         label: "Transaction Date",
//                                         value: paymentDate,
//                                       ),

//                                       const SizedBox(height: 12),

//                                       // STATUS BADGES ROW
//                                       Row(
//                                         children: [
//                                           Expanded(
//                                             child: Column(
//                                               crossAxisAlignment: CrossAxisAlignment.start,
//                                               children: [
//                                                 const Text(
//                                                   "PARENT STATUS",
//                                                   style: TextStyle(
//                                                     fontSize: 10,
//                                                     color: Colors.grey,
//                                                     fontWeight: FontWeight.bold,
//                                                   ),
//                                                 ),
//                                                 const SizedBox(height: 6),
//                                                 Container(
//                                                   padding: const EdgeInsets.symmetric(
//                                                     horizontal: 10,
//                                                     vertical: 5,
//                                                   ),
//                                                   decoration: BoxDecoration(
//                                                     color: Colors.red.shade50,
//                                                     borderRadius: BorderRadius.circular(20),
//                                                   ),
//                                                   child: Row(
//                                                     mainAxisSize: MainAxisSize.min,
//                                                     children: [
//                                                       const Icon(Icons.circle, size: 8, color: Colors.redAccent),
//                                                       const SizedBox(width: 5),
//                                                       Text(
//                                                         parentStatus,
//                                                         style: const TextStyle(
//                                                           color: Colors.redAccent,
//                                                           fontSize: 11,
//                                                           fontWeight: FontWeight.bold,
//                                                         ),
//                                                       ),
//                                                     ],
//                                                   ),
//                                                 ),
//                                               ],
//                                             ),
//                                           ),
//                                           Expanded(
//                                             child: Column(
//                                               crossAxisAlignment: CrossAxisAlignment.start,
//                                               children: [
//                                                 const Text(
//                                                   "TUTOR STATUS",
//                                                   style: TextStyle(
//                                                     fontSize: 10,
//                                                     color: Colors.grey,
//                                                     fontWeight: FontWeight.bold,
//                                                   ),
//                                                 ),
//                                                 const SizedBox(height: 6),
//                                                 Container(
//                                                   padding: const EdgeInsets.symmetric(
//                                                     horizontal: 10,
//                                                     vertical: 5,
//                                                   ),
//                                                   decoration: BoxDecoration(
//                                                     color: tutorStatus == "Received"
//                                                         ? Colors.teal.shade50
//                                                         : Colors.orange.shade50,
//                                                     borderRadius: BorderRadius.circular(20),
//                                                   ),
//                                                   child: Row(
//                                                     mainAxisSize: MainAxisSize.min,
//                                                     children: [
//                                                       Icon(
//                                                         Icons.circle,
//                                                         size: 8,
//                                                         color: tutorStatus == "Received"
//                                                             ? const Color(0xFF00695C)
//                                                             : Colors.orange,
//                                                       ),
//                                                       const SizedBox(width: 5),
//                                                       Text(
//                                                         tutorStatus,
//                                                         style: TextStyle(
//                                                           color: tutorStatus == "Received"
//                                                               ? const Color(0xFF00695C)
//                                                               : Colors.orange,
//                                                           fontSize: 11,
//                                                           fontWeight: FontWeight.bold,
//                                                         ),
//                                                       ),
//                                                     ],
//                                                   ),
//                                                 ),
//                                               ],
//                                             ),
//                                           ),
//                                         ],
//                                       ),

//                                       const SizedBox(height: 16),

//                                       // ACTION BUTTONS (Mark Received / Not Received)
//                                       Row(
//                                         children: [
//                                           Expanded(
//                                             child: ElevatedButton(
//                                               style: ElevatedButton.styleFrom(
//                                                 backgroundColor: const Color(0xFF009688),
//                                                 elevation: 0,
//                                                 padding: const EdgeInsets.symmetric(vertical: 12),
//                                                 shape: RoundedRectangleBorder(
//                                                   borderRadius: BorderRadius.circular(10),
//                                                 ),
//                                               ),
//                                               onPressed: () => updatePaymentStatus(paymentId, "Received"),
//                                               child: const Row(
//                                                 mainAxisAlignment: MainAxisAlignment.center,
//                                                 children: [
//                                                   Icon(Icons.check_circle_outline, color: Colors.white, size: 16),
//                                                   SizedBox(width: 4),
//                                                   Text(
//                                                     "Mark Received",
//                                                     style: TextStyle(
//                                                       color: Colors.white,
//                                                       fontWeight: FontWeight.bold,
//                                                       fontSize: 13,
//                                                     ),
//                                                   ),
//                                                 ],
//                                               ),
//                                             ),
//                                           ),
//                                           const SizedBox(width: 10),
//                                           Expanded(
//                                             child: OutlinedButton(
//                                               style: OutlinedButton.styleFrom(
//                                                 side: const BorderSide(color: Colors.redAccent),
//                                                 padding: const EdgeInsets.symmetric(vertical: 12),
//                                                 shape: RoundedRectangleBorder(
//                                                   borderRadius: BorderRadius.circular(10),
//                                                 ),
//                                               ),
//                                               onPressed: () => updatePaymentStatus(paymentId, "NotReceived"),
//                                               child: const Row(
//                                                 mainAxisAlignment: MainAxisAlignment.center,
//                                                 children: [
//                                                   Icon(Icons.cancel_outlined, color: Colors.redAccent, size: 16),
//                                                   SizedBox(width: 4),
//                                                   Text(
//                                                     "Not Received",
//                                                     style: TextStyle(
//                                                       color: Colors.redAccent,
//                                                       fontWeight: FontWeight.bold,
//                                                       fontSize: 13,
//                                                     ),
//                                                   ),
//                                                 ],
//                                               ),
//                                             ),
//                                           ),
//                                         ],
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

//   Widget _detailRow({
//     required IconData icon,
//     required String label,
//     required String value,
//   }) {
//     return Row(
//       children: [
//         Icon(icon, size: 18, color: Colors.grey.shade600),
//         const SizedBox(width: 8),
//         Text(
//           label,
//           style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
//         ),
//         const Spacer(),
//         Text(
//           value,
//           style: const TextStyle(
//             fontSize: 13,
//             fontWeight: FontWeight.w500,
//             color: Colors.black87,
//           ),
//         ),
//       ],
//     );
//   }
// }