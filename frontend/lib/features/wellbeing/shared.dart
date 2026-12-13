import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';
import 'answers.model.dart';
import 'result.model.dart';

Widget heading(String text, {double size = 29}) => Semantics(
  header: true,
  child: Text(
    text,
    style: TextStyle(
      fontFamily: 'DM Serif Display',
      height: 1.15,
      fontSize: size,
      color: AppColors.textPrimary,
    ),
  ),
);
Widget title(String text) => Text(
  text,
  style: const TextStyle(
    fontWeight: FontWeight.w600,
    fontSize: 16,
    color: AppColors.textPrimary,
  ),
);
Widget page(List<Widget> children, {Key? key}) => ListView(
  key: key,
  padding: const EdgeInsets.all(20),
  children: [
    for (final child in children)
      Padding(padding: const EdgeInsets.only(bottom: 16), child: child),
  ],
);
Widget panel(List<Widget> children, {Color color = AppColors.surface}) =>
    Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: const Color(0x0F242329)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        spacing: 12,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
Widget notice(String message) => Semantics(
  liveRegion: true,
  child: panel([Text(message)], color: AppColors.errorContainer),
);
Widget privateNote(String text) => panel([
  const Icon(Icons.lock_outline),
  title('Private note'),
  Text(text),
], color: AppColors.inclusion);
String date(BuildContext context, Result r) =>
    '${MaterialLocalizations.of(context).formatShortDate(r.createdAt)} · ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(r.createdAt))}';
Widget scores(Result r) {
  Widget score(String key, int max, String caption) => panel([
    title(label(key)),
    heading('${r.indicators[key]} / $max', size: 24),
    Text(caption),
  ], color: AppColors.wellbeing);
  final cards = [
    score('PHQ9', 27, 'Mood & energy'),
    score('GAD7', 21, 'Calm & tension'),
  ];
  return LayoutBuilder(
    builder: (context, c) =>
        c.maxWidth < 280 * MediaQuery.textScalerOf(context).scale(1)
        ? Column(spacing: 10, children: cards)
        : Row(
            spacing: 10,
            children: [for (final card in cards) Expanded(child: card)],
          ),
  );
}

Widget indicators(Result r, {bool all = false}) => ExpansionTile(
  tilePadding: EdgeInsets.zero,
  title: title(all ? 'View all 15 indicators' : 'Additional indicators'),
  children: [
    for (final e in r.indicators.entries)
      if (all || !{'PHQ9', 'GAD7'}.contains(e.key))
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(child: Text(label(e.key))),
              Text(e.value.toString()),
            ],
          ),
        ),
  ],
);
