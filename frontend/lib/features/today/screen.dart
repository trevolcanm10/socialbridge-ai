import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/preview.dart';
import '../../core/theme/theme.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, required this.client});
  final APIClient client;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  late Future<bool> health = widget.client.getHealth();

  @override
  Widget build(BuildContext context) => FeaturePage(
    title: 'Today',
    children: [
      const Preview(
        title: 'A moment for yourself',
        message: 'Personal check-ins and reflections are coming soon.',
        icon: Icons.favorite_outline,
        color: AppColors.wellbeing,
        path: '/wellbeing',
      ),
      const Preview(
        title: 'Your academic agenda',
        message: 'Classes and deadlines will appear here.',
        icon: Icons.calendar_month_outlined,
        color: AppColors.planner,
        path: '/planner',
      ),
      const Preview(
        title: 'Participation support',
        message:
            'Options for removing barriers and requesting adjustments privately are coming soon.',
        icon: Icons.accessibility_new,
        color: AppColors.inclusion,
        path: '/inclusion',
      ),
      FutureBuilder<bool>(
        future: health,
        builder: (context, snapshot) {
          final checking = snapshot.connectionState != ConnectionState.done;
          final online = snapshot.data == true;
          return Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    checking
                        ? 'Checking connection...'
                        : online
                        ? 'Connected to server'
                        : 'Server unavailable',
                  ),
                ),
                if (!checking)
                  OutlinedButton.icon(
                    onPressed: () => setState(() {
                      health = widget.client.getHealth();
                    }),
                    icon: const Icon(Icons.refresh),
                    label: Text(online ? 'Check again' : 'Retry'),
                  ),
              ],
            ),
          );
        },
      ),
    ],
  );
}
