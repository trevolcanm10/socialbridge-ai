import 'package:flutter/material.dart';
import 'data.dart';
import 'shared.dart';

class ActivityEditor extends StatefulWidget {
  const ActivityEditor({
    super.key,
    required this.item,
    required this.day,
    required this.cancel,
    required this.save,
    required this.error,
  });
  final Activity? item;
  final DateTime day;
  final VoidCallback cancel;
  final ValueChanged<Activity> save;
  final String? error;
  @override
  State<ActivityEditor> createState() => _EditorState();
}

class _EditorState extends State<ActivityEditor> {
  final form = GlobalKey<FormState>();
  late String title = widget.item?.title ?? '';
  late String kind = widget.item?.kind ?? kinds.first;
  late String priority = widget.item?.priority ?? 'medium';
  late DateTime day = widget.item?.due ?? widget.day;
  late bool completed = widget.item?.completed ?? false;
  late String duration = widget.item?.duration?.toString() ?? '';
  num? parse(String s) => num.tryParse(s.trim().replaceAll(',', '.'));
  Future<void> pick() async {
    final next = await showDatePicker(
      context: context,
      initialDate: day,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 26),
      currentDate: limaToday(),
      helpText: 'Due date',
    );
    if (mounted && next != null) setState(() => day = dateOnly(next));
  }

  void submit() {
    if (!form.currentState!.validate()) return;
    widget.save(
      Activity(
        id: widget.item?.id,
        title: title.trim(),
        kind: kind,
        due: day,
        priority: priority,
        duration: parse(duration),
        completed: completed,
      ),
    );
  }

  Widget dropdown(
    String label,
    List<String> choices,
    String value,
    ValueChanged<String> changed,
  ) => DropdownButtonFormField<String>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final choice in choices)
        DropdownMenuItem(value: choice, child: Text(capitalize(choice))),
    ],
    onChanged: (s) {
      if (s != null) changed(s);
    },
  );
  @override
  Widget build(BuildContext context) => page([
    Row(
      children: [
        CloseButton(onPressed: widget.cancel),
        const Expanded(child: Text('Academic planner')),
      ],
    ),
    heading(widget.item == null ? 'Activity details' : 'Edit activity'),
    const Text('Plan a study block or deadline at your own pace.'),
    Form(
      key: form,
      child: card([
        TextFormField(
          initialValue: title,
          maxLength: 160,
          decoration: const InputDecoration(labelText: 'Title'),
          onChanged: (s) => title = s,
          validator: (s) {
            final text = s?.trim() ?? '';
            if (text.isEmpty) return 'Enter a title.';
            if (text.runes.length > 160) return 'Use up to 160 characters.';
            return null;
          },
        ),
        dropdown('Activity type', kinds, kind, (s) => kind = s),
        OutlinedButton.icon(
          onPressed: pick,
          icon: const Icon(Icons.calendar_today_outlined),
          label: Text('Due date · ${shortDate(context, day)}'),
        ),
        dropdown('Priority', priorities, priority, (s) => priority = s),
        TextFormField(
          initialValue: duration,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Estimated duration',
            helperText: 'Optional · 0 to 168 hours',
          ),
          onChanged: (s) => duration = s,
          validator: (s) {
            if (s == null || s.trim().isEmpty) return null;
            final n = parse(s);
            return n != null && n.isFinite && n >= 0 && n <= 168
                ? null
                : 'Enter 0 to 168 hours.';
          },
        ),
        CheckboxListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          tileColor: gold,
          controlAffinity: ListTileControlAffinity.leading,
          value: completed,
          onChanged: (v) => setState(() => completed = v!),
          title: const Text('Mark as completed'),
        ),
        if (widget.error != null) errorBox(widget.error!),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: widget.cancel,
                child: const Text('Cancel'),
              ),
            ),
            Expanded(
              child: FilledButton(onPressed: submit, child: const Text('Save')),
            ),
          ],
        ),
      ]),
    ),
  ]);
}
