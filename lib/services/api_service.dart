import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl =
      "https://overtureiot.broan-nutone.com/overturev2/api/v1/ciaq";
  static const String clientId =
      "broan-ciaq-app.client.e48bfce9b047459a88ecc42daedd53e3";
  static const String clientSecret =
      "7ee756bccd3ae031ef53d1a938ebf07f905f8819e77f79bf025794515941ec70";

  String? _accessToken;
  String? _homeId;

  Future<void> authenticate(String username, String password) async {
    final uri = Uri.parse(
        "$baseUrl/oauth/token?grant_type=password&username=$username&password=$password");

    final headers = {
      "Authorization": "Basic ${base64Encode(utf8.encode("$clientId:$clientSecret"))}"
    };

    print("🔑 Requesting access token...");
    final response = await http.post(uri, headers: headers);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      _accessToken = data["access_token"];
      print("✅ Auth success: $_accessToken");
    } else {
      print("❌ Auth failed: ${response.body}");
      throw Exception("Auth failed");
    }
  }

  Future<void> fetchHomeDetails() async {
    final uri = Uri.parse("$baseUrl/user/getallhomesandUserInfo");
    final response = await http.get(uri, headers: _headers());

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      _homeId = data[0]["homeId"];
      print("🏠 HomeId: $_homeId");
    } else {
      print("❌ Home fetch failed: ${response.body}");
      throw Exception("Home fetch failed");
    }
  }

  /// Validate device MAC
  Future<Map<String, dynamic>> validateDeviceMac(String mac, String deviceCategory) async {
    final uri = Uri.parse("$baseUrl/thingworx/admin/validateDeviceMacAddress");
    final body = jsonEncode({
      "deviceCategory": deviceCategory,
      "macaddress": mac,
      "productType": ""
    });

    print("🛠️ Validating MAC $mac with category $deviceCategory");
    final response = await http.post(uri,
        headers: _headers(
            extra: {"home_id": _homeId!, "Content-Type": "application/json"}),
        body: body);

    print("📡 Validate response: ${response.body}");

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception("MAC validation failed: ${response.statusCode}");
    }
  }

  /// Check if device exists
  Future<Map<String, dynamic>> isDeviceExists(String deviceId) async {
    final uri = Uri.parse("$baseUrl/device/admin/isDeviceExists/$deviceId");
    print("🔎 Checking if device exists: $deviceId");
    final response = await http.post(uri, headers: _headers(extra: {"home_id": _homeId!}));
    print("📡 Exists response: ${response.body}");
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Check device exists failed: ${response.statusCode}");
    }
  }

  /// Delete device
  Future<Map<String, dynamic>> deleteDevice(String deviceId) async {
    final uri = Uri.parse("$baseUrl/device/user/deleteDevice/$deviceId");
    print("🗑️ Deleting device $deviceId");
    final response = await http.delete(uri, headers: _headers());
    print("📡 Delete response: ${response.body}");
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Delete device failed: ${response.statusCode}");
    }
  }

  /// Create device
  Future<Map<String, dynamic>> createDevice(String mac, String deviceCategory, String deviceType) async {
    final uri = Uri.parse("$baseUrl/thingworx/admin/createDevice");
    final body = jsonEncode({
      "broanSpecific": true,
      "customDeviceName": "BROAN_$mac",
      "deviceCategory": deviceCategory,
      "deviceConfig": "1",
      "deviceType": deviceType,
      "light": false,
      "location": "215058",
      "maximumSpeedAvail": 0,
      "productNumber": "",
      "productType": "",
      "ratedCFM": 0,
      "systemType": deviceCategory,
      "udid": "RS21X3898",
      "uhid": "SH#17580253435882345"
    });

    print("⚙️ Creating device $mac with category $deviceCategory and type $deviceType");
    final response = await http.post(uri,
        headers: _headers(
            extra: {"home_id": _homeId!, "Content-Type": "application/json"}),
        body: body);

    print("📡 Create response: ${response.body}");

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Create device failed: ${response.statusCode}");
    }
  }

  /// Add device
  Future<Map<String, dynamic>> addDevice(String deviceId, String deviceCategory, String deviceType) async {
    final uri = Uri.parse("$baseUrl/device/admin/addDevice");
    final body = jsonEncode({
      "deviceId": deviceId,
      "deviceName": "BROAN_$deviceId",
      "deviceType": deviceType,
      "productNumber": "",
      "realDeviceName": "BROAN_$deviceId",
      "roomId": 215058
    });

    print("➕ Adding device $deviceId with category $deviceCategory and type $deviceType");
    final response = await http.post(uri,
        headers: _headers(
            extra: {"home_id": _homeId!, "Content-Type": "application/json"}),
        body: body);

    print("📡 Add response: ${response.body}");
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Add device failed: ${response.statusCode}");
    }
  }

  Map<String, String> _headers({Map<String, String>? extra}) {
    final headers = {"Authorization": "Bearer $_accessToken"};
    if (extra != null) headers.addAll(extra);
    return headers;
  }
}