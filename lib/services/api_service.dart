import "dart:convert";
import "dart:math";
import "package:http/http.dart" as http;
import "package:shared_preferences/shared_preferences.dart";
import "../config/app_config.dart";

class ApiService {
  static String? _lastGeneratedOtp;
  static String? _lastOtpMobile;

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("auth_token");
  }

  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("auth_token", token);
  }

  static Future<void> saveMobile(String mobile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("user_mobile", mobile);
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove("auth_token");
    await prefs.remove("user_mobile");
  }

  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {
      "Content-Type": "application/json",
      if (token != null && token.isNotEmpty) "Authorization": "Bearer $token",
    };
  }

  // Generate a 4-digit OTP (1000-9999)
  static String _generateOtp() {
    final rand = Random.secure();
    final code = 1000 + rand.nextInt(9000);
    return code.toString();
  }

  // Trigger SMS OTP via Navy API using transac=check_otp with dynamic mobile + generated OTP
  static Future<Map<String, dynamic>> sendOtp(String mobile) async {
    final cleanMobile = mobile.replaceAll(RegExp(r"[^0-9]"), "");
    final otp = _generateOtp();
    _lastGeneratedOtp = otp;
    _lastOtpMobile = cleanMobile;

    final url = AppConfig.buildNavyCheckOtpUrl(cleanMobile, otp);
    final res = await http.get(Uri.parse(url));

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return {"status": "success", "otp": otp, "raw": res.body};
    }
    throw Exception("SMS OTP failed (${res.statusCode}): ${res.body}");
  }

  // Verify user-entered OTP against the auto-generated OTP
  static Future<Map<String, dynamic>> verifyOtp(String mobile, String otp) async {
    final cleanMobile = mobile.replaceAll(RegExp(r"[^0-9]"), "");
    if (_lastGeneratedOtp == null || _lastOtpMobile != cleanMobile) {
      throw Exception("Please request a new OTP first.");
    }
    if (otp.trim() != _lastGeneratedOtp) {
      throw Exception("Invalid OTP. Please try again.");
    }
    await saveMobile(cleanMobile);
        final prefs = await SharedPreferences.getInstance();
    await prefs.remove("user_name");
    await prefs.setString("user_role", "user");
    try {
      final data = await post("https://kirbilifesciences.com/urban-estates-api/login.php", {"action": "otp_login", "mobile": cleanMobile, "otp": otp.trim(), "otp_verified": true});
      if (data is Map && data["user"] is Map) {
        final user = data["user"] as Map;
        await prefs.setString("user_name", "${user["username"] ?? ""}");
        await prefs.setString("user_role", "${user["role"] ?? "user"}");
      }
    } catch (_) {}
    _lastGeneratedOtp = null;
    _lastOtpMobile = null;
    return {"status": "success", "mobile": cleanMobile};
  }

  static Future<dynamic> get(String url) async {
    final res = await http.get(Uri.parse(url), headers: await _headers());
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body);
    }
    throw Exception("Request failed (${res.statusCode}): ${res.body}");
  }

  static Future<dynamic> post(String url, Map<String, dynamic> body) async {
    final res = await http.post(
      Uri.parse(url),
      headers: await _headers(),
      body: jsonEncode(body),
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body);
    }
    throw Exception("Request failed (${res.statusCode}): ${res.body}");
  }
}
