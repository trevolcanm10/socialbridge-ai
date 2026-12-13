import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/theme.dart';
import '../identity/session.dart';
import 'data.dart';
import 'requests.dart';
import 'shared.dart';

enum InclusionView { barriers, recommendations, requests }

class InclusionScreen extends StatefulWidget {
  const InclusionScreen({
    super.key,
    required this.session,
    this.view,
    this.params = const {},
  });
  final Session session;
  final InclusionView? view;
  final Map<String, String> params;
  @override
  State<InclusionScreen> createState() => _InclusionScreenState();
}

class _InclusionScreenState extends State<InclusionScreen> {
  late final api = InclusionApi(widget.session);
  late Future<void> loading = load();
  List<Category> categories = [];
  List<Barrier> options = [];
  List<Draft> drafts = [];
  Set<String> selected = {};
  bool saving = false;
  String? error;

  Future<void> load() async {
    if (widget.view == InclusionView.recommendations) {
      options = await api.recommendations();
      return;
    }
    categories = await api.catalog();
    if (widget.view == InclusionView.barriers) {
      selected = await api.selection();
      final first = widget.params['category'];
      final index = categories.indexWhere((c) => c.id == first);
      if (index > 0) categories.insert(0, categories.removeAt(index));
    } else {
      drafts = await api.drafts();
    }
  }

  Future<void> save() async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await api.select(selected);
      if (mounted) context.go('/inclusion/recommendations');
    } on ApiError catch (e) {
      if (mounted) {
        setState(() {
          saving = false;
          error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: loading,
    builder: (context, state) {
      if (state.connectionState != ConnectionState.done) {
        return const Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Loading inclusion support',
          ),
        );
      }
      if (state.hasError) {
        final failure = state.error;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (widget.view != null) top(context, const SizedBox.shrink()),
            notice(
              failure is ApiError
                  ? failure.message
                  : 'Unable to load inclusion support.',
              error: true,
            ),
            gap,
            primary(
              'Retry',
              () => setState(() {
                loading = load();
              }),
            ),
          ],
        );
      }
      final theme = Theme.of(context).textTheme;
      return switch (widget.view) {
        null => home(theme),
        InclusionView.barriers => selection(theme),
        InclusionView.recommendations => recommendations(theme),
        InclusionView.requests => Requests(
          api: api,
          categories: categories,
          drafts: drafts,
          params: widget.params,
        ),
      };
    },
  );

  Widget page(List<Widget> children) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );

  Widget home(TextTheme theme) {
    const icons = [
      Icons.accessible,
      Icons.devices,
      Icons.groups_outlined,
      Icons.account_balance_outlined,
      Icons.forum_outlined,
      Icons.schedule,
    ];
    const colors = [mint, AppColors.wellbeing, AppColors.planner];
    return page([
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('Academic inclusion'),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton(
                onPressed: () => context.go('/inclusion/requests'),
                child: pill('${drafts.length} drafts', icon: Icons.edit_note),
              ),
              IconButton(
                tooltip: 'Log out',
                onPressed: () => widget.session.logout(),
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
        ],
      ),
      heading(context, 'Inclusion support'),
      gap,
      panel([
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: const AspectRatio(
            aspectRatio: 2.2,
            child: CustomPaint(painter: BridgeArt()),
          ),
        ),
        gap,
        Text('Shape how you participate', style: theme.titleLarge),
        const SizedBox(height: 6),
        const Text(
          'Pick the classroom barriers you notice most to explore practical alternatives. Your drafts stay private.',
        ),
        space,
        primary(
          'Select your barriers',
          () => context.go('/inclusion/barriers'),
        ),
      ], color: mint),
      space,
      Row(
        children: [
          Expanded(child: heading(context, 'Barrier categories', small: true)),
          Text('${categories.length} areas'),
        ],
      ),
      gap,
      if (categories.isEmpty) const Text('No barriers are available yet.'),
      LayoutBuilder(
        builder: (context, box) {
          final count = box.maxWidth >= 660
              ? 3
              : box.maxWidth >= 300 &&
                    MediaQuery.textScalerOf(context).scale(14) < 19
              ? 2
              : 1;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final (i, category) in categories.indexed)
                SizedBox(
                  width: (box.maxWidth - (count - 1) * 12) / count,
                  child: panel(
                    [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: CircleAvatar(
                          backgroundColor: colors[i % colors.length],
                          foregroundColor: AppColors.textPrimary,
                          child: Icon(icons[i % icons.length]),
                        ),
                      ),
                      gap,
                      Text(category.name, style: theme.titleMedium),
                      Text(
                        '${category.barriers.length} barriers',
                        style: theme.bodySmall,
                      ),
                    ],
                    padding: 14,
                    onTap: () => context.go(
                      '/inclusion/barriers',
                      extra: {'category': category.id},
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      gap,
      panel([
        Row(
          children: [
            const CircleAvatar(
              backgroundColor: mint,
              child: Icon(Icons.inbox_outlined, color: AppColors.textPrimary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Private support requests', style: theme.titleMedium),
                  const Text('Compose and save notes'),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ], onTap: () => context.go('/inclusion/requests')),
    ]);
  }

  Widget selection(TextTheme theme) => Column(
    children: [
      Expanded(
        child: page([
          top(
            context,
            Semantics(
              liveRegion: true,
              child: pill('${selected.length} selected'),
            ),
          ),
          gap,
          heading(context, 'Select barriers'),
          gap,
          const Text(
            'Choose any moments that make class feel harder. You can adjust these anytime.',
          ),
          if (categories.isEmpty) const Text('No barriers are available yet.'),
          for (final category in categories) ...[
            space,
            Text(category.name, style: theme.titleLarge),
            gap,
            for (final barrier in category.barriers) ...[
              Card(
                margin: EdgeInsets.zero,
                color: selected.contains(barrier.id) ? mint : Colors.white,
                clipBehavior: Clip.antiAlias,
                child: CheckboxListTile(
                  checkboxShape: const CircleBorder(),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  title: Text(barrier.name, style: theme.titleMedium),
                  subtitle: Text(barrier.description),
                  value: selected.contains(barrier.id),
                  onChanged: saving
                      ? null
                      : (value) => setState(() {
                          if (value == true) {
                            selected.add(barrier.id);
                          } else {
                            selected.remove(barrier.id);
                          }
                        }),
                ),
              ),
              gap,
            ],
          ],
        ]),
      ),
      Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error != null) notice(error!, error: true),
            primary(
              saving
                  ? 'Saving...'
                  : 'View recommendations (${selected.length})',
              saving ? null : save,
            ),
          ],
        ),
      ),
    ],
  );

  Widget recommendations(TextTheme theme) => page([
    top(
      context,
      TextButton.icon(
        icon: const Icon(Icons.tune),
        label: const Text('Edit barriers'),
        onPressed: () => context.go('/inclusion/barriers'),
      ),
    ),
    gap,
    heading(context, 'Participation options'),
    gap,
    Text(
      options.isEmpty
          ? 'Select barriers to see participation options.'
          : 'Practical classroom alternatives based on your ${options.length} selected barriers.',
    ),
    gap,
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [for (final barrier in options) pill(barrier.name)],
    ),
    space,
    for (final (i, barrier) in options.indexed)
      for (final (j, option) in barrier.alternatives.indexed) ...[
        panel([
          Text('For ${barrier.name}', style: theme.bodySmall),
          Text(option.name, style: theme.titleLarge),
          gap,
          Text(option.description),
          gap,
          Align(
            alignment: Alignment.centerLeft,
            child: primary(
              'Draft request note',
              () => context.go(
                '/inclusion/requests',
                extra: {'barrier': barrier.id, 'alternative': option.id},
              ),
            ),
          ),
        ], color: i == 0 && j == 0 ? mint : Colors.white),
        gap,
      ],
    notice(
      'These are everyday participation options. Nothing is sent automatically.',
    ),
  ]);
}
