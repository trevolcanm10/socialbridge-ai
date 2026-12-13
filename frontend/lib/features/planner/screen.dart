import 'package:flutter/material.dart';
import '../../core/preview.dart';
import '../../core/theme/theme.dart';

class PlannerScreen extends StatelessWidget {
  const PlannerScreen({super.key});

  @override
  Widget build(BuildContext context) => const FeaturePage(
    title: 'Planner',
    children: [
      Preview(
        title: 'Your academic agenda',
        message: 'Classes and deadlines will appear here.',
        icon: Icons.calendar_month_outlined,
        color: AppColors.planner,
      ),
    ],
  );
}
