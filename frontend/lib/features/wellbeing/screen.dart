import 'package:flutter/material.dart';
import '../../core/preview.dart';
import '../../core/theme/theme.dart';

class WellbeingScreen extends StatelessWidget {
  const WellbeingScreen({super.key});

  @override
  Widget build(BuildContext context) => const FeaturePage(
    title: 'Wellbeing',
    children: [
      Preview(
        title: 'A moment for yourself',
        message: 'Personal check-ins and reflections are coming soon.',
        icon: Icons.favorite_outline,
        color: AppColors.wellbeing,
      ),
    ],
  );
}
