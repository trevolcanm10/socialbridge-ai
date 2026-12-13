import 'package:flutter/material.dart';
import 'data.dart';
import 'shared.dart';

class AcademicCalendar extends StatelessWidget {
  const AcademicCalendar({
    super.key,
    required this.day,
    required this.activities,
    required this.select,
  });
  final DateTime day;
  final List<Activity> activities;
  final ValueChanged<DateTime> select;
  @override
  Widget build(BuildContext context) {
    final labels = MaterialLocalizations.of(context);
    final first = DateTime.utc(day.year, day.month);
    final start = first.weekday % 7;
    final days = DateTime.utc(day.year, day.month + 1, 0).day;
    final marked = activities.map((a) => a.due).toSet();
    final big = MediaQuery.textScalerOf(context).scale(14) > 19;
    Widget cell(int i) {
      if (i < 1 || i > days) return const SizedBox.shrink();
      final d = DateTime.utc(day.year, day.month, i);
      final selected = day == d;
      final hasItems = marked.contains(d);
      return Semantics(
        selected: selected,
        button: true,
        label:
            '${labels.formatFullDate(d)}${hasItems ? ", has activities" : ""}',
        child: Material(
          color: selected
              ? purple
              : hasItems
              ? gold
              : Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: d.isAfter(DateTime.utc(9999, 12, 26))
                ? null
                : () => select(d),
            child: ExcludeSemantics(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$i',
                    style: TextStyle(
                      color: selected ? Colors.white : Colors.black87,
                    ),
                  ),
                  if (hasItems)
                    Icon(
                      Icons.circle,
                      size: 6,
                      color: selected ? Colors.white : purple,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return card([
      Row(
        children: [
          IconButton(
            tooltip: 'Previous month',
            onPressed: first.year == 1 && first.month == 1
                ? null
                : () => select(DateTime.utc(day.year, day.month - 1)),
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(child: Center(child: strong(labels.formatMonthYear(day)))),
          IconButton(
            tooltip: 'Next month',
            onPressed: first.year == 9999 && first.month == 12
                ? null
                : () => select(DateTime.utc(day.year, day.month + 1)),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
      LayoutBuilder(
        builder: (context, c) {
          final width = c.maxWidth / 7;
          return Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              TableRow(
                children: [
                  for (final name in const [
                    'Sun',
                    'Mon',
                    'Tue',
                    'Wed',
                    'Thu',
                    'Fri',
                    'Sat',
                  ])
                    Center(
                      child: Text(
                        big || width < 38 ? name[0] : name,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),
              for (int row = 0; row < start + days; row += 7)
                TableRow(
                  children: [
                    for (int col = 0; col < 7; col++)
                      SizedBox(
                        height: MediaQuery.textScalerOf(context).scale(18) + 28,
                        child: cell(row + col - start + 1),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
      Wrap(
        spacing: 10,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          badge('Selected', const Color(0xffeae4fc)),
          badge('• Has activities'),
          TextButton(
            onPressed: () => select(limaToday()),
            child: const Text('Today'),
          ),
        ],
      ),
    ]);
  }
}
