import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/domain/flower.dart';

void main() {
  test('bloomProgress: цветок раскрывается с каждой привычкой', () {
    expect(bloomProgress(0, 4), 0);
    expect(bloomProgress(1, 4), 0.25);
    expect(bloomProgress(4, 4), 1);
    expect(bloomProgress(0, 0), 0);
  });

  test('FlowerKind.byName и подпись под цветком', () {
    expect(FlowerKind.byName('tulip'), FlowerKind.tulip);
    expect(FlowerKind.byName(null), FlowerKind.chamomile);
    expect(bloomMessage(0, 3), 'Бутон ждёт первую привычку');
    expect(bloomMessage(3, 3), contains('раскрылся'));
  });
}
