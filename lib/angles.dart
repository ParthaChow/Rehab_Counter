import 'dart:math';
import 'package:flutter/material.dart';

double calculateAngle(Offset a, Offset b, Offset c) {
  final ab = Offset(a.dx - b.dx, a.dy - b.dy);
  final cb = Offset(c.dx - b.dx, c.dy - b.dy);

  final dot = ab.dx * cb.dx + ab.dy * cb.dy;
  final magAB = ab.distance;
  final magCB = cb.distance;

  final cosValue = (dot / (magAB * magCB)).clamp(-1.0, 1.0);
  final angle = acos(cosValue);

  return angle * 180 / pi;
}