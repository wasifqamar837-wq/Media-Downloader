import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'models.dart';

const platformHosts = [
  'youtube.com',
  'youtu.be',
  'music.youtube.com',
  'tiktok.com',
  'instagram.com',
  'facebook.com',
  'fb.watch',
  'twitter.com',
  'x.com',
  'vimeo.com',
  'dailymotion.com',
  'twitch.tv',
];

const mediaExtensions = {
  'mp4',
  'webm',
  'mov',
  'mkv',
  'avi',
  'm4v',
  'mp3',
  'm4a',
  'wav',
  'ogg',
  'flac',
  'aac',
  'jpg',
  'jpeg',
  'png',
  'webp',
  'gif',
  'bmp',
  'svg',
  'pdf',
  'zip',
};

bool isPlatformUrl(Uri uri) {
  final host = uri.host.toLowerCase();
  return platformHosts.any((h) => host == h || host.endsWith('.$h'));
}

String extensionOf(String name) {
  final i = name.lastIndexOf('.');
  return i < 0 ? '' : name.substring(i + 1).toLowerCase();
}

String categoryFolder(String fileName, String contentType) {
  final ext = extensionOf(fileName);
  if (contentType.startsWith('video/') ||
      ['mp4', 'webm', 'mov', 'mkv', 'avi', 'm4v'].contains(ext)) {
    return 'Videos';
  }
  if (contentType.startsWith('image/') ||
      ['jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp', 'svg'].contains(ext)) {
    return 'Images';
  }
  if (contentType.startsWith('audio/') ||
      ['mp3', 'm4a', 'wav', 'ogg', 'flac', 'aac'].contains(ext)) {
    return 'Audio';
  }
  return 'Other';
}

String sanitizeFileName(String name) {
  var n = Uri.decodeComponent(name)
      .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
      .trim();
  if (n.isEmpty || n == '.' || n == '..') n = 'download';
  if (n.length > 120) {
    final ext = extensionOf(n);
    n = ext.isEmpty ? n.substring(0, 120) : '${n.substring(0, 110)}.$ext';
  }
  return n;
}

String fileNameFrom(Uri uri, Map<String, String> headers) {
  final cd = headers['content-disposition'] ?? '';
  final star = RegExp(
    r"filename\*=UTF-8''([^;]+)",
    caseSensitive: false,
  ).firstMatch(cd);
  if (star != null) return sanitizeFileName(star.group(1)!);
  final plain = RegExp(
    r'filename="?([^";]+)"?',
    caseSensitive: false,
  ).firstMatch(cd);
  if (plain != null) return sanitizeFileName(plain.group(1)!);
  if (uri.pathSegments.isNotEmpty && uri.pathSegments.last.contains('.')) {
    return sanitizeFileName(uri.pathSegments.last);
  }
  return 'media_${DateTime.now().millisecondsSinceEpoch}';
}

Future<AnalyzeResult> analyzeUrl(String raw) async {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null ||
      !(uri.scheme == 'http' || uri.scheme == 'https') ||
      uri.host.isEmpty) {
    throw const FormatException('invalid-url');
  }
  if (isPlatformUrl(uri)) {
    return AnalyzeResult(
      url: raw.trim(),
      isPlatform: true,
      isDirectMedia: false,
      fileName: '',
      contentType: '',
      sizeBytes: 0,
      supportsRange: false,
    );
  }
  final client = http.Client();
  try {
    http.Response? head;
    try {
      head = await client
          .head(uri, headers: {'User-Agent': 'MediaDownloader/1.0'})
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      head = null;
    }
    Map<String, String> headers;
    int size = 0;
    bool range = false;
    if (head != null && head.statusCode >= 200 && head.statusCode < 400) {
      headers = head.headers;
      size = int.tryParse(headers['content-length'] ?? '') ?? 0;
      range = (headers['accept-ranges'] ?? '').contains('bytes');
    } else {
      // Fallback: 1-byte range GET.
      final req = http.Request('GET', uri)
        ..headers['Range'] = 'bytes=0-0'
        ..headers['User-Agent'] = 'MediaDownloader/1.0';
      final streamed = await client
          .send(req)
          .timeout(const Duration(seconds: 20));
      headers = streamed.headers;
      await streamed.stream.drain<void>();
      if (streamed.statusCode >= 400) {
        throw HttpException('HTTP ${streamed.statusCode}');
      }
      final cr = headers['content-range'] ?? '';
      final m = RegExp(r'/(\d+)$').firstMatch(cr);
      size = m != null
          ? int.parse(m.group(1)!)
          : int.tryParse(headers['content-length'] ?? '') ?? 0;
      range =
          streamed.statusCode == 206 ||
          (headers['accept-ranges'] ?? '').contains('bytes');
    }
    final type = (headers['content-type'] ?? '')
        .split(';')
        .first
        .trim()
        .toLowerCase();
    final name = fileNameFrom(uri, headers);
    final ext = extensionOf(name);
    final direct =
        type.startsWith('video/') ||
        type.startsWith('audio/') ||
        type.startsWith('image/') ||
        type == 'application/pdf' ||
        type == 'application/zip' ||
        type == 'application/octet-stream' ||
        mediaExtensions.contains(ext);
    return AnalyzeResult(
      url: raw.trim(),
      isPlatform: false,
      isDirectMedia: direct && type != 'text/html',
      fileName: name,
      contentType: type.isEmpty ? 'application/octet-stream' : type,
      sizeBytes: size,
      supportsRange: range,
    );
  } on SocketException {
    throw const HttpException('network');
  } on TimeoutException {
    throw const HttpException('timeout');
  } finally {
    client.close();
  }
}
