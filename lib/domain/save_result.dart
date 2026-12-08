/// Результат сохранения формы — Dart sealed class.
/// Компилятор проверяет, что в `switch` обработаны все варианты.
sealed class SaveResult {
  const SaveResult();
}

final class SaveSuccess extends SaveResult {
  const SaveSuccess(this.habitId);
  final int habitId;
}

final class SaveFailure extends SaveResult {
  const SaveFailure(this.message);
  final String message;
}
