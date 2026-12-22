import 'dart:async';

import 'package:http/http.dart' as http;

import 'package:house_of_tutor/services/api_client.dart';

// =====================================================
// ATTENDANCE API
//
// A thin wrapper around ApiClient for the attendance,
// make-up class, topic and notification endpoints.
//
// Every method returns the decoded JSON, or throws an
// AttendanceException carrying the server's message.
// =====================================================

class AttendanceException implements Exception {
  const AttendanceException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AttendanceApi {
  AttendanceApi._();

  static Future<dynamic> get(String path) => _send(ApiClient.get(path));

  static Future<dynamic> post(String path, Object body) =>
      _send(ApiClient.post(path, body));

  static Future<dynamic> put(String path, [Object? body]) =>
      _send(ApiClient.put(path, body));

  static Future<dynamic> delete(String path) => _send(ApiClient.delete(path));

  static Future<dynamic> _send(Future<http.Response> request) async {
    final http.Response response;

    try {
      response = await request.timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const AttendanceException(
        'Connection timed out. Please try again.',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return ApiClient.decodeJson(response);
    }

    if (response.statusCode == 401) {
      throw const AttendanceException(
        'Your session has expired. Please log in again.',
      );
    }

    throw AttendanceException(
      ApiClient.messageFromBody(response.body) ??
          'Request failed (${response.statusCode}).',
    );
  }
}
