// import 'package:flutter/material.dart';
// import '../services/api_service.dart';
// import '../models/device_item.dart';
//
// class ConnectedDeviceList extends StatefulWidget {
//   const ConnectedDeviceList({super.key});
//
//   @override
//   State<ConnectedDeviceList> createState() => _ConnectedDeviceListState();
// }
//
// class _ConnectedDeviceListState extends State<ConnectedDeviceList> {
//   final ApiService _apiService = ApiService();
//   List<DeviceItem> _devices = [];
//   bool _loading = true;
//
//   @override
//   void initState() {
//     super.initState();
//     _loadDevices();
//   }
//
//   Future<void> _loadDevices() async {
//     try {
//       final devices = await _apiService.getConnectedDevices();
//       setState(() {
//         _devices = devices;
//         _loading = false;
//       });
//     } catch (e) {
//       print("Failed to load devices: $e");
//       setState(() => _loading = false);
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text("Connected Devices")),
//       body: _loading
//           ? const Center(child: CircularProgressIndicator())
//           : ListView.builder(
//         itemCount: _devices.length,
//         itemBuilder: (ctx, i) {
//           final device = _devices[i];
//           return ListTile(
//             title: Text(device.customDeviceName),
//             subtitle: Text(device.deviceId),
//           );
//         },
//       ),
//     );
//   }
// }
