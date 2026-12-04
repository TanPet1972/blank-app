import 'package:flutter_test/flutter_test.dart';
import 'package:oiml_checker/models/oiml.dart';

void main() {
  group('getTne', () {
    test('500 g -> 15 g', () => expect(getTne(500), 15.0));
    test('200 g -> 9 g', () => expect(getTne(200), 9.0));
    test('1000 g -> 15 g', () => expect(getTne(1000), 15.0));
    test('1001 g -> 1.5%', () => expect(getTne(1001), closeTo(15.015, 0.001)));
    test('hors domaine -> null', () => expect(getTne(60000), null));
  });

  group('computeStats', () {
    test('lot conforme', () {
      final values =
          List.generate(50, (i) => 500.0 + (i % 5 - 2) * 2.0);
      final stats = computeStats(values, 500, 15);
      expect(stats.crit1Ok, isTrue);
      expect(stats.crit2Ok, isTrue);
      expect(stats.crit3Ok, isTrue);
      expect(stats.conformant, isTrue);
    });

    test('lot non conforme (moyenne basse)', () {
      final values = List.generate(10, (_) => 480.0);
      final stats = computeStats(values, 500, 15);
      expect(stats.crit1Ok, isFalse);
      expect(stats.conformant, isFalse);
    });
  });

  group('parseMeasurements', () {
    test('virgule', () {
      expect(parseMeasurements('1,2,3'), [1.0, 2.0, 3.0]);
    });
    test('saut de ligne', () {
      expect(parseMeasurements('1\n2\n3'), [1.0, 2.0, 3.0]);
    });
    test('invalide', () {
      expect(parseMeasurements('abc'), null);
    });
  });
}
