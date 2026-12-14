import '../identity/session.dart';

const kinds = ['assignment', 'project', 'exam', 'event', 'commitment'];
const priorities = ['low', 'medium', 'high'];
const levels = ['light', 'moderate', 'intense'];
String capitalize(String s) => s[0].toUpperCase() + s.substring(1);
String dayKey(DateTime day) => day.toIso8601String().split('T').first;
DateTime dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);
DateTime limaNow() => DateTime.now().toUtc().subtract(const Duration(hours: 5));
DateTime limaToday() => dateOnly(limaNow());
DateTime monday(DateTime d) => d.subtract(Duration(days: d.weekday - 1));
String hours(num n) =>
    '${n.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '')} hrs';

class Activity {
  const Activity({
    this.id,
    required this.title,
    required this.kind,
    required this.due,
    required this.priority,
    this.duration,
    required this.completed,
  });
  final String? id;
  final String title, kind, priority;
  final DateTime due;
  final num? duration;
  final bool completed;

  factory Activity.parse(Map<String, dynamic> json) => Activity(
    id: json['id'] as String,
    title: json['title'],
    kind: json['kind'],
    due: dateOnly(DateTime.parse(json['due_date'])),
    priority: json['priority'],
    duration: json['duration_hours'],
    completed: json['completed'],
  );

  Map<String, Object> body({bool? done}) => {
    'title': title,
    'kind': kind,
    'due_date': dayKey(due),
    'priority': priority,
    if (duration != null) 'duration_hours': duration!,
    'completed': done ?? completed,
  };
}

class Workload {
  Workload(Map<String, dynamic> data)
    : start = dateOnly(DateTime.parse(data['week_start'])),
      end = dateOnly(DateTime.parse(data['week_end'])),
      level = data['level'],
      source = data['source'],
      suggestion = data['suggestion'],
      completed = data['completed_count'],
      features = Map<String, num>.from(data['features']),
      probabilities = data['probabilities'] == null
          ? null
          : Map<String, num>.from(data['probabilities']);
  final DateTime start, end;
  final String level, source, suggestion;
  final int completed;
  final Map<String, num> features;
  final Map<String, num>? probabilities;
  bool get ml => source == 'logistic_regression';
}

class PlannerApi {
  const PlannerApi(this.session);
  final Session session;
  static const path = 'planner/activities';
  Future<List<Activity>> list() async {
    final items = <Activity>[];
    while (true) {
      final page =
          await session.request('$path?limit=100&offset=${items.length}')
              as List;
      items.addAll(page.map((e) => Activity.parse(e)));
      if (page.length < 100) return items;
    }
  }

  Future<Workload> load(DateTime day) async => Workload(
    await session.request(
          'planner/weekly-load?week_of=${dayKey(day)}',
          requestTimeout: const Duration(seconds: 30),
        )
        as Map<String, dynamic>,
  );
  Future<void> save(Activity item, {bool? done}) async {
    final id = item.id;
    // PUT restores the server's null duration when the optional field is omitted.
    await session.request(
      id == null ? path : '$path/$id',
      method: id == null ? 'POST' : 'PUT',
      body: item.body(done: done),
    );
  }

  Future<void> delete(Activity item) async {
    await session.request('$path/${item.id}', method: 'DELETE');
  }
}
