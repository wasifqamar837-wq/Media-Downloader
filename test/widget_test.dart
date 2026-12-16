import 'package:flutter_test/flutter_test.dart';
import 'package:media_downloader/models.dart';
import 'package:media_downloader/services.dart';

void main() {
  test('platform URLs are detected and not treated as direct files', () {
    expect(
      isPlatformUrl(Uri.parse('https://www.youtube.com/watch?v=abc')),
      isTrue,
    );
    expect(isPlatformUrl(Uri.parse('https://example.com/video.mp4')), isFalse);
  });
  test('category folders', () {
    expect(categoryFolder('a.mp4', 'video/mp4'), 'Videos');
    expect(categoryFolder('a.jpg', 'image/jpeg'), 'Images');
    expect(categoryFolder('a.mp3', 'audio/mpeg'), 'Audio');
  });
  test('formatBytes', () {
    expect(formatBytes(1536), '1.5 KB');
  });
}
