import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

class CustomDelayedDragStartListener extends ReorderableDelayedDragStartListener {
  const CustomDelayedDragStartListener({super.key, required super.child, super.enabled, required super.index});

  @override
  MultiDragGestureRecognizer createRecognizer() {
    return DelayedMultiDragGestureRecognizer(
      delay: const Duration(milliseconds: 100), // default: 500 ms
      debugOwner: this,
    );
  }
}
