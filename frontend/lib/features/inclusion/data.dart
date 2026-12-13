import '../identity/session.dart';

typedef Json = Map<String, dynamic>;

class Option {
  Option(Json json)
    : id = json['id'],
      name = json['name'],
      description = json['description'];
  final String id, name, description;
}

class Barrier extends Option {
  Barrier(super.json) : alternatives = items(json['alternatives'], Option.new);
  final List<Option> alternatives;
}

class Category {
  Category(Json json)
    : id = json['id'],
      name = json['name'],
      barriers = items(json['barriers'], Barrier.new);
  final String id, name;
  final List<Barrier> barriers;
}

class Draft {
  Draft(Json json)
    : id = json['id'],
      barrier = json['barrier_id'],
      alternative = json['alternative_id'],
      message = json['message'];
  final String id, barrier, alternative, message;
}

List<T> items<T>(Object? data, T Function(Json) parse) =>
    (data as List).cast<Json>().map(parse).toList();

class InclusionApi {
  InclusionApi(this.session);
  final Session session;

  Future<List<Category>> catalog() async =>
      items(await session.request('inclusion/barriers'), Category.new);
  Future<Set<String>> selection() async {
    final result = await session.request('inclusion/selection') as Json;
    return (result['barrier_ids'] as List).cast<String>().toSet();
  }

  Future<void> select(Set<String> ids) async {
    await session.request(
      'inclusion/selection',
      method: 'PUT',
      body: {'barrier_ids': ids.toList()},
    );
  }

  Future<List<Barrier>> recommendations() async =>
      items(await session.request('inclusion/recommendations'), Barrier.new);
  Future<List<Draft>> drafts() async =>
      items(await session.request('inclusion/requests'), Draft.new);
  Future<Draft> draft(String id) async => Draft(
    await session.request('inclusion/requests/${Uri.encodeComponent(id)}')
        as Json,
  );
  Future<Draft> save(
    String? id,
    String barrier,
    String alternative,
    String message,
  ) async {
    final result = await session.request(
      id == null
          ? 'inclusion/requests'
          : 'inclusion/requests/${Uri.encodeComponent(id)}',
      method: id == null ? 'POST' : 'PATCH',
      body: {
        'barrier_id': barrier,
        'alternative_id': alternative,
        'message': message,
      },
    );
    return Draft(result as Json);
  }

  Future<void> delete(String id) async {
    await session.request(
      'inclusion/requests/${Uri.encodeComponent(id)}',
      method: 'DELETE',
    );
  }
}
