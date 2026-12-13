class Question {
  Question(Map<String, dynamic> item)
    : id = item['id'],
      name = item['name'],
      description = item['description'],
      min = item['range']['min'],
      max = item['range']['max'],
      decimal = item['type'] == 'number',
      guidance = item['private_guidance'];
  final String id, name, description;
  final String? guidance;
  final int min, max;
  final bool decimal;
  String get group => id.startsWith('phq')
      ? 'PHQ-9'
      : id.startsWith('gad')
      ? 'GAD-7'
      : 'Daily life';
}

class Answers {
  final _values = <String, num>{};
  num? get(String id) => _values[id];
  void set(Question q, num? value) {
    if (value == null ||
        !value.isFinite ||
        value < q.min ||
        value > q.max ||
        (!q.decimal && value is! int)) {
      _values.remove(q.id);
    } else {
      _values[q.id] = value;
    }
  }

  Map<String, num> toJson() => Map.of(_values);
}

String label(String name) => switch (name) {
  'PHQ9' => 'PHQ-9',
  'GAD7' => 'GAD-7',
  _ => name.replaceAllMapped(
    RegExp(r'([a-z])([A-Z])'),
    (m) => '${m[1]} ${m[2]}',
  ),
};
