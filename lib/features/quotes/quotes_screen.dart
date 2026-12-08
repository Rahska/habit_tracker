import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/async_value_view.dart';
import '../../domain/quote.dart';
import 'quotes_notifier.dart';

/// Экран 4: мотивационные цитаты из REST API (dummyjson.com).
class QuotesScreen extends ConsumerStatefulWidget {
  const QuotesScreen({super.key});

  @override
  ConsumerState<QuotesScreen> createState() => _QuotesScreenState();
}

class _QuotesScreenState extends ConsumerState<QuotesScreen> {
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    // Вернулись в приложение — тихо обновляем цитаты.
    _lifecycleListener = AppLifecycleListener(onResume: _refresh);
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await ref.read(quotesProvider.notifier).refresh();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Нет сети — показаны сохранённые цитаты'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final quotes = ref.watch(quotesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Мотивация')),
      body: AsyncValueView<List<Quote>>(
        value: quotes,
        onRetry: _refresh,
        isEmpty: (list) => list.isEmpty,
        empty: EmptyView(
          icon: Icons.format_quote,
          message: 'Цитат пока нет',
          actionLabel: 'Загрузить',
          onAction: _refresh,
        ),
        data: (list) => RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (context, index) => _QuoteCard(quote: list[index]),
          ),
        ),
      ),
    );
  }
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.quote});

  final Quote quote;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.format_quote, color: scheme.primary),
            const SizedBox(height: 4),
            Text(quote.text, style: textTheme.bodyLarge),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '— ${quote.author}',
                style: textTheme.labelLarge?.copyWith(color: scheme.secondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
