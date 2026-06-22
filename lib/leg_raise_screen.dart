import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'dart:ui';
import 'dart:math';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'pose_draw.dart';

class LegRaiseScreen extends StatefulWidget {
  const LegRaiseScreen({super.key});

  @override
  State<LegRaiseScreen> createState() => _LegRaiseScreenState();
}

class _LegRaiseScreenState extends State<LegRaiseScreen> {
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
  String debugState = 'DOWN';
  String activeLeg = '';

  int stableFrames = 0;

  // 🔥 NEW: lift value for debug
  double currentLift = 0;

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
    setState(() => isInitialized = false);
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

      final inputImage =
      convertToInputImage(image, controller.description);
      final detectedPoses =
      await poseDetector.processImage(inputImage);

      poses = detectedPoses;

      if (poses.isNotEmpty) {
        final pose = poses.first;

        final lh = pose.landmarks[PoseLandmarkType.leftHip];
        final la = pose.landmarks[PoseLandmarkType.leftAnkle];

        final rh = pose.landmarks[PoseLandmarkType.rightHip];
        final ra = pose.landmarks[PoseLandmarkType.rightAnkle];

        if (lh != null && la != null && rh != null && ra != null) {

          // ✅ CORE LOGIC: vertical lift
          final leftLift = lh.y - la.y;
          final rightLift = rh.y - ra.y;

          final activeLift = max(leftLift, rightLift);
          currentLift = activeLift;

          // detect active leg
          if (leftLift > rightLift) {
            activeLeg = 'LEFT';
          } else if (rightLift > leftLift) {
            activeLeg = 'RIGHT';
          } else {
            activeLeg = '';
          }

          // ✅ THRESHOLDS (tune if needed)
          final isUp = activeLift > 80;     // leg raised
          final isDown = activeLift < 20;   // leg flat

          if (isDown) {
            stableFrames++;

            if (stableFrames > 4) {
              stage = 'down';
              debugState = 'DOWN';
            }

          } else if (isUp) {
            stableFrames++;

            if (stableFrames > 4) {
              if (stage == 'down') {
                repCount++;
              }

              stage = 'up';
              debugState = 'UP ($activeLeg)';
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
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          // CAMERA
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

          // SKELETON
          if (imageSize != null)
            CustomPaint(
              size: Size.infinite,
              painter: PosePainter(poses, imageSize!, isFront),
            ),

          // REP COUNT
          Positioned(
            top: 60,
            left: 20,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Reps: $repCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          // DEBUG BOX
          Positioned(
            top: 140,
            left: 20,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'State: $debugState',
                    style: const TextStyle(
                      color: Colors.yellow,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Text(
                  //   'Lift: ${currentLift.toStringAsFixed(1)}',
                  //   style: const TextStyle(
                  //     color: Colors.white,
                  //     fontSize: 16,
                  //   ),
                  // ),
                ],
              ),
            ),
          ),

          // BACK BUTTON
          Positioned(
            top: 60,
            right: 20,
            child: FloatingActionButton(
              mini: true,
              onPressed: () => Navigator.pop(context),
              child: const Icon(Icons.arrow_back),
            ),
          ),

          // SWITCH CAMERA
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