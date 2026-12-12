import 'package:flutter_test/flutter_test.dart';
import 'package:framesnap/core/util/formatters.dart';

void main() {
  group('formatTimecode', () {
    test('formats mm:ss.mmm', () {
      expect(formatTimecode(0), '00:00.000');
      expect(formatTimecode(1500), '00:01.500');
      expect(formatTimecode(61500), '01:01.500');
      expect(formatTimecode(3599999), '59:59.999');
    });

    test('adds hours beyond one hour', () {
      expect(formatTimecode(3600000), '01:00:00.000');
      expect(formatTimecode(3723504), '01:02:03.504');
    });

    test('clamps negatives', () {
      expect(formatTimecode(-5), '00:00.000');
    });
  });

  group('formatClock', () {
    test('formats m:ss', () {
      expect(formatClock(0), '0:00');
      expect(formatClock(47000), '0:47');
      expect(formatClock(3723000), '1:02:03');
    });
  });

  group('parseTimecode', () {
    test('parses all documented shapes', () {
      expect(parseTimecode('01:23.500'), 83500);
      expect(parseTimecode('1:02:03.004'), 3723004);
      expect(parseTimecode('23.5'), 23500);
      expect(parseTimecode('90'), 90000);
      expect(parseTimecode('02:30'), 150000);
      expect(parseTimecode(' 00:07 '), 7000);
    });

    test('rejects garbage', () {
      expect(parseTimecode(''), isNull);
      expect(parseTimecode('abc'), isNull);
      expect(parseTimecode('1:75'), isNull);
      expect(parseTimecode('1:2:3:4'), isNull);
      expect(parseTimecode('-10'), isNull);
    });

    test('round-trips with formatTimecode', () {
      for (final ms in [0, 999, 61001, 3723456]) {
        expect(parseTimecode(formatTimecode(ms)), ms);
      }
    });
  });

  group('parseTimecodeList', () {
    test('parses pasted lists and reports invalid entries', () {
      final invalid = <String>[];
      final result = parseTimecodeList(
        '00:01.000, 00:02.500\nbogus; 01:00',
        onInvalid: invalid.add,
      );
      expect(result, [1000, 2500, 60000]);
      expect(invalid, ['bogus']);
    });
  });

  group('formatBytes', () {
    test('formats units', () {
      expect(formatBytes(0), '0 B');
      expect(formatBytes(512), '512 B');
      expect(formatBytes(1536), contains('KB'));
      expect(formatBytes(5 * 1024 * 1024), contains('MB'));
      expect(formatBytes(-1), '0 B');
    });
  });

  group('formatShortDuration', () {
    test('under a second reads <1s', () {
      expect(formatShortDuration(0), '<1s');
      expect(formatShortDuration(999), '<1s');
      expect(formatShortDuration(65000), '1:05');
    });
  });
}
