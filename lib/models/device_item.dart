class DeviceItem {
  final String deviceId;
  final String customDeviceName;

  DeviceItem({required this.deviceId, required this.customDeviceName});

  factory DeviceItem.fromJson(Map<String, dynamic> json) {
    return DeviceItem(
      deviceId: json["deviceId"] ?? "",
      customDeviceName: json["customDeviceName"] ?? "",
    );
  }
}
