// todo exrcise 01
import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'dart:math';


class LegRaiseScreen extends StatefulWidget {
  const LegRaiseScreen({super.key});

  @override
  State<LegRaiseScreen> createState() => _LegRaiseScreenState();
}

class _LegRaiseScreenState extends State<LegRaiseScreen> {
  int reps = 0;
  String state = "DOWN";

  // Thresholds
  final double upThreshold = 80;
  final double downThreshold = 160;

  double _calculateAngle(PoseLandmark a, PoseLandmark b, PoseLandmark c) {
    final ab = Offset(a.x - b.x, a.y - b.y);
    final cb = Offset(c.x - b.x, c.y - b.y);

    final dot = (ab.dx * cb.dx + ab.dy * cb.dy);
    final magAB = sqrt(ab.dx * ab.dx + ab.dy * ab.dy);
    final magCB = sqrt(cb.dx * cb.dx + cb.dy * cb.dy);

    final angle = acos((dot / (magAB * magCB)).clamp(-1.0, 1.0));

    return angle * (180 / 3.1415926535);
  }

  void processPose(Pose pose) {
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final leftHip = pose.landmarks[PoseLandmarkType.leftHip];
    final leftKnee = pose.landmarks[PoseLandmarkType.leftKnee];

    if (leftShoulder == null || leftHip == null || leftKnee == null) return;

    final hipAngle =
    _calculateAngle(leftShoulder, leftHip, leftKnee);

    // Debug print (optional)
    // print("Hip Angle: $hipAngle");

    if (hipAngle < upThreshold && state == "DOWN") {
      state = "UP";
    }

    if (hipAngle > downThreshold && state == "UP") {
      reps++;
      state = "DOWN";
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Straight Leg Raise"),
        backgroundColor: const Color(0xFF7B1FA2),
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: Text(
                "$reps",
                style: const TextStyle(
                  fontSize: 60,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF7B1FA2),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              "State: $state",
              style: const TextStyle(fontSize: 18),
            ),
          ),
        ],
      ),
    );
  }
}