import 'package:flutter_test/flutter_test.dart';
import 'package:framesnap/core/util/naming.dart';

void main() {
  group('applyNameTemplate', () {
    test('renders name/index/time with default padding', () {
      expect(
        applyNameTemplate(
          '{name}_{index}_{time}',
          sourceBaseName: 'holiday.mp4',
          index: 3,
          total: 42,
          timestampMs: 62500,
          extension: 'JPG',
        ),
        'holiday_03_01m02s500ms.jpg',
      );
    });

    test('pads index to total width', () {
      expect(
        applyNameTemplate(
          '{name}_{index}',
          sourceBaseName: 'clip.mov',
          index: 7,
          total: 500,
          timestampMs: 0,
          extension: 'png',
        ),
        'clip_007.png',
      );
    });

    test('honours explicit width and {ext}', () {
      expect(
        applyNameTemplate(
          '{index:4}_{ext}',
          sourceBaseName: 'x.mp4',
          index: 12,
          total: 99,
          timestampMs: 0,
          extension: 'webp',
        ),
        '0012_webp',
      );
    });

    test('keeps non-Latin names, strips illegal characters', () {
      final arabic = applyNameTemplate(
        '{name}_{index}',
        sourceBaseName: 'رحلة/الصيف:2024*.mp4',
        index: 1,
        total: 5,
        timestampMs: 0,
        extension: 'jpg',
      );
      expect(arabic, contains('الصيف'));
      expect(arabic, isNot(contains('/')));
      expect(arabic, isNot(contains(':')));
      expect(arabic, isNot(contains('*')));
    });

    test('falls back to "video" for empty names', () {
      expect(
        applyNameTemplate(
          '{name}_{index}',
          sourceBaseName: '...',
          index: 1,
          total: 1,
          timestampMs: 0,
          extension: 'jpg',
        ),
        'video_01.jpg',
      );
    });

    test('truncates very long names', () {
      final long = 'a' * 300;
      final rendered = applyNameTemplate(
        '{name}_{index}',
        sourceBaseName: '$long.mp4',
        index: 1,
        total: 1,
        timestampMs: 0,
        extension: 'jpg',
      );
      expect(rendered.runes.length, lessThanOrEqualTo(180));
      expect(rendered, endsWith('.jpg'));
    });
  });

  group('formatFileTime', () {
    test('formats filename-safe timecode', () {
      expect(formatFileTime(62500), '01m02s500ms');
      expect(formatFileTime(3723004), '01h02m03s004ms');
      expect(formatFileTime(0), '00m00s000ms');
    });
  });

  group('sanitizeBaseName', () {
    test('strips directories and extension', () {
      expect(sanitizeBaseName('/tmp/dir/My Clip.MP4'), 'My Clip');
      expect(sanitizeBaseName(r'C:\videos\a:b.mp4'), 'a_b');
    });
  });
}
