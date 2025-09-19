import 'package:permission_handler/permission_handler.dart';

class PermissionHelper {
  static Future<void> requestBlePermissions() async {
    await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse
    ].request();
  }
}
