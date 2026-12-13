import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/theme.dart';
import '../identity/session.dart';
import '../planner/data.dart';

String greeting(int hour) => switch (hour) {
  < 12 => 'Good morning',
  < 18 => 'Good afternoon',
  _ => 'Good evening',
};

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, required this.session});
  final Session session;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  late final planner = PlannerApi(widget.session);
  late final AppLifecycleListener lifecycle;
  late DateTime now;
  late Future<bool> health;
  Future<Workload>? weekly;
  Timer? clock;

  @override
  void initState() {
    super.initState();
    load();
    lifecycle = AppLifecycleListener(onResume: refresh);
  }

  void load() {
    now = limaNow();
    health = widget.session.client.getHealth();
    weekly = null;
    clock?.cancel();
    final nextHour = now.hour < 12
        ? 12
        : now.hour < 18
        ? 18
        : 24;
    clock = Timer(
      dateOnly(now).add(Duration(hours: nextHour)).difference(now),
      refresh,
    );
  }

  void refresh() {
    if (mounted && widget.session.signedIn) setState(load);
  }

  @override
  void dispose() {
    clock?.cancel();
    lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                children: [
                  Text('Today', style: text.titleMedium),
                  if (widget.session.email == null) const Text('Demo'),
                  TextButton.icon(
                    onPressed: () => widget.session.logout(),
                    icon: const Icon(Icons.logout),
                    label: const Text('Log out'),
                  ),
                ],
              ),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      MaterialLocalizations.of(context).formatMediumDate(now),
                    ),
                    connection(),
                  ],
                ),
              ),
              Semantics(
                header: true,
                child: Text(greeting(now.hour), style: text.displaySmall),
              ),
              const Text('Take today one calm step at a time.'),
            ],
          ),
          panel(AppColors.wellbeing, [
            section('Wellbeing', 'Wellbeing check-in', Icons.spa_outlined),
            const Text(
              'Pause for a gentle reflection on how your week is feeling.',
            ),
            FilledButton(
              onPressed: () => context.go('/wellbeing'),
              child: const Text('Start check-in'),
            ),
          ]),
          panel(AppColors.planner, [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                section('Academic planner', "This week’s plan"),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.textPrimary,
                  ),
                  onPressed: () => context.go('/planner'),
                  child: const Text('Open planner'),
                ),
              ],
            ),
            FutureBuilder<Workload>(
              future: weekly ??= planner.load(dateOnly(now)),
              builder: (context, s) {
                if (s.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator(
                    semanticsLabel: 'Loading weekly plan',
                  );
                }
                if (s.hasError) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Weekly plan unavailable.'),
                      TextButton.icon(
                        onPressed: () => setState(() {
                          weekly = null;
                        }),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry weekly plan'),
                      ),
                    ],
                  );
                }
                return WeeklySummary(workload: s.requireData);
              },
            ),
          ]),
          panel(AppColors.inclusion, [
            section(
              'Inclusion support',
              'Classroom comfort tools',
              Icons.groups_outlined,
            ),
            const Text(
              'Explore participation alternatives and private support request drafts.',
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: () => context.go('/inclusion'),
                child: const Text('Open Inclusion'),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget connection() => FutureBuilder<bool>(
    future: health,
    builder: (context, s) {
      if (s.connectionState != ConnectionState.done) {
        return const Text('Checking connection...');
      }
      final online = s.data == true;
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              online ? 'Connected to server' : 'Server unavailable',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          if (online)
            IconButton(
              tooltip: 'Check again',
              icon: const Icon(
                Icons.check_circle_outline,
                color: Color(0xff295638),
              ),
              onPressed: refresh,
            )
          else
            TextButton(onPressed: refresh, child: const Text('Retry')),
        ],
      );
    },
  );

  Widget panel(Color color, List<Widget> children) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: children,
    ),
  );

  Widget section(String label, String title, [IconData? icon]) {
    final text = Theme.of(context).textTheme;
    final labels = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.titleSmall),
        Semantics(
          header: true,
          child: Text(
            title,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
    if (icon == null) return labels;
    final symbol = CircleAvatar(
      backgroundColor: Colors.white,
      child: Icon(icon, color: AppColors.primary),
    );
    return Row(
      spacing: 12,
      children: [
        if (icon == Icons.spa_outlined) symbol,
        Expanded(child: labels),
        if (icon != Icons.spa_outlined) symbol,
      ],
    );
  }
}

class WeeklySummary extends StatelessWidget {
  const WeeklySummary({super.key, required this.workload});
  final Workload workload;

  @override
  Widget build(BuildContext context) {
    final f = workload.features;
    final pending = f['num_actividades']!;
    if (pending == 0) {
      return Text(
        workload.completed == 0
            ? 'No activities planned this week.'
            : 'All activities completed this week.',
      );
    }
    final metrics = {
      'Workload': capitalize(workload.level),
      'Pending': hours(f['horas_totales']!),
      'Activities': '$pending active',
    };
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final wide = box.maxWidth >= 284 * scale;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in metrics.entries)
                  Container(
                    width: wide ? (box.maxWidth - 16) / 3 : box.maxWidth,
                    padding: EdgeInsets.symmetric(
                      horizontal: wide ? 6 : 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Wrap(
                      direction: Axis.horizontal,
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 10,
                      runSpacing: 6,
                      children: [
                        Text(entry.key, style: text.titleSmall),
                        Text(
                          entry.value,
                          style: text.labelLarge?.copyWith(
                            fontSize: 14,
                            color: entry.key == 'Activities'
                                ? AppColors.primary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        if (!workload.ml) const Text('Workload estimated from known hours.'),
        if (f['num_sin_duracion']! > 0)
          const Text('Some activities have no estimated duration.'),
      ],
    );
  }
}
