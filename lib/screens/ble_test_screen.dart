import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class BleTestScreen extends StatefulWidget {
  const BleTestScreen({super.key});

  @override
  State<BleTestScreen> createState() => _BleTestScreenState();
}

class _BleTestScreenState extends State<BleTestScreen> {
  List<ScanResult> _devices = [];
  bool _scanning = false;

  Future<void> _scanDevices() async {
    setState(() {
      _scanning = true;
      _devices = [];
    });

    // Important: clear scan results before starting
    FlutterBluePlus.scanResults.listen((results) {
      setState(() {
        // Avoid duplicates
        for (final r in results) {
          if (!_devices.any((d) => d.device.id == r.device.id)) {
            _devices.add(r);
          }
        }
      });
    });

    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 5));

    await Future.delayed(const Duration(seconds: 6));
    await FlutterBluePlus.stopScan();

    setState(() => _scanning = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("BLE Test Scan")),
      body: Column(
        children: [
          if (_scanning) const LinearProgressIndicator(),
          ElevatedButton(
            onPressed: _scanDevices,
            child: const Text("Scan for Devices"),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _devices.length,
              itemBuilder: (ctx, i) {
                final result = _devices[i];
                return ListTile(
                  title: Text(result.device.name.isEmpty
                      ? "Unknown"
                      : result.device.name),
                  subtitle: Text(result.device.id.toString()),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
