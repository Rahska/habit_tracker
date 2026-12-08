import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/data/remote/quote_dto.dart';
import 'package:habit_tracker/data/repositories/quotes_repository.dart';
import 'package:habit_tracker/domain/quote.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fakes.dart';

void main() {
  late MockQuotesApi api;
  late FakeQuotesLocalSource local;
  late QuotesRepositoryImpl repository;

  setUp(() {
    api = MockQuotesApi();
    local = FakeQuotesLocalSource();
    repository = QuotesRepositoryImpl(api, local);
  });

  test('refresh скачивает цитаты из API и сохраняет их в базу', () async {
    when(() => api.getQuotes(any(), any())).thenAnswer(
      (_) async => const QuotesResponseDto(
        quotes: [QuoteDto(id: 1, quote: 'Just do it', author: 'Nike')],
        total: 1,
        skip: 0,
        limit: 30,
      ),
    );

    await repository.refresh();

    expect(local.stored, [
      const Quote(id: 1, text: 'Just do it', author: 'Nike'),
    ]);
    expect(await repository.watchQuotes().first, hasLength(1));
  });

  test('при ошибке сети кэш в базе не меняется, ошибка пробрасывается',
      () async {
    local.stored.add(const Quote(id: 7, text: 'Old', author: 'Cache'));
    when(() => api.getQuotes(any(), any())).thenThrow(
      DioException(requestOptions: RequestOptions(path: '/quotes')),
    );

    await expectLater(repository.refresh(), throwsA(isA<DioException>()));
    expect(local.stored.single.id, 7);
  });
}
