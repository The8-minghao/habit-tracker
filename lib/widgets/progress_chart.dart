import 'package:flutter/material.dart';

class ProgressChart extends StatelessWidget {
  final double value;
  final String label;
  const ProgressChart({super.key, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0).toDouble();
    final percent = (clamped * 100).toStringAsFixed(0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 120,
          height: 120,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: clamped,
                strokeWidth: 8,
              ),
              Text('$percent%'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(label),
      ],
    );
  }
}

