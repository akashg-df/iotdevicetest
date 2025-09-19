import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

import '../services/ble_service.dart';
import '../services/hex_converter.dart';

class DeviceListScreen extends StatefulWidget {
  const DeviceListScreen({super.key});

  @override
  State<DeviceListScreen> createState() => _DeviceListScreenState();
}

class _DeviceListScreenState extends State<DeviceListScreen> {
  final BleService _bleService = BleService();
  List<ScanResult> _devices = [];
  bool _scanning = false;

  String? _currentMac;
  bool _onboarded = false;

  // MQTT Client
  late MqttServerClient mqttClient;

  // Logs for UI
  final List<String> _logs = [];

  @override
  void initState() {
    super.initState();
    _addLog("🚀 DeviceListScreen initialized");

    _bleService.onEvent = (event, payload) async {
      _addLog("📡 BLE Event: $event | Payload: $payload");

      switch (event) {
        case "MAC_ACK":
          _currentMac = payload as String?;
          _addLog("🔗 MAC_ACK received: $_currentMac");
          if (_currentMac == null) return;
          _showWifiDialog();
          break;

        case "WIFI_STATUS":
          final arr = payload as List<String>;
          _addLog("📶 WIFI_STATUS payload: $arr");

          if (arr.length > 4 && arr[4] == "01") {
            _addLog("✅ Wi-Fi connected successfully");
            if (Navigator.canPop(context)) Navigator.pop(context);
            _connectToMqtt();
          } else {
            _addLog("❌ Wi-Fi connection failed");
          }
          break;

        case "MQTT_STATUS":
          final arr = payload as List<String>;
          _addLog("🛰️ MQTT_STATUS payload: $arr");

          if (arr.length > 4 && arr[4] == "01") {
            _addLog("🎉 MQTT onboarding success");
            if (!_onboarded) {
              _onboarded = true;
              if (mounted) {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text("✅ Success"),
                    content: const Text("Device onboarded successfully!"),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text("OK"),
                      ),
                    ],
                  ),
                );
              }
            }
          }
          break;

        case "DISCONNECTED":
          _addLog("🔌 Device disconnected");
          _onboarded = false;
          _currentMac = null;
          break;
      }
    };

    FlutterBluePlus.adapterState.listen((state) {
      _addLog("📲 Bluetooth adapter state: $state");
      if (state == BluetoothAdapterState.on && !_scanning) _scanDevices();
    });
  }

  void _addLog(String msg) {
    debugPrint(msg);
    if (mounted) {
      setState(() {
        _logs.add(msg);
      });
    }
  }

  Future<bool> _checkPermissions() async {
    _addLog("🔐 Requesting permissions...");
    final scan = await Permission.bluetoothScan.request();
    final connect = await Permission.bluetoothConnect.request();
    final location = await Permission.locationWhenInUse.request();

    _addLog("🔑 Permission status: scan=${scan.isGranted}, connect=${connect.isGranted}, location=${location.isGranted}");
    return scan.isGranted && connect.isGranted && location.isGranted;
  }

  Future<void> _scanDevices() async {
    _addLog("🔍 Starting BLE device scan...");
    if (!await _checkPermissions()) {
      _addLog("❌ Permissions not granted, stopping scan");
      return;
    }

    setState(() {
      _scanning = true;
      _devices = [];
    });

    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 5));
    final subscription = FlutterBluePlus.scanResults.listen((scanResults) {
      _addLog("📡 Scan results: ${scanResults.length} devices found");
      if (mounted) setState(() => _devices = scanResults);
    });

    await Future.delayed(const Duration(seconds: 5));
    await FlutterBluePlus.stopScan();
    await subscription.cancel();

    _addLog("✅ Scan completed. Devices found: ${_devices.length}");
    setState(() => _scanning = false);
  }

  void _connectToDevice(ScanResult result) async {
    _addLog("🔗 Connecting to device: ${result.device.name} (${result.device.id})");
    try {
      await _bleService.connect(result.device);
      _addLog("✅ Connected to device: ${result.device.name}");
    } catch (e) {
      _addLog("❌ Onboarding error while connecting: $e");
      await _bleService.disconnect();
    }
  }

  void _showWifiDialog() {
    _addLog("📶 Showing Wi-Fi dialog");
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final ssidController = TextEditingController();
        final passController = TextEditingController();

        return AlertDialog(
          title: const Text("Enter Wi-Fi Credentials"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: ssidController, decoration: const InputDecoration(labelText: "SSID")),
              TextField(controller: passController, decoration: const InputDecoration(labelText: "Password"), obscureText: true),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                final ssid = ssidController.text.trim();
                final password = passController.text.trim();
                _addLog("📥 Entered SSID: $ssid, Password: ${password.isNotEmpty ? "******" : "(empty)"}");

                if (ssid.isEmpty || password.isEmpty) {
                  _addLog("⚠️ SSID or Password is empty");
                  return;
                }

                final ssidBytes = HexConverter.getByteArrayData(ssid, true);
                final passBytes = HexConverter.getByteArrayData(password, false);

                _addLog("📤 Sending Wi-Fi credentials...");
                await _bleService.writeData(ssidBytes);
                await Future.delayed(const Duration(milliseconds: 300));
                await _bleService.writeData(passBytes);

                _addLog("🔑 Wi-Fi credentials sent to device");
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text("OK"),
            ),
          ],
        );
      },
    );
  }

  Future<void> _connectToMqtt() async {
    _addLog("🛰️ Connecting to MQTT broker...");

    const broker = "8b0c6528b0834efa9c094b10af725c40.s1.eu.hivemq.cloud";
    const port = 8884;
    const username = "hivemq.webclient.1758290158795";
    const password = "8XP\$BA;39kicO7<a*Ifj";

    mqttClient = MqttServerClient.withPort(broker, "flutter_client", port);
    mqttClient.secure = true;
    mqttClient.logging(on: true);
    mqttClient.keepAlivePeriod = 20;

    mqttClient.onConnected = () {
      _addLog("✅ Connected to MQTT broker!");
      mqttClient.subscribe("test/topic", MqttQos.atMostOnce);
    };
    mqttClient.onDisconnected = () {
      _addLog("❌ Disconnected from MQTT broker!");
    };

    final connMessage = MqttConnectMessage()
        .withClientIdentifier("flutter_client")
        .startClean()
        .authenticateAs(username, password)
        .withWillQos(MqttQos.atLeastOnce);

    mqttClient.connectionMessage = connMessage;

    try {
      await mqttClient.connect();
      _addLog("✅ MQTT connection established");
    } catch (e) {
      _addLog("⚠️ MQTT connection failed: $e");
      mqttClient.disconnect();
    }

    mqttClient.updates?.listen((c) {
      final recMess = c![0].payload as MqttPublishMessage;
      final pt = MqttPublishPayload.bytesToStringAsString(recMess.payload.message);
      _addLog("📩 MQTT message: $pt (topic: ${c[0].topic})");
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Device Onboarding")),
      body: Column(
        children: [
          if (_scanning)
            Container(
              color: Colors.blue,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: const [
                  SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                  SizedBox(width: 12),
                  Text("Searching for Bluetooth devices...", style: TextStyle(color: Colors.white, fontSize: 16)),
                ],
              ),
            ),
          Expanded(
            child: _devices.isEmpty
                ? const Center(child: Text("No devices found", style: TextStyle(fontSize: 18, color: Colors.grey)))
                : ListView.builder(
              itemCount: _devices.length,
              itemBuilder: (ctx, i) {
                final result = _devices[i];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: ListTile(
                    leading: const Icon(Icons.bluetooth, color: Colors.blue),
                    title: Text(result.device.name),
                    subtitle: Text(result.device.id.toString()),
                    onTap: () => _connectToDevice(result),
                  ),
                );
              },
            ),
          ),
          Container(
            height: 150,
            padding: const EdgeInsets.all(8),
            color: Colors.black12,
            child: ListView.builder(
              itemCount: _logs.length,
              itemBuilder: (ctx, i) => Text(_logs[i], style: const TextStyle(fontSize: 12)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton.icon(
              icon: const Icon(Icons.search),
              label: const Text("Scan for Devices"),
              onPressed: _scanning ? null : _scanDevices,
            ),
          ),
        ],
      ),
    );
  }
}

