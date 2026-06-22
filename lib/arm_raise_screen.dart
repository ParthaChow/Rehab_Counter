// todo exercise 16

import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'dart:ui';
import 'dart:math';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'pose_draw.dart';

class ArmRaiseScreen extends StatefulWidget {
  const ArmRaiseScreen({super.key});

  @override
  State<ArmRaiseScreen> createState() => _ArmRaiseScreenState();
}

class _ArmRaiseScreenState extends State<ArmRaiseScreen> {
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
  String stage = 'down';
  String debugState = 'Down';

  int stableFrames = 0;
  int cooldown = 0;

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

          final leftArmUp = lw.y < ls.y - shoulderWidth * 0.8;
          final rightArmUp = rw.y < rs.y - shoulderWidth * 0.8;

          final leftArmDown = lw.y > ls.y + shoulderWidth * 0.3;
          final rightArmDown = rw.y > rs.y + shoulderWidth * 0.3;

          final armsUp =
              leftArmUp &&
                  rightArmUp &&
                  armsStraight;

          final armsDown =
              leftArmDown &&
                  rightArmDown;

          if (cooldown > 0) cooldown--;

          if (armsDown) {
            stableFrames++;

            if (stableFrames > 4) {
              stage = 'down';
              debugState = 'Down';
            }
          } else if (armsUp) {
            stableFrames++;

            if (stableFrames > 4) {


              if (stage == 'down' && cooldown == 0) {
                repCount++;
                cooldown = 12;
              }
              debugState = 'Up';
              stage = 'up';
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
                'Raise Reps: $repCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          // Positioned(
          //   top: 130,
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
          //       'State: $debugState',
          //       style: const TextStyle(
          //         color: Colors.yellow,
          //         fontSize: 24,
          //         fontWeight: FontWeight.bold,
          //       ),
          //     ),
          //   ),
          // ),
          //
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