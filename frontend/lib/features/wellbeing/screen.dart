import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/theme.dart';
import '../identity/session.dart';
import 'answers.model.dart';
import 'questionnaire.dart';
import 'result.model.dart';
import 'shared.dart';
import 'history.dart';

enum _View { home, assessment, results, guidance, history }

class WellbeingScreen extends StatefulWidget {
  const WellbeingScreen({super.key, required this.session});
  final Session session;
  @override
  State<WellbeingScreen> createState() => _WellbeingState();
}

class _WellbeingState extends State<WellbeingScreen> {
  _View view = _View.home;
  bool busy = false;
  bool get demo => widget.session.email == null;
  String? error;
  List<Question> items = [];
  WellbeingResultData? receipt;
  late Future<List<Result>> recent = history(widget.session, 0, 2);

  void home() {
    setState(() {
      view = _View.home;
      receipt = null;
      error = null;
      recent = history(widget.session, 0, 2);
    });
  }

  void back() {
    if (view == _View.guidance) {
      setState(() => view = _View.results);
    } else {
      home();
    }
  }

  Future<void> run([Map<String, Object>? body]) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final data =
          await widget.session.request(
                body == null ? 'wellbeing/catalog' : 'wellbeing/assessments',
                method: body == null ? 'GET' : 'POST',
                body: body,
                requestTimeout: body == null
                    ? null
                    : const Duration(seconds: 60),
              )
              as Map<String, dynamic>;
      if (!mounted) return;
      if (body == null) {
        final questions = (data['items'] as List)
            .map((e) => Question(e))
            .toList();
        if (questions.length != 29 ||
            questions.map((e) => e.id).toSet().length != 29) {
          throw const FormatException();
        }
        items = questions;
        view = _View.assessment;
      } else {
        receipt = WellbeingResultData.fromApiResponse(data);
        view = _View.results;
      }
    } catch (e) {
      error = body == null
          ? 'Unable to load the questionnaire. Try again.'
          : e is ApiError && e.status == 422
          ? 'Check your responses.'
          : 'Could not confirm submission. Check history before submitting again.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = switch (view) {
      _View.home => homePage(),
      _View.assessment => WellbeingQuestionnaireScreen(
        items: items,
        submit: (a) => run({'answers': a}),
        close: home,
        error: error,
      ),
      _View.results => results(receipt!),
      _View.guidance => guidance(receipt!),
      _View.history => HistoryScreen(session: widget.session, back: home),
    };
    return PopScope(
      canPop: view == _View.home && !busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy && view != _View.home) back();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          KeyedSubtree(key: ValueKey(view), child: current),
          if (busy) ...[
            const ModalBarrier(dismissible: false, color: Color(0x99FFFFFF)),
            const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Loading check-in',
              ),
            ),
          ],
        ],
      ),
    );
  }

  void showHistory() => setState(() => view = _View.history);
  Widget homePage() => page([
    Row(
      children: [
        const Expanded(child: Text('Gentle reflection')),
        if (demo) const Chip(label: Text('Demo')),
        IconButton(
          tooltip: 'Log out',
          onPressed: () => widget.session.logout(),
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    heading('Your wellbeing space'),
    panel([
      const Icon(Icons.spa_outlined, color: AppColors.primary, size: 36),
      title('Take a calm pause'),
      const Text(
        'A private reflection with 29 questions. Use fictional answers only. This is not a diagnosis.',
      ),
      FilledButton(onPressed: () => run(), child: const Text('Start check-in')),
    ], color: AppColors.wellbeing),
    if (error != null) notice(error!),
    FutureBuilder(
      future: recent,
      builder: (context, s) {
        if (s.hasError) {
          return OutlinedButton(
            onPressed: home,
            child: const Text('Retry loading history'),
          );
        }
        if (!s.hasData) return const LinearProgressIndicator();
        final rows = s.data!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            if (rows.isNotEmpty) ...[
              heading('Latest snapshots', size: 22),
              Text(date(context, rows.first)),
              scores(rows.first),
            ],
            TextButton(
              onPressed: showHistory,
              child: Row(
                children: [
                  Expanded(child: heading('Assessment history', size: 21)),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
            if (rows.isEmpty)
              const Text(
                'No check-ins yet. Your first snapshot will appear here.',
              ),
            for (final row in rows)
              ListTile(
                tileColor: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                title: title(date(context, row)),
                subtitle: summary(row),
                trailing: const Icon(Icons.chevron_right),
                onTap: showHistory,
              ),
          ],
        );
      },
    ),
    if (demo)
      panel([
        title('Demo scenario shortcuts'),
        const Text(
          'Save a fictional check-in. Synthetic indicators may be sent to Gemini for suggestions.',
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton(
              onPressed: () => run({'demo_scenario': 'study_week'}),
              child: const Text('Study Week'),
            ),
            OutlinedButton(
              onPressed: () => run({'demo_scenario': 'exam_week'}),
              child: const Text('Exam Week'),
            ),
          ],
        ),
      ], color: AppColors.planner),
  ]);

  Widget top(String text) => Row(
    children: [
      BackButton(onPressed: back),
      Expanded(child: Text(text, textAlign: TextAlign.end)),
    ],
  );
  Widget done() => OutlinedButton(onPressed: home, child: const Text('Done'));
  Widget results(WellbeingResultData data) {
    final p = data.prediction;
    return page([
      top(date(context, data.result)),
      heading('Your check-in summary'),
      const Text(
        'A private snapshot for reflection. This is not a clinical diagnosis.',
      ),
      if (data.privateGuidance != null) privateNote(data.privateGuidance!),
      scores(data.result),
      panel([indicators(data.result)]),
      if (demo && p != null)
        panel([
          title('Experimental model output'),
          const Text('Demo only · XGBoost'),
          heading(
            '${(100 * p.class0Probability).toStringAsFixed(1)}% · ${p.level}',
            size: 23,
          ),
          const Text(
            'Class 0 probability. SHAP contributions show associations in class 0 log-odds, not causes or percentages.',
          ),
          if (p.factors == null || p.factors!.isEmpty)
            const Text('SHAP explanation unavailable.'),
          for (final f in p.factors ?? <Factor>[])
            panel([
              title(label(f.name)),
              Text(
                '${f.direction} · ${f.contribution > 0 ? "+" : ""}${f.contribution.toStringAsPrecision(4)}',
              ),
            ]),
        ], color: AppColors.planner)
      else if (demo)
        const Text('Experimental prediction unavailable.'),
      FilledButton(
        onPressed: () => setState(() => view = _View.guidance),
        child: const Text('Continue to guidance'),
      ),
      done(),
    ]);
  }

  Widget guidance(WellbeingResultData data) => page([
    top(
      data.report.source == ReportSource.gemini
          ? 'Gemini suggestions'
          : 'Local suggestions',
    ),
    heading('Personalized guidance'),
    const Text('Two optional study ideas. Take only what feels helpful today.'),
    for (final (i, suggestion) in data.report.suggestions.indexed)
      panel([
        Icon(
          i == 0 ? Icons.hourglass_empty : Icons.nightlight_outlined,
          color: AppColors.primary,
        ),
        title(suggestion),
      ], color: i == 0 ? AppColors.wellbeing : AppColors.surface),
    privateNote(
      data.privateGuidance ??
          'Only your indicators are saved in history. These suggestions are temporary.',
    ),
    FilledButton(onPressed: home, child: const Text('Done')),
  ]);
}
