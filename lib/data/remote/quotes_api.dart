import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'quote_dto.dart';

part 'quotes_api.g.dart';

/// Retrofit-интерфейс к REST API. Код запроса генерирует retrofit_generator.
@RestApi(baseUrl: 'https://dummyjson.com')
abstract class QuotesApi {
  factory QuotesApi(Dio dio, {String? baseUrl}) = _QuotesApi;

  @GET('/quotes')
  Future<QuotesResponseDto> getQuotes(
    @Query('limit') int limit,
    @Query('skip') int skip,
  );
}

/// Настроенный Dio с таймаутами.
Dio createDio() => Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );
