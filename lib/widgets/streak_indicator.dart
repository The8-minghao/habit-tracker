import 'package:flutter/material.dart';

class StreakIndicator extends StatelessWidget {
  final int streak;
  const StreakIndicator({super.key, required this.streak});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text('🔥'),
        const SizedBox(width: 4),
        Text('$streak day${streak == 1 ? '' : 's'}'),
      ],
    );
  }
}

