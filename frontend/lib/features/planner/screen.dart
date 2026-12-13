import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';
import '../../core/network/api_client.dart';
import '../identity/session.dart';
import 'calendar.dart';
import 'data.dart';
import 'editor.dart';
import 'shared.dart';

enum _View { home, calendar, tasks, editor, workload }

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key, required this.session});
  final Session session;
  @override
  State<PlannerScreen> createState() => _PlannerState();
}

class _PlannerState extends State<PlannerScreen> {
  late final api = PlannerApi(widget.session);
  _View view = _View.home, previous = _View.home;
  DateTime day = limaToday();
  bool completed = false, busy = false;
  String? error;
  Activity? editing;
  late Future<List<Activity>> items = api.list();
  late Future<Workload> weekly = api.load(day);

  void refresh() {
    items = api.list();
    weekly = api.load(day);
  }

  void go(_View next) {
    setState(() {
      error = null;
      view = next;
      if (next == _View.home || next == _View.workload) weekly = api.load(day);
    });
  }

  void back() => go(view == _View.editor ? previous : _View.home);
  void edit([Activity? item]) {
    previous = view;
    editing = item;
    go(_View.editor);
  }

  Future<void> mutate(Future<void> Function() action, {Activity? saved}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
      if (!mounted) return;
      if (saved != null) {
        view = previous;
        day = saved.due;
        completed = saved.completed;
      }
      items = api.list();
      if (view == _View.home) weekly = api.load(day);
    } catch (e) {
      error = e is ApiError && e.status == 422
          ? 'Check the activity details.'
          : 'Could not confirm the change. Check your tasks before trying again.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> remove(Activity a) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete activity?'),
        content: Text(a.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (mounted && yes == true) await mutate(() => api.delete(a));
  }

  Widget header(String name, {bool add = true}) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          BackButton(onPressed: back),
          Flexible(child: heading(name, size: 23)),
        ],
      ),
      if (add) addButton(),
    ],
  );
  Widget addButton() => FilledButton.icon(
    onPressed: () => edit(),
    icon: const Icon(Icons.add),
    label: const Text('Add activity'),
  );
  Widget weekPicker() => Row(
    children: [
      IconButton(
        tooltip: 'Previous week',
        onPressed:
            monday(day).year == 1 &&
                monday(day).month == 1 &&
                monday(day).day == 1
            ? null
            : () => moveWeek(-7),
        icon: const Icon(Icons.chevron_left),
      ),
      Expanded(
        child: Text(
          'Week of ${shortDate(context, monday(day))}',
          textAlign: TextAlign.center,
        ),
      ),
      IconButton(
        tooltip: 'Next week',
        onPressed:
            day.add(const Duration(days: 7)).isAfter(DateTime.utc(9999, 12, 26))
            ? null
            : () => moveWeek(7),
        icon: const Icon(Icons.chevron_right),
      ),
    ],
  );
  void moveWeek(int days) => setState(() {
    day = day.add(Duration(days: days));
    weekly = api.load(day);
  });
  Widget row(Activity a, {bool compact = false}) => card([
    Row(
      children: [
        IconButton(
          tooltip: a.completed ? 'Reopen ${a.title}' : 'Complete ${a.title}',
          onPressed: () => mutate(() => api.save(a, done: !a.completed)),
          icon: Icon(
            a.completed ? Icons.check_circle : Icons.radio_button_unchecked,
            color: purple,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              if (!compact)
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    badge(capitalize(a.kind)),
                    badge(
                      '${capitalize(a.priority)} priority',
                      AppColors.wellbeing,
                    ),
                  ],
                ),
              strong(a.title),
              Text(
                'Due ${shortDate(context, a.due)} · ${a.duration == null ? "Duration unknown" : hours(a.duration!)}',
              ),
            ],
          ),
        ),
        if (compact)
          IconButton(
            tooltip: 'Edit ${a.title}',
            onPressed: () => edit(a),
            icon: const Icon(Icons.chevron_right),
          ),
      ],
    ),
    if (!compact)
      Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          badge(
            a.completed ? 'Completed' : 'Pending',
            a.completed ? AppColors.inclusion : AppColors.background,
          ),
          IconButton(
            tooltip: 'Edit ${a.title}',
            onPressed: () => edit(a),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete ${a.title}',
            onPressed: () => remove(a),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
  ]);

  Widget retry(String what, VoidCallback action) => OutlinedButton(
    onPressed: action,
    child: Text('Could not load $what. Retry'),
  );
  Widget workload({bool full = false}) => FutureBuilder(
    future: weekly,
    builder: (context, s) {
      if (s.connectionState != ConnectionState.done) {
        return const LinearProgressIndicator();
      }
      if (s.hasError) {
        return retry(
          'weekly workload',
          () => setState(() => weekly = api.load(day)),
        );
      }
      final w = s.requireData;
      return Column(
        spacing: 14,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (full) ...[
            Text(
              '${shortDate(context, w.start)} – ${shortDate(context, w.end)}',
            ),
            breakdown(w),
          ] else ...[
            pace(w, open: () => go(_View.workload)),
            tip(w),
          ],
        ],
      );
    },
  );

  Widget agenda() => FutureBuilder(
    future: items,
    builder: (context, s) {
      if (s.connectionState != ConnectionState.done) {
        return const LinearProgressIndicator();
      }
      if (s.hasError) {
        return retry('activities', () => setState(() => items = api.list()));
      }
      final all = s.requireData;
      final pending = all.where((a) => !a.completed).toList();
      final visible = switch (view) {
        _View.calendar => all.where((a) => a.due == day),
        _View.tasks => all.where((a) => a.completed == completed),
        _ => pending.where((a) => monday(a.due) == monday(day)),
      };
      return Column(
        spacing: 12,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (view == _View.calendar) ...[
            AcademicCalendar(
              day: day,
              activities: all,
              select: (d) => setState(() => day = d),
            ),
            heading(
              MaterialLocalizations.of(context).formatFullDate(day),
              size: 21,
            ),
          ] else if (view == _View.tasks)
            Wrap(
              spacing: 10,
              children: [
                for (final done in [false, true])
                  ChoiceChip(
                    label: Text(
                      done
                          ? 'Completed (${all.length - pending.length})'
                          : 'Pending (${pending.length})',
                    ),
                    selected: completed == done,
                    onSelected: (_) => setState(() => completed = done),
                  ),
              ],
            )
          else
            heading('Pending this week', size: 21),
          if (visible.isEmpty) const Text('No activities here yet.'),
          for (final a in visible) row(a, compact: view == _View.home),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final child = view == _View.editor
        ? ActivityEditor(
            item: editing,
            day: day,
            cancel: back,
            save: (item) => mutate(() => api.save(item), saved: item),
            error: error,
          )
        : page([
            if (view == _View.home) ...[
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 8,
                children: [heading('Academic planner'), addButton()],
              ),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => go(_View.calendar),
                    icon: const Icon(Icons.calendar_month),
                    label: const Text('Calendar'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => go(_View.tasks),
                    icon: const Icon(Icons.checklist),
                    label: const Text('Tasks'),
                  ),
                  IconButton(
                    tooltip: 'Refresh',
                    onPressed: () => setState(refresh),
                    icon: const Icon(Icons.refresh),
                  ),
                  IconButton(
                    tooltip: 'Log out',
                    onPressed: () => widget.session.logout(),
                    icon: const Icon(Icons.logout),
                  ),
                ],
              ),
              weekPicker(),
              workload(),
            ] else if (view == _View.workload) ...[
              header('Weekly workload', add: false),
              weekPicker(),
              workload(full: true),
            ] else
              header(view == _View.tasks ? 'Tasks' : 'Calendar'),
            if (error != null) errorBox(error!),
            if (view != _View.workload) agenda(),
          ], key: ValueKey(view));
    return PopScope(
      canPop: view == _View.home && !busy,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !busy && view != _View.home) back();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (busy) ...[
            const ModalBarrier(dismissible: false, color: Color(0x88ffffff)),
            const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Saving activity',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
