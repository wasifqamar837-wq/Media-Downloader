import 'dart:convert';

enum TaskStatus { queued, downloading, paused, completed, failed, canceled }

class DownloadTask {
  final String id;
  final String url;
  String fileName;
  String savePath; // final path
  int totalBytes;
  int receivedBytes;
  TaskStatus status;
  String? error;
  double speedBps;
  DateTime createdAt;
  DateTime? finishedAt;

  DownloadTask({
    required this.id,
    required this.url,
    required this.fileName,
    required this.savePath,
    this.totalBytes = 0,
    this.receivedBytes = 0,
    this.status = TaskStatus.queued,
    this.error,
    this.speedBps = 0,
    DateTime? createdAt,
    this.finishedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  double get progress =>
      totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0, 1).toDouble() : 0;
  Duration? get eta {
    if (speedBps <= 0 || totalBytes <= receivedBytes) return null;
    return Duration(seconds: ((totalBytes - receivedBytes) / speedBps).round());
  }

  String get partPath => '$savePath.part';

  Map<String, dynamic> toJson() => {
    'id': id,
    'url': url,
    'fileName': fileName,
    'savePath': savePath,
    'totalBytes': totalBytes,
    'receivedBytes': receivedBytes,
    'status': status.name,
    'error': error,
    'createdAt': createdAt.toIso8601String(),
    'finishedAt': finishedAt?.toIso8601String(),
  };

  factory DownloadTask.fromJson(Map<String, dynamic> j) => DownloadTask(
    id: j['id'] as String,
    url: j['url'] as String,
    fileName: j['fileName'] as String,
    savePath: j['savePath'] as String,
    totalBytes: (j['totalBytes'] as num?)?.toInt() ?? 0,
    receivedBytes: (j['receivedBytes'] as num?)?.toInt() ?? 0,
    status: TaskStatus.values.firstWhere(
      (e) => e.name == j['status'],
      orElse: () => TaskStatus.paused,
    ),
    error: j['error'] as String?,
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? ''),
    finishedAt: DateTime.tryParse(j['finishedAt'] as String? ?? ''),
  );

  static String encodeList(List<DownloadTask> tasks) =>
      jsonEncode(tasks.map((e) => e.toJson()).toList());
  static List<DownloadTask> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => DownloadTask.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }
}

class AnalyzeResult {
  final String url;
  final bool isPlatform;
  final bool isDirectMedia;
  final String fileName;
  final String contentType;
  final int sizeBytes;
  final bool supportsRange;
  const AnalyzeResult({
    required this.url,
    required this.isPlatform,
    required this.isDirectMedia,
    required this.fileName,
    required this.contentType,
    required this.sizeBytes,
    required this.supportsRange,
  });
  bool get isImage => contentType.startsWith('image/');
}

String formatBytes(num bytes) {
  if (bytes <= 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var v = bytes.toDouble();
  var i = 0;
  while (v >= 1024 && i < units.length - 1) {
    v /= 1024;
    i++;
  }
  return '${v.toStringAsFixed(v >= 100 ? 0 : 1)} ${units[i]}';
}

String formatDuration(Duration? d) {
  if (d == null) return '—';
  if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes % 60}m';
  if (d.inMinutes > 0) return '${d.inMinutes}m ${d.inSeconds % 60}s';
  return '${d.inSeconds}s';
}
