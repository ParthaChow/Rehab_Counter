//todo exercise 10
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'dart:ui';
import 'dart:math';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'pose_draw.dart';

class ArmExtensionScreen extends StatefulWidget {
  const ArmExtensionScreen({super.key});

  @override
  State<ArmExtensionScreen> createState() => _ArmExtensionScreenState();
}

class _ArmExtensionScreenState extends State<ArmExtensionScreen> {
  late CameraController controller;
  late List<CameraDescription> cameras;

  bool isFront = true;
  bool isInitialized = false;
  bool isBusy = false;

  final poseDetector = PoseDetector(
    options: PoseDetectorOptions(mode: PoseDetectionMode.stream),
  );

  List<Pose> poses = [];
  Size? imageSize;

  int repCount = 0;
  String stage = 'closed';
  String debugState = 'Closed';

  int stableFrames = 0;
  int cooldown = 0;

  double wristDistanceDebug = 0;
  double leftAngleDebug = 0;
  double rightAngleDebug = 0;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    initCamera();
  }

  Future<void> initCamera() async {
    cameras = await availableCameras();

    final selectedCamera = cameras.firstWhere(
          (camera) =>
      camera.lensDirection ==
          (isFront ? CameraLensDirection.front : CameraLensDirection.back),
    );

    controller = CameraController(
      selectedCamera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.nv21,
    );

    await controller.initialize();

    await controller.startImageStream((image) {
      if (!isBusy) {
        isBusy = true;
        processCameraImage(image);
      }
    });

    setState(() {
      isInitialized = true;
    });
  }

  Future<void> switchCamera() async {
    setState(() {
      isInitialized = false;
    });

    isFront = !isFront;

    await controller.dispose();
    await initCamera();
  }

  InputImage convertToInputImage(
      CameraImage image,
      CameraDescription camera,
      ) {
    final rotation = InputImageRotationValue.fromRawValue(
      camera.sensorOrientation,
    ) ??
        InputImageRotation.rotation0deg;

    return InputImage.fromBytes(
      bytes: image.planes.first.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: InputImageFormat.nv21,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  Future<void> processCameraImage(CameraImage image) async {
    try {
      imageSize = Size(image.width.toDouble(), image.height.toDouble());

      final inputImage = convertToInputImage(image, controller.description);
      final detectedPoses = await poseDetector.processImage(inputImage);

      poses = detectedPoses;

      if (poses.isNotEmpty) {
        final pose = poses.first;

        final ls = pose.landmarks[PoseLandmarkType.leftShoulder];
        final le = pose.landmarks[PoseLandmarkType.leftElbow];
        final lw = pose.landmarks[PoseLandmarkType.leftWrist];

        final rs = pose.landmarks[PoseLandmarkType.rightShoulder];
        final re = pose.landmarks[PoseLandmarkType.rightElbow];
        final rw = pose.landmarks[PoseLandmarkType.rightWrist];

        if (ls != null &&
            le != null &&
            lw != null &&
            rs != null &&
            re != null &&
            rw != null) {
          final shoulderWidth = (ls.x - rs.x).abs();
          final wristDistance = (lw.x - rw.x).abs();

          wristDistanceDebug = wristDistance;
          final tolerance  = shoulderWidth * 0.5;
          final leftArmLevel = (lw.y - ls.y).abs() < tolerance;
          final rightArmLevel = (rw.y - rs.y).abs() < tolerance;

          final leftAngle = calculateAngle(
            Offset(ls.x, ls.y),
            Offset(le.x, le.y),
            Offset(lw.x, lw.y),
          );

          final rightAngle = calculateAngle(
            Offset(rs.x, rs.y),
            Offset(re.x, re.y),
            Offset(rw.x, rw.y),
          );

          leftAngleDebug = leftAngle;
          rightAngleDebug = rightAngle;

          final armsStraight = leftAngle > 145 && rightAngle > 145;

          final armsClosed = wristDistance < 55;

          final armsOpen =
              wristDistance > shoulderWidth * 2.4 &&
                  leftArmLevel &&
                  rightArmLevel &&
                  armsStraight;

          if (cooldown > 0) cooldown--;

          if (armsClosed) {
            stableFrames++;

            if (stableFrames > 4) {
              debugState = 'Closed';
              stage = 'closed';
            }
          } else if (armsOpen) {
            stableFrames++;

            if (stableFrames > 4) {
              debugState = 'Open';

              if (stage == 'closed' && cooldown == 0) {
                repCount++;
                cooldown = 12;
              }

              stage = 'open';
            }
          } else {
            stableFrames = 0;
          }
        }
      }
    } catch (e) {
      debugPrint('Error: $e');
    }

    isBusy = false;
    setState(() {});
  }

  double calculateAngle(Offset a, Offset b, Offset c) {
    final ab = Offset(a.dx - b.dx, a.dy - b.dy);
    final cb = Offset(c.dx - b.dx, c.dy - b.dy);

    final dot = ab.dx * cb.dx + ab.dy * cb.dy;
    final magAB = ab.distance;
    final magCB = cb.distance;

    final angle = acos(dot / (magAB * magCB));
    return angle * 180 / pi;
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    controller.dispose();
    poseDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!isInitialized || !controller.value.isInitialized) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: controller.value.previewSize!.height,
                height: controller.value.previewSize!.width,
                child: CameraPreview(controller),
              ),
            ),
          ),

          if (imageSize != null)
            CustomPaint(
              size: Size.infinite,
              painter: PosePainter(
                poses,
                imageSize!,
                isFront,
              ),
            ),

          Positioned(
            top: 60,
            left: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Horizontal Reps: $repCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          Positioned(
            top: 130,
            left: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'State: $debugState',
                style: const TextStyle(
                  color: Colors.yellow,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          // Positioned(
          //   top: 200,
          //   left: 20,
          //   child: Container(
          //     padding: const EdgeInsets.symmetric(
          //       horizontal: 16,
          //       vertical: 12,
          //     ),
          //     decoration: BoxDecoration(
          //       color: Colors.black.withOpacity(0.5),
          //       borderRadius: BorderRadius.circular(16),
          //     ),
          //     child: Text(
          //       'Wrist Distance: ${wristDistanceDebug.toStringAsFixed(0)}',
          //       style: const TextStyle(
          //         color: Colors.cyan,
          //         fontSize: 20,
          //         fontWeight: FontWeight.bold,
          //       ),
          //     ),
          //   ),
          // ),
          //
          // Positioned(
          //   top: 270,
          //   left: 20,
          //   child: Container(
          //     padding: const EdgeInsets.symmetric(
          //       horizontal: 16,
          //       vertical: 12,
          //     ),
          //     decoration: BoxDecoration(
          //       color: Colors.black.withOpacity(0.5),
          //       borderRadius: BorderRadius.circular(16),
          //     ),
          //     child: Column(
          //       crossAxisAlignment: CrossAxisAlignment.start,
          //       children: [
          //         Text(
          //           'Left Angle: ${leftAngleDebug.toStringAsFixed(0)}',
          //           style: const TextStyle(
          //             color: Colors.orange,
          //             fontSize: 20,
          //             fontWeight: FontWeight.bold,
          //           ),
          //         ),
          //         const SizedBox(height: 4),
          //         Text(
          //           'Right Angle: ${rightAngleDebug.toStringAsFixed(0)}',
          //           style: const TextStyle(
          //             color: Colors.lightGreen,
          //             fontSize: 20,
          //             fontWeight: FontWeight.bold,
          //           ),
          //         ),
          //       ],
          //     ),
          //   ),
          // ),

          Positioned(
            top: 60,
            right: 20,
            child: FloatingActionButton(
              mini: true,
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Icon(Icons.arrow_back),
            ),
          ),

          Positioned(
            bottom: 40,
            right: 20,
            child: FloatingActionButton(
              onPressed: switchCamera,
              child: const Icon(Icons.flip_camera_android),
            ),
          ),
        ],
      ),
    );
  }
}
//
// class PosePainter extends CustomPainter {
//   final List<Pose> poses;
//   final Size imageSize;
//   final bool isFrontCamera;
//
//   PosePainter(this.poses, this.imageSize, this.isFrontCamera);
//
//   @override
//   void paint(Canvas canvas, Size size) {
//     final linePaint = Paint()
//       ..color = Colors.green
//       ..strokeWidth = 4
//       ..style = PaintingStyle.stroke;
//
//     final pointPaint = Paint()
//       ..color = Colors.red
//       ..style = PaintingStyle.fill;
//
//     for (final pose in poses) {
//       for (final landmark in pose.landmarks.values) {
//         final x = translateX(landmark.x, size);
//         final y = translateY(landmark.y, size);
//         canvas.drawCircle(Offset(x, y), 4, pointPaint);
//       }
//
//       void drawLine(PoseLandmarkType a, PoseLandmarkType b) {
//         final p1 = pose.landmarks[a];
//         final p2 = pose.landmarks[b];
//
//         if (p1 != null && p2 != null) {
//           canvas.drawLine(
//             Offset(translateX(p1.x, size), translateY(p1.y, size)),
//             Offset(translateX(p2.x, size), translateY(p2.y, size)),
//             linePaint,
//           );
//         }
//       }
//
//       drawLine(PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow);
//       drawLine(PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist);
//       drawLine(PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow);
//       drawLine(PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist);
//       drawLine(PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder);
//       drawLine(PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip);
//       drawLine(PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip);
//       drawLine(PoseLandmarkType.leftHip, PoseLandmarkType.rightHip);
//       drawLine(PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee);
//       drawLine(PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle);
//       drawLine(PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee);
//       drawLine(PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle);
//     }
//   }
//
//   double translateX(double x, Size size) {
//     final previewAspectRatio = imageSize.height / imageSize.width;
//     final screenAspectRatio = size.width / size.height;
//
//     double scaleX;
//     double offsetX;
//
//     if (previewAspectRatio > screenAspectRatio) {
//       scaleX = size.height / imageSize.width;
//       final scaledWidth = imageSize.height * scaleX;
//       offsetX = (scaledWidth - size.width) / 2;
//     } else {
//       scaleX = size.width / imageSize.height;
//       offsetX = 0;
//     }
//
//     double result = (x * scaleX) - offsetX;
//
//     if (isFrontCamera) {
//       result = size.width - result;
//     }
//
//     return result;
//   }
//
//   double translateY(double y, Size size) {
//     final previewAspectRatio = imageSize.height / imageSize.width;
//     final screenAspectRatio = size.width / size.height;
//
//     double scaleY;
//     double offsetY;
//
//     if (previewAspectRatio > screenAspectRatio) {
//       scaleY = size.height / imageSize.width;
//       offsetY = 0;
//     } else {
//       scaleY = size.width / imageSize.height;
//       final scaledHeight = imageSize.width * scaleY;
//       offsetY = (scaledHeight - size.height) / 2;
//     }
//
//     return (y * scaleY) - offsetY;
//   }
//
//   @override
//   bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
// }