import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/theme.dart';
import 'data.dart';
import 'shared.dart';

class Requests extends StatefulWidget {
  const Requests({
    super.key,
    required this.api,
    required this.categories,
    required this.drafts,
    required this.params,
  });
  final InclusionApi api;
  final List<Category> categories;
  final List<Draft> drafts;
  final Map<String, String> params;
  @override
  State<Requests> createState() => _RequestsState();
}

class _RequestsState extends State<Requests> {
  final message = TextEditingController();
  final scroll = ScrollController();
  late final barriers = widget.categories
      .expand((category) => category.barriers)
      .toList();
  late final drafts = List.of(widget.drafts);
  String? editing, barrier, alternative, status;
  bool busy = false, failed = false;

  List<Option> get alternatives => barriers
      .where((b) => b.id == barrier)
      .expand((b) => b.alternatives)
      .toList();

  @override
  void initState() {
    super.initState();
    final id = widget.params['barrier'];
    if (barriers.any((b) => b.id == id)) barrier = id;
    final option = widget.params['alternative'];
    if (alternatives.any((a) => a.id == option)) alternative = option;
  }

  @override
  void dispose() {
    message.dispose();
    scroll.dispose();
    super.dispose();
  }

  void reset() {
    editing = null;
    barrier = null;
    alternative = null;
    message.clear();
    status = null;
  }

  Future<void> run(Future<void> Function() task) async {
    if (busy) return;
    setState(() {
      busy = true;
      status = null;
      failed = false;
    });
    FocusScope.of(context).unfocus();
    try {
      await task();
    } catch (e) {
      if (!mounted) return;
      failed = true;
      status = e is ApiError
          ? e.message
          : 'Unable to update drafts. Please try again.';
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (scroll.hasClients) scroll.jumpTo(0);
      }
    }
  }

  Future<void> save() async {
    final text = message.text.trim();
    if (barrier == null ||
        alternative == null ||
        text.isEmpty ||
        text.runes.length > 2000) {
      setState(() {
        failed = true;
        status =
            'Choose a barrier and an alternative, then enter 1 to 2000 characters.';
      });
      scroll.jumpTo(0);
      return;
    }
    await run(() async {
      final result = await widget.api.save(
        editing,
        barrier!,
        alternative!,
        text,
      );
      if (!mounted) return;
      drafts.removeWhere((d) => d.id == result.id);
      drafts.insert(0, result);
      reset();
      status = 'Draft saved privately.';
    });
  }

  void edit(Draft draft) => run(() async {
    final current = await widget.api.draft(draft.id);
    if (!mounted) return;
    editing = current.id;
    barrier = current.barrier;
    alternative = current.alternative;
    message.text = current.message;
  });

  Future<void> remove(Draft draft) async {
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        titlePadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
        actionsPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        title: const Text('Delete draft?'),
        content: const Text('This private draft will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await run(() async {
      await widget.api.delete(draft.id);
      if (!mounted) return;
      drafts.removeWhere((d) => d.id == draft.id);
      if (editing == draft.id) reset();
      status = 'Draft deleted.';
    });
  }

  InputDecoration field(String label) => InputDecoration(
    labelText: label,
    fillColor: AppColors.background,
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.textTertiary),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.primary, width: 2),
    ),
  );

  Widget picker(
    String label,
    String? value,
    List<Option> options,
    ValueChanged<String?> change,
  ) => DropdownButtonFormField<String>(
    key: ValueKey((label, value, barrier)),
    initialValue: value,
    isExpanded: true,
    itemHeight: null,
    decoration: field(label),
    onChanged: busy || options.isEmpty ? null : change,
    items: [
      for (final item in options)
        DropdownMenuItem(
          value: item.id,
          child: Text(item.name, softWrap: true),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final names = {
      for (final b in barriers)
        for (final a in b.alternatives) a.id: a.name,
    };
    return SingleChildScrollView(
      controller: scroll,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          top(
            context,
            pill('Private drafts', icon: Icons.lock_outline),
            back: widget.params.containsKey('alternative')
                ? '/inclusion/recommendations'
                : '/inclusion',
          ),
          gap,
          heading(context, 'Support requests'),
          gap,
          const Text(
            'Edit your note privately. Nothing is sent automatically. Use sample data only.',
          ),
          gap,
          if (busy)
            const LinearProgressIndicator(
              semanticsLabel: 'Updating private drafts',
            ),
          if (status != null) ...[notice(status!, error: failed), gap],
          if (barriers.isEmpty)
            const Text('No barriers are available for a draft.')
          else
            panel([
              Text(
                editing == null ? 'Request composer' : 'Edit draft',
                style: theme.titleLarge,
              ),
              space,
              picker(
                'Barrier',
                barrier,
                barriers,
                (value) => setState(() {
                  barrier = value;
                  alternative = null;
                }),
              ),
              space,
              picker(
                'Alternative',
                alternative,
                alternatives,
                (value) => setState(() => alternative = value),
              ),
              space,
              TextField(
                controller: message,
                enabled: !busy,
                decoration: field('Your message'),
                minLines: 4,
                maxLines: 9,
                maxLength: 2000,
                autocorrect: false,
                enableSuggestions: false,
              ),
              gap,
              primary(
                editing == null ? 'Save draft' : 'Save changes',
                busy ? null : save,
              ),
              if (editing != null)
                TextButton(
                  onPressed: busy ? null : () => setState(reset),
                  child: const Text('Cancel editing'),
                ),
            ]),
          space,
          Row(
            children: [
              Expanded(child: heading(context, 'Saved drafts', small: true)),
              Text('${drafts.length} saved'),
            ],
          ),
          gap,
          if (drafts.isEmpty) const Text('No saved drafts yet.'),
          for (final draft in drafts) ...[
            panel([
              Text(
                names[draft.alternative] ?? 'Private draft',
                style: theme.titleMedium,
              ),
              Text(draft.message, maxLines: 2, overflow: TextOverflow.ellipsis),
              Wrap(
                alignment: WrapAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: busy ? null : () => edit(draft),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),
                  IconButton(
                    tooltip: 'Delete draft',
                    onPressed: busy ? null : () => remove(draft),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ]),
            gap,
          ],
        ],
      ),
    );
  }
}
