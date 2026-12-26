// A test photo full screen, to pinch and drag around while looking for faults.

import 'package:flutter/material.dart';

import '../../../domain/models/camera.dart';

const _closestZoom = 10.0;

Future<void> openPhoto(BuildContext context, CameraPhoto photo) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(),
          body: InteractiveViewer(
            maxScale: _closestZoom,
            child: Center(child: Image.memory(photo.bytes)),
          ),
        ),
      ),
    );
