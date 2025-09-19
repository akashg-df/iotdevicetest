class HexConverter {
  static const int start = 0x01;
  static const int version = 0x01;
  static const int end = 0x15;

  static void _addLog(String message) {
    print("🔹 [HexConverter] $message");
  }

  /// Convert string to byte array for SSID or Password
  static List<int> getByteArrayData(String str, bool isSSID) {
    _addLog('Converting string → bytes');
    _addLog('Input: "$str"  (isSSID=$isSSID)');

    final payload = str.codeUnits;
    final length = payload.length + 2;
    final command = isSSID ? 0xA2 : 0xA3;

    List<int> result = List.filled(payload.length + 6, 0);
    result[0] = start;
    result[1] = version;
    result[2] = length;
    result[3] = command;

    int checksum = 0;
    for (int i = 0; i < payload.length; i++) {
      result[i + 4] = payload[i];
      checksum += result[i + 4];
      _addLog('Adding byte [${i + 4}]: ${payload[i]}  → Interim checksum: $checksum');
    }

    checksum = 0xFF - ((version + length + command + checksum) & 0xFF) + 1;
    result[result.length - 2] = checksum & 0xFF;
    result[result.length - 1] = end;

    _addLog('Length: $length  Command: 0x${command.toRadixString(16).toUpperCase()}');
    _addLog('Final checksum: $checksum');
    _addLog('Final byte array: ${_bytesToHex(result)}');

    return result;
  }

  static List<int> writeMacAddressConfirmation() {
    _addLog('Writing MAC ACK');
    final res = _simpleConfirmation(0xA1);
    _addLog('MAC ACK bytes: ${_bytesToHex(res)}');
    return res;
  }

  static List<int> writeWifiStatusConfirmation() {
    _addLog('Writing Wi-Fi Status Confirmation');
    final res = _simpleConfirmation(0xA4);
    _addLog('Wi-Fi Status bytes: ${_bytesToHex(res)}');
    return res;
  }

  static List<int> writeNoWifiStatusConfirmation() {
    _addLog('Writing NO Wi-Fi Status Confirmation');
    final res = _simpleConfirmation(0xA6, length: 3);
    _addLog('No Wi-Fi bytes: ${_bytesToHex(res)}');
    return res;
  }

  static List<int> sendAckMqttStatusConfirmation() {
    _addLog('Writing MQTT Status ACK');
    final res = _simpleConfirmation(0xA5);
    _addLog('MQTT Status ACK bytes: ${_bytesToHex(res)}');
    return res;
  }

  static List<int> writeMqttUrl(String url) {
    _addLog('Writing MQTT URL: $url');

    final payload = url.codeUnits;
    final length = payload.length + 2;
    //final command = 0xB3;
    final command = 0xA7; // Correct command from the table (0xA7)


    List<int> result = List.filled(payload.length + 6, 0);
    result[0] = start;
    result[1] = version;
    result[2] = length;
    result[3] = command;

    int checksum = 0;
    for (int i = 0; i < payload.length; i++) {
      result[i + 4] = payload[i];
      checksum += result[i + 4];
      _addLog('Adding byte [${i + 4}]: ${payload[i]}  → Interim checksum: $checksum');
    }

    checksum = 0xFF - ((version + length + command + checksum) & 0xFF) + 1;
    result[result.length - 2] = checksum & 0xFF;
    result[result.length - 1] = end;

    _addLog('Length: $length  Command: 0x${command.toRadixString(16).toUpperCase()}');
    _addLog('Final checksum: $checksum');
    _addLog('Final byte array: ${_bytesToHex(result)}');

    return result;
  }

  static List<int> _simpleConfirmation(int command, {int length = 2}) {
    _addLog('Building simple confirmation');
    _addLog('Command: 0x${command.toRadixString(16).toUpperCase()}  Length: $length');

    List<int> result = List.filled(length + 4, 0);
    result[0] = start;
    result[1] = version;
    result[2] = length;
    result[3] = command;

    int checksum = 0;
    checksum = 0xFF - ((version + length + command + checksum) & 0xFF) + 1;
    if (result.length >= 2) result[result.length - 2] = checksum & 0xFF;
    result[result.length - 1] = end;

    _addLog('Checksum: $checksum');
    _addLog('Byte array: ${_bytesToHex(result)}');

    return result;
  }

  static String _bytesToHex(List<int> bytes) {
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join(" ");
  }
}
