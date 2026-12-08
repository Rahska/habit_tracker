import 'package:dio/dio.dart';

/// Превращает техническую ошибку в понятный текст для пользователя.
String describeError(Object error) {
  if (error is DioException) {
    return 'Не удалось связаться с сервером. Проверь подключение к интернету.';
  }
  return 'Произошла ошибка: $error';
}
