import 'dart:io';

// ============================================================
// BACKEND HTTP PORT
//
// The API pins its port in Program.cs:
//
//   builder.WebHost.UseUrls("http://0.0.0.0:5020");
//
// so the frontend must ALWAYS use 5020 (the old value 5137
// no longer matches the updated backend and causes every
// request to fail with "Connection refused").
// ============================================================

const int kApiHttpPort = 5020;

// ============================================================
// YOUR PC'S IP ADDRESS ON WI-FI
//
// Needed only when testing on a REAL phone/tablet:
// the device and the PC running the API must be on the same
// Wi-Fi network. Find the IP with `ipconfig` (IPv4 Address).
//
// Leave it null and the app falls back to:
//   - Android emulator  -> http://10.0.2.2:5020
//   - Desktop / Web     -> http://localhost:5020
//
// You can also override at run time without editing code:
//   flutter run --dart-define=API_BASE_URL=http://10.90.47.90:5020
// ============================================================

const String? kAndroidLanOverride = 'http://10.90.47.90:5020';

// Backend base URL (no trailing slash, no "/api" suffix).
String get apiBaseUrl {
  const fromEnv = String.fromEnvironment('API_BASE_URL');

  if (fromEnv.isNotEmpty) {
    return fromEnv.replaceAll(RegExp(r'/+$'), '');
  }

  final lan = kAndroidLanOverride?.trim();

  if (lan != null && lan.isNotEmpty) {
    return lan.replaceAll(RegExp(r'/+$'), '');
  }

  if (Platform.isAndroid) {
    // 10.0.2.2 is the Android emulator's alias for the
    // host machine's localhost. (127.0.0.1 on a device or
    // emulator points at the phone itself, NOT your PC.)
    return 'http://10.0.2.2:$kApiHttpPort';
  }

  return 'http://localhost:$kApiHttpPort';
}

// Build a complete API URL.
// Example:
//   buildApiUrl('Student/my-courses')
// becomes:
//   http://10.90.47.90:5020/api/Student/my-courses
String buildApiUrl(String endpoint) {
  String baseUrl = apiBaseUrl.trim();

  baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), '');

  String path = endpoint.trim();

  path = path.replaceAll(RegExp(r'^/+'), '');

  if (!baseUrl.toLowerCase().endsWith('/api')) {
    baseUrl = '$baseUrl/api';
  }

  return '$baseUrl/$path';
}



















// import 'dart:io';

// // Backend HTTP port
// const int kApiHttpPort = 5137;

// // Your PC's IP address on Wi-Fi
// // const String? kAndroidLanOverride = 'http://10.106.94.90:5137';
// const String? kAndroidLanOverride = 'http://10.90.47.90:5020';

// // Backend base URL
// String get apiBaseUrl {
//   const fromEnv = String.fromEnvironment('API_BASE_URL');

//   if (fromEnv.isNotEmpty) {
//     return fromEnv.replaceAll(RegExp(r'/+$'), '');
//   }

//   final lan = kAndroidLanOverride?.trim();

//   if (lan != null && lan.isNotEmpty) {
//     return lan.replaceAll(RegExp(r'/+$'), '');
//   }

//   if (Platform.isAndroid) {
//     return 'http://127.0.0.1:$kApiHttpPort';
//   }

//   return 'http://localhost:$kApiHttpPort';
// }

// // Build complete API URL.
// // Example:
// // Student/upload-course-content
// // becomes:
// // http://10.106.94.90:5254/api/Student/upload-course-content
// String buildApiUrl(String endpoint) {
//   String baseUrl = apiBaseUrl.trim();

//   baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), '');

//   String path = endpoint.trim();

//   path = path.replaceAll(RegExp(r'^/+'), '');

//   if (!baseUrl.toLowerCase().endsWith('/api')) {
//     baseUrl = '$baseUrl/api';
//   }

//   return '$baseUrl/$path';
// }



















// // import 'dart:io';

// // /// HTTP port your API listens on (`launchSettings.json` → `http` profile).
// // const int kApiHttpPort = 5254;

// // /// Physical phone on **Wi‑Fi** — your PC's local IP from `ipconfig`.
// // /// Leave as `null` and use `adb reverse` instead if you prefer USB-only setup.
// // //const String? kAndroidLanOverride = 'http://192.168.137.1:5254';
// // const String? kAndroidLanOverride = 'http://10.106.94.90:5254';//mymobile 
// // /// Backend base URL (no trailing slash).
// // ///
// // /// **Wi‑Fi setup (current):**
// // /// Phone and PC must be on the same Wi‑Fi network. [kAndroidLanOverride] points
// // /// directly at the PC's IP, so no `adb reverse` or cable is needed.
// // ///
// // /// **Override:** `flutter run --dart-define=API_BASE_URL=http://...`
// // String get apiBaseUrl {
// //   const fromEnv = String.fromEnvironment('API_BASE_URL');
// //   if (fromEnv.isNotEmpty) {
// //     return fromEnv.replaceAll(RegExp(r'/$'), '');
// //   }

// //   final lan = kAndroidLanOverride?.trim();
// //   if (lan != null && lan.isNotEmpty) {
// //     return lan.replaceAll(RegExp(r'/$'), '');
// //   }

// //   if (Platform.isAndroid) {
// //     return 'http://127.0.0.1:$kApiHttpPort';
// //   }
// //   return 'http://localhost:$kApiHttpPort';
// // }