import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/domain/awards.dart';

void main() {
  test('Award.earned: награды за лучшую серию', () {
    expect(Award.earned(0), isEmpty);
    expect(Award.earned(7), [Award.bronze, Award.silver]);
    expect(Award.earned(100), Award.values);
  });

  test('Award.next и Award.reachedAt', () {
    expect(Award.next(5), Award.silver);
    expect(Award.next(66), isNull);
    expect(Award.reachedAt(21), Award.gold);
    expect(Award.reachedAt(22), isNull);
  });
}
