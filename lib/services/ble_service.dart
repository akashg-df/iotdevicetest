import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'hex_converter.dart';

typedef BleEventHandler = void Function(String event, dynamic payload);

class BleService {
  BluetoothDevice? _connectedDevice;
  BluetoothCharacteristic? _writeChar;
  BluetoothCharacteristic? _notifyChar;
  BleEventHandler? onEvent;

  bool _macHandled = false;

  BluetoothCharacteristic? get writeChar => _writeChar;

  void _addLog(String message) {
    print("🔹 [BleService] $message");
  }

  Future<void> connect(BluetoothDevice device) async {
    _addLog("Attempting to connect to ${device.name} (${device.id})...");

    await disconnect();
    _macHandled = false;
    _connectedDevice = device;

    try {
      await device.connect(autoConnect: false, timeout: const Duration(seconds: 10));
      _addLog("✅ Connected to ${device.name} (${device.id})");

      try {
        final mtu = await device.requestMtu(247);
        _addLog("📏 MTU requested: $mtu");
      } catch (e) {
        _addLog("⚠️ MTU request failed: $e (ignored)");
      }

      _addLog("🔍 Discovering services...");
      final services = await device.discoverServices();
      for (var service in services) {
        _addLog("📡 Service: ${service.uuid}");
        for (var char in service.characteristics) {
          _addLog(
              "   🔑 Characteristic: ${char.uuid} props=[read:${char.properties.read}, write:${char.properties.write}, notify:${char.properties.notify}]");

          if (char.properties.write && _writeChar == null) {
            _writeChar = char;
            _addLog("✏️ Write characteristic found: ${char.uuid}");
          }

          if (char.properties.notify && _notifyChar == null) {
            _notifyChar = char;
            await char.setNotifyValue(true);
            char.value.listen((value) => _handleNotify(value));
            _addLog("🔔 Notify characteristic found & listening: ${char.uuid}");
          }
        }
      }
    } catch (e) {
      _addLog("❌ Connect error: $e");
    }
  }


  void _handleNotify(List<int> value) async {
    if (value.isEmpty) {
      _addLog("⚠️ Notify received empty value");
      return;
    }

    final hexArray = value.map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).toList();
    _addLog("🔔 Notify received bytes: $hexArray");

    if (hexArray.length < 4) {
      _addLog("⚠️ Notify too short, ignoring");
      return;
    }

    final opcode = hexArray[3];
    _addLog("📥 Handling opcode: $opcode");

    switch (opcode) {
      case "01": // Identification Command (MAC address)
        if (_macHandled) {
          _addLog("ℹ️ MAC already handled, skipping");
          return;
        }
        _macHandled = true;
        if (hexArray.length >= 10) {
          final mac = List.generate(6, (i) => hexArray[4 + i]).join(":");
          _addLog("🆔 MAC Address received: $mac");
          onEvent?.call("MAC_ACK", mac);
          await writeData(HexConverter.writeMacAddressConfirmation()); // Sends 0xA1 ACK
          _addLog("✅ MAC confirmation sent");
        } else {
          _addLog("⚠️ MAC payload too short");
        }
        break;

      case "02": // Wifi SSID received command (Ack)
        _addLog("✅ Wi-Fi SSID sent ACK received");
        break;

      case "03": // Wifi Password received command (Ack)
        _addLog("✅ Wi-Fi Password sent ACK received");
        break;

      case "04": // Wifi connection status command
        _addLog("📶 Wi-Fi status received: ${hexArray[4]}");
        onEvent?.call("WIFI_STATUS", hexArray);
        if (hexArray.length > 4 && hexArray[4] == "01") {
          _addLog("✅ Wi-Fi connected, sending confirmation...");
          await writeData(HexConverter.writeWifiStatusConfirmation());
        } else {
          _addLog("❌ Wi-Fi connection failed");
        }
        break;

      case "05": // MQTT connection status command
        _addLog("🛰️ MQTT status received: ${hexArray[4]}");
        onEvent?.call("MQTT_STATUS", hexArray);
        if (hexArray.length > 4 && hexArray[4] == "01") {
          _addLog("✅ MQTT connected, sending confirmation...");
          await writeData(HexConverter.sendAckMqttStatusConfirmation());
        } else {
          _addLog("❌ MQTT connection failed");
        }
        break;

      case "06": // Device configuration received (Ack)
        _addLog("✅ Device configuration sent ACK received");
        break;

      case "07": // MQTT configuration received (Ack)
        _addLog("✅ MQTT URL sent ACK received");
        break;

      default:
        _addLog("⚠️ Unknown opcode: $opcode");
        break;
    }
  }

  // void _handleNotify(List<int> value) async {
  //   if (value.isEmpty) {
  //     _addLog("⚠️ Notify received empty value");
  //     return;
  //   }
  //
  //   final hexArray = value.map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).toList();
  //   _addLog("🔔 Notify received bytes: $hexArray");
  //
  //   if (hexArray.length < 4) {
  //     _addLog("⚠️ Notify too short, ignoring");
  //     return;
  //   }
  //
  //   final opcode = hexArray[3];
  //   _addLog("📥 Handling opcode: $opcode");
  //
  //   switch (opcode) {
  //     case "01": // MAC_ACK
  //       if (_macHandled) {
  //         _addLog("ℹ️ MAC already handled, skipping");
  //         return;
  //       }
  //       _macHandled = true;
  //       if (hexArray.length >= 10) {
  //         final mac = List.generate(6, (i) => hexArray[4 + i]).join(":");
  //         _addLog("🆔 MAC Address ACK: $mac");
  //         onEvent?.call("MAC_ACK", mac);
  //
  //         await writeData(HexConverter.writeMacAddressConfirmation());
  //         _addLog("✅ MAC confirmation sent");
  //       } else {
  //         _addLog("⚠️ MAC_ACK payload too short");
  //       }
  //       break;
  //
  //     case "02": // Wi-Fi password request
  //       _addLog("📶 Wi-Fi password request received");
  //       onEvent?.call("WIFI_PASS", hexArray);
  //       break;
  //
  //     case "04": // Wi-Fi status
  //       _addLog("📶 Wi-Fi status received: ${hexArray[4]}");
  //       onEvent?.call("WIFI_STATUS", hexArray);
  //       if (hexArray[4] == "01") {
  //         _addLog("✅ Wi-Fi connected, sending confirmation...");
  //         await writeData(HexConverter.writeWifiStatusConfirmation());
  //       } else {
  //         _addLog("❌ Wi-Fi connection failed");
  //       }
  //       break;
  //
  //     case "05": // MQTT status
  //       _addLog("🛰️ MQTT status received: ${hexArray[4]}");
  //       onEvent?.call("MQTT_STATUS", hexArray);
  //       if (hexArray[4] == "01") {
  //         _addLog("✅ MQTT connected, sending confirmation...");
  //         await writeData(HexConverter.sendAckMqttStatusConfirmation());
  //       } else {
  //         _addLog("❌ MQTT connection failed");
  //       }
  //       break;
  //
  //     case "06": // Firmware update
  //       _addLog("⬆️ Firmware update event received");
  //       onEvent?.call("UPDATE", hexArray);
  //       break;
  //
  //     default:
  //       _addLog("⚠️ Unknown opcode: $opcode");
  //       break;
  //   }
  // }

  Future<void> writeData(List<int> data) async {
    if (_writeChar == null) {
      _addLog("⚠️ No write characteristic available");
      return;
    }

    await _writeChar!.write(data, withoutResponse: false);
    _addLog("✏️ Wrote data bytes: ${data.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}");
  }

  Future<void> disconnect() async {
    if (_connectedDevice != null) {
      _addLog("🔌 Disconnecting from ${_connectedDevice!.name} (${_connectedDevice!.id})...");
      await _connectedDevice!.disconnect();
      _connectedDevice = null;
      _writeChar = null;
      _notifyChar = null;
      _macHandled = false;
      onEvent?.call("DISCONNECTED", null);
      _addLog("❌ Disconnected device");
    } else {
      _addLog("ℹ️ No device connected, nothing to disconnect");
    }
  }
}
