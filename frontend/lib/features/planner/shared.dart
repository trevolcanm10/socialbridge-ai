import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';
import 'data.dart';

const gold = AppColors.planner;
const purple = AppColors.primary;

Widget heading(String text, {double size = 25}) => Semantics(
  header: true,
  child: Text(
    text,
    style: TextStyle(
      fontFamily: 'DM Serif Display',
      fontSize: size,
      height: 1.15,
      color: AppColors.textPrimary,
    ),
  ),
);
Widget strong(String text) => Text(
  text,
  style: const TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  ),
);
Widget card(
  List<Widget> children, {
  Color color = Colors.white,
  VoidCallback? tap,
}) => Material(
  color: color,
  borderRadius: BorderRadius.circular(22),
  clipBehavior: Clip.antiAlias,
  child: InkWell(
    onTap: tap,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: children,
      ),
    ),
  ),
);
Widget badge(String text, [Color color = gold]) => Container(
  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 9),
  decoration: BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(20),
  ),
  child: Text(
    text,
    style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
  ),
);
Widget page(List<Widget> children, {Key? key}) => SingleChildScrollView(
  key: key,
  padding: const EdgeInsets.all(18),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: children,
  ),
);
Widget errorBox(String error) => Semantics(
  liveRegion: true,
  child: card([Text(error)], color: AppColors.errorContainer),
);
String shortDate(BuildContext context, DateTime day) =>
    MaterialLocalizations.of(context).formatShortDate(day);

Widget stats(Map<String, String> fields) => LayoutBuilder(
  builder: (context, box) {
    final two = box.maxWidth >= 260 * MediaQuery.textScalerOf(context).scale(1);
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final field in fields.entries)
          SizedBox(
            width: two ? (box.maxWidth - 10) / 2 : box.maxWidth,
            child: card([Text(field.key), heading(field.value, size: 20)]),
          ),
      ],
    );
  },
);

Widget pace(Workload w, {VoidCallback? open}) => card(
  [
    Row(
      children: [
        Expanded(
          child: Text(open == null ? 'Estimated pace' : 'Weekly workload'),
        ),
        Icon(open == null ? Icons.balance : Icons.chevron_right),
      ],
    ),
    heading('${capitalize(w.level)} pace', size: 23),
    Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final level in levels)
          Semantics(
            selected: level == w.level,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: level == w.level ? purple : Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Text(
                capitalize(level),
                style: TextStyle(
                  color: level == w.level
                      ? Colors.white
                      : AppColors.textPrimary,
                ),
              ),
            ),
          ),
      ],
    ),
    if (open != null)
      stats({
        'Planned hours': hours(w.features['horas_totales']!),
        'Completed':
            '${w.completed} of ${w.completed + w.features["num_actividades"]!}',
      }),
    Text(w.ml ? 'ML estimate' : 'Hours-based estimate · Model unavailable'),
  ],
  color: gold,
  tap: open,
);

Widget tip(Workload w) => card([
  Row(
    children: [
      const CircleAvatar(
        backgroundColor: Colors.white,
        child: Icon(Icons.lightbulb_outline, color: purple),
      ),
      const SizedBox(width: 10),
      Expanded(child: strong('Weekly suggestion')),
    ],
  ),
  Text(w.suggestion),
], color: gold);

Widget breakdown(Workload w) {
  final f = w.features;
  final probabilities = w.probabilities;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      pace(w),
      heading('Week breakdown', size: 22),
      stats({
        'Planned hours': hours(f['horas_totales']!),
        'Pending activities': '${f["num_actividades"]}',
        'Exams': '${f["num_examenes"]}',
        'Assignments & projects': '${f["num_entregas"]}',
        'Urgent activities': '${f["num_urgentes_48h"]}',
        'High priority': '${f["num_prioridad_alta"]}',
        'Active days': '${f["dias_con_actividades"]} of 7',
        'Max daily hours': hours(f['max_horas_dia']!),
        '3-day concentration':
            '${(100 * f["concentracion_3dias"]!).toStringAsFixed(1)}%',
        'Without duration': '${f["num_sin_duracion"]}',
      }),
      if (w.ml && probabilities != null)
        card([
          strong('Model probabilities'),
          for (final level in levels) ...[
            Text(
              '${capitalize(level)} · ${(100 * probabilities[level]!).toStringAsFixed(1)}%',
            ),
            LinearProgressIndicator(
              value: probabilities[level]!.toDouble(),
              semanticsLabel: capitalize(level),
              borderRadius: BorderRadius.circular(5),
              minHeight: 7,
            ),
          ],
        ]),
      tip(w),
    ],
  );
}
