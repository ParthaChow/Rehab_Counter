
import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

class PosePainter extends CustomPainter {
  final List<Pose> poses;
  final Size imageSize;
  final bool isFrontCamera;

  PosePainter(this.poses, this.imageSize, this.isFrontCamera);

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = Colors.green
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    final pointPaint = Paint()
      ..color = Colors.red
      ..style = PaintingStyle.fill;

    for (final pose in poses) {
      // Draw points (skip face)
      for (final entry in pose.landmarks.entries) {
        final type = entry.key;
        final lm = entry.value;

         if (type == PoseLandmarkType.nose ||
             type == PoseLandmarkType.leftEye ||
             type == PoseLandmarkType.rightEye ||
             type == PoseLandmarkType.leftEar ||
             type == PoseLandmarkType.rightEar ||
            type == PoseLandmarkType.leftMouth ||
            type == PoseLandmarkType.rightMouth) {
          continue;
        }

        final x = translateX(lm.x, size);
        final y = translateY(lm.y, size);
        canvas.drawCircle(Offset(x, y), 4, pointPaint);
      }

      void drawLine(PoseLandmarkType a, PoseLandmarkType b) {
        final p1 = pose.landmarks[a];
        final p2 = pose.landmarks[b];

        if (p1 != null && p2 != null) {
          canvas.drawLine(
            Offset(translateX(p1.x, size), translateY(p1.y, size)),
            Offset(translateX(p2.x, size), translateY(p2.y, size)),
            linePaint,
          );
        }
      }

      // Full body
      drawLine(PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow);
      drawLine(PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist);
      drawLine(PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow);
      drawLine(PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist);

      drawLine(PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder);

      drawLine(PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip);
      drawLine(PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip);
      drawLine(PoseLandmarkType.leftHip, PoseLandmarkType.rightHip);

      drawLine(PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee);
      drawLine(PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle);
      drawLine(PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee);
      drawLine(PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle);
    }
  }

  double translateX(double x, Size size) {
    final previewAspectRatio = imageSize.height / imageSize.width;
    final screenAspectRatio = size.width / size.height;

    double scaleX;
    double offsetX;

    if (previewAspectRatio > screenAspectRatio) {
      scaleX = size.height / imageSize.width;
      final scaledWidth = imageSize.height * scaleX;
      offsetX = (scaledWidth - size.width) / 2;
    } else {
      scaleX = size.width / imageSize.height;
      offsetX = 0;
    }

    double result = (x * scaleX) - offsetX;

    if (isFrontCamera) {
      result = size.width - result;
    }

    return result;
  }

  double translateY(double y, Size size) {
    final previewAspectRatio = imageSize.height / imageSize.width;
    final screenAspectRatio = size.width / size.height;

    double scaleY;
    double offsetY;

    if (previewAspectRatio > screenAspectRatio) {
      scaleY = size.height / imageSize.width;
      offsetY = 0;
    } else {
      scaleY = size.width / imageSize.height;
      final scaledHeight = imageSize.width * scaleY;
      offsetY = (scaledHeight - size.height) / 2;
    }

    return (y * scaleY) - offsetY;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}