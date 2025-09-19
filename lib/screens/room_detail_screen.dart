import 'package:flutter/material.dart';
import 'package:percent_indicator/percent_indicator.dart';

class RoomDetailScreen extends StatelessWidget {
  const RoomDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🔹 Top Image (room)
            Stack(
              children: [
                Card(
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    "assets/bedroom.png",
                    width: double.infinity,
                    height: 200,
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned(
                  bottom: 16,
                  left: 20,
                  child: Card(
                    color: Colors.blue,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 6),
                      child: const Text(
                        "Room Name",
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // 🔹 Device ID + Toggle
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      "EX#20190003",
                      style: TextStyle(
                        color: Colors.blue[800],
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Switch(
                    value: true,
                    onChanged: (val) {
                      // Toggle device state
                    },
                  ),
                ],
              ),
            ),

            // 🔹 IAQ Graph
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: Colors.grey.shade300, blurRadius: 6)],
              ),
              child: Column(
                children: [
                  // IAQ Circle
                  CircularPercentIndicator(
                    radius: 60,
                    lineWidth: 10,
                    percent: 0.3, // Example: 30%
                    center: const Text("Overall 3.0"),
                    progressColor: Colors.green,
                    backgroundColor: Colors.grey.shade200,
                  ),
                  const SizedBox(height: 16),

                  // IAQ Reports
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: const [
                      _CustomStat(label: "CO₂", value: 0.5, color: Colors.red),
                      _CustomStat(label: "TVOC", value: 0.7, color: Colors.orange),
                      _CustomStat(label: "TRH", value: 0.6, color: Colors.blue),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Humidity & Temp
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: const [
                      _CustomStat(label: "Humidity", value: 0.6, color: Colors.teal),
                      _CustomStat(label: "Temp", value: 0.4, color: Colors.purple),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Custom stat widget (progress + label)
class _CustomStat extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _CustomStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircularPercentIndicator(
          radius: 40,
          lineWidth: 8,
          percent: value,
          center: Text("${(value * 100).toInt()}%"),
          progressColor: color,
          backgroundColor: Colors.grey.shade200,
        ),
        const SizedBox(height: 6),
        Text(label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
