import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../di/providers.dart';
import '../../domain/quote.dart';

/// Цитаты: экран читает их из базы (работает без интернета),
/// а [refresh] подтягивает свежие данные из REST API в базу.
class QuotesNotifier extends StreamNotifier<List<Quote>> {
  @override
  Stream<List<Quote>> build() {
    final repository = ref.watch(quotesRepositoryProvider);
    // При первом открытии сразу пробуем обновить данные из сети.
    Future.microtask(_refreshSilently);
    return repository.watchQuotes();
  }

  Future<void> _refreshSilently() async {
    try {
      await refresh();
    } catch (_) {
      // Ошибка уже показана в состоянии экрана или кэш на месте.
    }
  }

  /// Если кэш пустой и сеть недоступна — экран переходит в состояние
  /// ошибки с кнопкой «Повторить». Если кэш есть — ошибка пробрасывается
  /// наверх, а экран продолжает показывать сохранённые цитаты.
  Future<void> refresh() async {
    final hadData = state.hasValue && state.requireValue.isNotEmpty;
    if (!hadData) state = const AsyncLoading();
    try {
      await ref.read(quotesRepositoryProvider).refresh();
    } catch (error, stackTrace) {
      if (!hadData) {
        state = AsyncError(error, stackTrace);
        return;
      }
      rethrow;
    }
  }
}

final quotesProvider = StreamNotifierProvider<QuotesNotifier, List<Quote>>(
  QuotesNotifier.new,
);
