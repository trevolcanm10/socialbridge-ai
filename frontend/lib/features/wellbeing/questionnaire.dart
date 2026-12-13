import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';
import 'answers.model.dart';
import 'shared.dart';

class WellbeingQuestionnaireScreen extends StatefulWidget {
  const WellbeingQuestionnaireScreen({
    super.key,
    required this.items,
    required this.submit,
    required this.close,
    required this.error,
  });
  final List<Question> items;
  final ValueChanged<Map<String, num>> submit;
  final VoidCallback close;
  final String? error;
  @override
  State<WellbeingQuestionnaireScreen> createState() => _QuestionnaireState();
}

class _QuestionnaireState extends State<WellbeingQuestionnaireScreen> {
  final answers = Answers();
  int index = 0;
  static const frequencies = [
    'Not at all',
    'Several days',
    'More than half the days',
    'Nearly every day',
  ];
  @override
  Widget build(BuildContext context) {
    final q = widget.items[index];
    final value = answers.get(q.id);
    final groups = widget.items.map((e) => e.group).toSet().toList();
    final section = widget.items.where((e) => e.group == q.group).toList();
    final position = section.indexOf(q) + 1;
    final last = index == widget.items.length - 1;
    void select(num? n) => setState(() => answers.set(q, n));
    return page([
      Row(
        children: [
          IconButton(
            tooltip: 'Close check-in',
            onPressed: widget.close,
            icon: const Icon(Icons.close),
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                'Step ${groups.indexOf(q.group) + 1} of ${groups.length} · ${q.group}\nQuestion $position of ${section.length}',
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const CircleAvatar(
            backgroundColor: AppColors.inclusion,
            child: Icon(Icons.shield_outlined),
          ),
        ],
      ),
      Row(
        children: [
          for (final group in groups)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: LinearProgressIndicator(
                  value: group == q.group
                      ? position / section.length
                      : groups.indexOf(group) < groups.indexOf(q.group)
                      ? 1
                      : 0,
                  backgroundColor: AppColors.wellbeing,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
        ],
      ),
      panel([
        if (q.group != 'Daily life')
          const Text(
            'Over the last 2 weeks, how often have you been bothered by:',
          ),
        heading(label(q.name), size: 23),
        if (q.group == 'Daily life')
          Text('${q.description} Range: ${q.min}–${q.max}.'),
        if (q.decimal)
          TextFormField(
            initialValue: value?.toString(),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: q.name,
              border: const OutlineInputBorder(),
              helperText: 'Decimals allowed',
            ),
            onChanged: (s) => select(double.tryParse(s.replaceAll(',', '.'))),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (_) => answers.get(q.id) == null
                ? 'Enter a number from ${q.min} to ${q.max}.'
                : null,
          )
        else if (q.group == 'Daily life')
          Wrap(
            spacing: 8,
            children: [
              for (int n = q.min; n <= q.max; n++)
                ChoiceChip(
                  label: Text('$n'),
                  selected: value == n,
                  onSelected: (_) => select(n),
                ),
            ],
          )
        else
          for (int n = q.min; n <= q.max; n++)
            Semantics(
              selected: value == n,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: value == n
                      ? AppColors.wellbeing
                      : AppColors.background,
                  foregroundColor: AppColors.textPrimary,
                ),
                onPressed: () => select(n),
                child: Row(
                  children: [
                    Expanded(child: Text(frequencies[n])),
                    Icon(
                      value == n
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
      ]),
      if (q.guidance != null && (value ?? 0) > 0) privateNote(q.guidance!),
      if (widget.error != null) notice(widget.error!),
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: index == 0
                  ? widget.close
                  : () => setState(() => index--),
              child: const Text('Back'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: value == null
                  ? null
                  : () {
                      if (last) {
                        widget.submit(answers.toJson());
                      } else {
                        setState(() => index++);
                      }
                    },
              child: Text(last ? 'Submit' : 'Continue'),
            ),
          ),
        ],
      ),
      const Text(
        'Private self-reflection · Non-diagnostic',
        textAlign: TextAlign.center,
      ),
    ], key: ValueKey(q.id));
  }
}
