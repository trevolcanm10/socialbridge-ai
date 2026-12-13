import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';
import '../identity/session.dart';
import 'result.model.dart';
import 'shared.dart';

Future<List<Result>> history(Session session, int offset, int limit) async {
  final rows =
      await session.request('wellbeing/history?limit=$limit&offset=$offset')
          as List;
  return rows.map((e) => Result.fromMap(e)).toList();
}

Widget summary(Result r) => Text(
  'PHQ-9   ${r.indicators["PHQ9"]} / 27       GAD-7   ${r.indicators["GAD7"]} / 21',
);

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.session, required this.back});
  final Session session;
  final VoidCallback back;
  @override
  State<HistoryScreen> createState() => _HistoryState();
}

class _HistoryState extends State<HistoryScreen> {
  final rows = <Result>[];
  bool loading = false, more = true, failed = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final next = await history(widget.session, rows.length, 21);
      if (!mounted) return;
      more = next.length > 20;
      rows.addAll(next.take(20));
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final recent = rows.take(5).toList().reversed.toList();
    return page([
      Align(
        alignment: Alignment.centerLeft,
        child: BackButton(onPressed: widget.back),
      ),
      heading('Wellbeing history'),
      const Text(
        'Your past check-ins, newest first. Only indicators are saved.',
      ),
      if (rows.length >= 2)
        panel([
          title('Score trends'),
          const Text('PHQ-9 (purple circles) · GAD-7 (green squares)'),
          Semantics(
            label:
                'Recent scores, oldest first. ${recent.map((r) => "${date(context, r)}, PHQ-9 ${r.indicators["PHQ9"]}, GAD-7 ${r.indicators["GAD7"]}").join(". ")}',
            child: CustomPaint(
              size: const Size(double.infinity, 110),
              painter: _Trend(recent),
            ),
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(date(context, recent.first)),
              Text(date(context, recent.last)),
            ],
          ),
        ]),
      heading('Past check-ins', size: 22),
      if (rows.isEmpty && !failed && !loading) const Text('No check-ins yet.'),
      for (final row in rows)
        panel([
          title(date(context, row)),
          summary(row),
          indicators(row, all: true),
        ]),
      if (loading)
        const LinearProgressIndicator()
      else if (failed)
        OutlinedButton(
          onPressed: load,
          child: const Text('Could not load history. Retry'),
        )
      else if (more)
        OutlinedButton(
          onPressed: load,
          child: const Text('Load older check-ins'),
        ),
    ]);
  }
}

class _Trend extends CustomPainter {
  _Trend(this.rows);
  final List<Result> rows;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..strokeWidth = 2;
    for (final key in ['PHQ9', 'GAD7']) {
      final phq = key == 'PHQ9';
      paint.color = phq ? AppColors.primary : const Color(0xff285541);
      Offset? last;
      for (final (i, r) in rows.indexed) {
        final point = Offset(
          8 + (size.width - 16) * i / (rows.length - 1),
          size.height -
              8 -
              (size.height - 16) * (r.indicators[key] as num) / 27,
        );
        if (last != null) canvas.drawLine(last, point, paint);
        if (phq) {
          canvas.drawCircle(point, 6, paint);
        } else {
          canvas.drawRect(
            Rect.fromCenter(center: point, width: 7, height: 7),
            paint,
          );
        }
        last = point;
      }
    }
  }

  @override
  bool shouldRepaint(_Trend old) => old.rows != rows;
}
