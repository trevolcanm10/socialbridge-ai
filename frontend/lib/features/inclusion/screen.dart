import 'package:flutter/material.dart';
import '../../core/preview.dart';
import '../../core/theme/theme.dart';

class InclusionScreen extends StatelessWidget {
  const InclusionScreen({super.key});

  @override
  Widget build(BuildContext context) => const FeaturePage(
    title: 'Inclusion',
    children: [
      Preview(
        title: 'Participation support',
        message:
            'Options for removing barriers and requesting adjustments privately are coming soon.',
        icon: Icons.accessibility_new,
        color: AppColors.inclusion,
      ),
    ],
  );
}
