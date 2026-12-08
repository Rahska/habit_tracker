import 'package:drift/drift.dart';

import '../../domain/quote.dart';
import '../local/app_database.dart';
import '../remote/quotes_api.dart';

/// Локальное хранилище цитат (интерфейс — чтобы в тестах подставить фейк).
abstract interface class QuotesLocalSource {
  Stream<List<Quote>> watchAll();
  Future<void> upsertAll(List<Quote> quotes);
}

class DriftQuotesLocalSource implements QuotesLocalSource {
  DriftQuotesLocalSource(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Quote>> watchAll() {
    final query = _db.select(_db.cachedQuotes)
      ..orderBy([(q) => OrderingTerm.asc(q.id)]);
    return query.watch().map(
          (rows) => [
            for (final r in rows)
              Quote(id: r.id, text: r.quote, author: r.author),
          ],
        );
  }

  @override
  Future<void> upsertAll(List<Quote> quotes) {
    return _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.cachedQuotes, [
        for (final q in quotes)
          CachedQuotesCompanion.insert(
            id: Value(q.id),
            quote: q.text,
            author: q.author,
          ),
      ]);
    });
  }
}

/// Offline-first: UI читает ТОЛЬКО из базы, а [refresh] скачивает
/// свежие данные из API и записывает (upsert) их в базу.
abstract interface class QuotesRepository {
  Stream<List<Quote>> watchQuotes();
  Future<void> refresh();
}

class QuotesRepositoryImpl implements QuotesRepository {
  QuotesRepositoryImpl(this._api, this._local);

  final QuotesApi _api;
  final QuotesLocalSource _local;

  static const pageSize = 30;

  @override
  Stream<List<Quote>> watchQuotes() => _local.watchAll();

  @override
  Future<void> refresh() async {
    final response = await _api.getQuotes(pageSize, 0);
    final quotes = [
      for (final dto in response.quotes)
        Quote(id: dto.id, text: dto.quote, author: dto.author),
    ];
    await _local.upsertAll(quotes);
  }
}
