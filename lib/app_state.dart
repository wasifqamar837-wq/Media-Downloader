import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'services.dart';

class AppState extends ChangeNotifier {
  ThemeMode themeMode = ThemeMode.system;
  bool urdu = false;
  String quality = 'best';
  String? customDir;
  String downloadDir = '';
  List<DownloadTask> tasks = [];
  bool ready = false;

  http.Client? _client;
  StreamSubscription<List<int>>? _sub;
  IOSink? _sink;
  DownloadTask? _active;
  bool _stopRequested = false;
  Completer<void>? _completer;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    themeMode = switch (prefs.getString('theme')) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    urdu = prefs.getBool('urdu') ?? false;
    quality = prefs.getString('quality') ?? 'best';
    customDir = prefs.getString('customDir');
    tasks = DownloadTask.decodeList(prefs.getString('tasks'));
    for (final t in tasks) {
      if (t.status == TaskStatus.downloading || t.status == TaskStatus.queued) {
        t.status = TaskStatus.paused; // restored after restart
      }
      final part = File(t.partPath);
      if (await part.exists()) t.receivedBytes = await part.length();
    }
    downloadDir = customDir ?? await _defaultDir();
    await _ensureFolders();
    ready = true;
    notifyListeners();
  }

  Future<String> _defaultDir() async {
    if (Platform.isAndroid) {
      final ext = await getExternalStorageDirectory();
      final base = ext ?? await getApplicationDocumentsDirectory();
      return p.join(base.path, 'MediaDownloader');
    }
    final docs = await getApplicationDocumentsDirectory();
    return p.join(docs.path, 'MediaDownloader');
  }

  Future<void> _ensureFolders() async {
    for (final f in ['Videos', 'Images', 'Audio', 'Other']) {
      await Directory(p.join(downloadDir, f)).create(recursive: true);
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme', themeMode.name);
    await prefs.setBool('urdu', urdu);
    await prefs.setString('quality', quality);
    if (customDir != null) await prefs.setString('customDir', customDir!);
    await prefs.setString('tasks', DownloadTask.encodeList(tasks));
  }

  Future<void> setTheme(ThemeMode m) async {
    themeMode = m;
    notifyListeners();
    await _save();
  }

  Future<void> setUrdu(bool v) async {
    urdu = v;
    notifyListeners();
    await _save();
  }

  Future<void> setQuality(String q) async {
    quality = q;
    notifyListeners();
    await _save();
  }

  Future<void> setCustomDir(String dir) async {
    customDir = dir;
    downloadDir = dir;
    await _ensureFolders();
    notifyListeners();
    await _save();
  }

  Future<String> uniquePath(String folder, String fileName) async {
    var candidate = p.join(downloadDir, folder, fileName);
    if (!await File(candidate).exists() &&
        !await File('$candidate.part').exists()) {
      return candidate;
    }
    final ext = p.extension(fileName);
    final stem = p.basenameWithoutExtension(fileName);
    for (var i = 1; ; i++) {
      candidate = p.join(downloadDir, folder, '$stem ($i)$ext');
      if (!await File(candidate).exists() &&
          !await File('$candidate.part').exists()) {
        return candidate;
      }
    }
  }

  Future<DownloadTask> enqueue(AnalyzeResult r) async {
    final folder = categoryFolder(r.fileName, r.contentType);
    final path = await uniquePath(folder, r.fileName);
    final task = DownloadTask(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      url: r.url,
      fileName: p.basename(path),
      savePath: path,
      totalBytes: r.sizeBytes,
    );
    tasks.insert(0, task);
    notifyListeners();
    await _save();
    unawaited(_pump());
    return task;
  }

  Future<void> _pump() async {
    if (_active != null) return;
    final next = tasks.where((t) => t.status == TaskStatus.queued).firstOrNull;
    if (next == null) return;
    await _run(next);
    unawaited(_pump());
  }

  Future<void> _run(DownloadTask task) async {
    _active = task;
    _stopRequested = false;
    task.status = TaskStatus.downloading;
    task.error = null;
    notifyListeners();
    final partFile = File(task.partPath);
    await partFile.parent.create(recursive: true);
    var existing = await partFile.exists() ? await partFile.length() : 0;
    task.receivedBytes = existing;
    final client = http.Client();
    _client = client;
    try {
      final req = http.Request('GET', Uri.parse(task.url))
        ..headers['User-Agent'] = 'MediaDownloader/1.0';
      if (existing > 0) req.headers['Range'] = 'bytes=$existing-';
      final resp = await client.send(req).timeout(const Duration(seconds: 30));
      if (resp.statusCode == 416 &&
          task.totalBytes > 0 &&
          existing >= task.totalBytes) {
        await _finish(task, partFile);
        return;
      }
      if (resp.statusCode >= 400) {
        throw HttpException('HTTP ${resp.statusCode}');
      }
      final append = existing > 0 && resp.statusCode == 206;
      if (!append) {
        existing = 0;
        task.receivedBytes = 0;
      }
      final len = resp.contentLength ?? 0;
      if (len > 0) task.totalBytes = append ? existing + len : len;
      _sink = partFile.openWrite(
        mode: append ? FileMode.append : FileMode.write,
      );
      final completer = Completer<void>();
      _completer = completer;
      var lastBytes = task.receivedBytes;
      var lastTime = DateTime.now();
      _sub = resp.stream.listen(
        (chunk) {
          _sink?.add(chunk);
          task.receivedBytes += chunk.length;
          final now = DateTime.now();
          final dt = now.difference(lastTime).inMilliseconds;
          if (dt >= 500) {
            task.speedBps = (task.receivedBytes - lastBytes) * 1000 / dt;
            lastBytes = task.receivedBytes;
            lastTime = now;
            notifyListeners();
          }
        },
        onDone: () => completer.complete(),
        onError: (Object e) => completer.completeError(e),
        cancelOnError: true,
      );
      await completer.future;
      await _sink?.flush();
      await _sink?.close();
      _sink = null;
      if (_stopRequested) return; // pause/cancel already set status
      await _finish(task, partFile);
    } catch (e) {
      await _sink?.flush();
      await _sink?.close();
      _sink = null;
      if (!_stopRequested) {
        task.status = TaskStatus.failed;
        task.error = e is SocketException
            ? 'Network error / نیٹ ورک خرابی'
            : e.toString();
        task.speedBps = 0;
        notifyListeners();
        await _save();
      }
    } finally {
      client.close();
      if (identical(_client, client)) _client = null;
      _sub = null;
      _active = null;
      notifyListeners();
    }
  }

  Future<void> _finish(DownloadTask task, File partFile) async {
    if (await File(task.savePath).exists()) {
      await File(task.savePath).delete();
    }
    await partFile.rename(task.savePath);
    task.receivedBytes = await File(task.savePath).length();
    if (task.totalBytes == 0) task.totalBytes = task.receivedBytes;
    task.status = TaskStatus.completed;
    task.finishedAt = DateTime.now();
    task.speedBps = 0;
    notifyListeners();
    await _save();
  }

  Future<void> _stopActive(TaskStatus status) async {
    final task = _active;
    if (task == null) return;
    _stopRequested = true;
    task.status = status;
    task.speedBps = 0;
    await _sub?.cancel();
    if (_completer != null && !_completer!.isCompleted) _completer!.complete();
    await _sink?.flush();
    await _sink?.close();
    _sink = null;
    _client?.close();
    final part = File(task.partPath);
    if (await part.exists()) task.receivedBytes = await part.length();
    notifyListeners();
    await _save();
  }

  Future<void> pause(DownloadTask t) async {
    if (identical(_active, t)) {
      await _stopActive(TaskStatus.paused);
    } else if (t.status == TaskStatus.queued) {
      t.status = TaskStatus.paused;
      notifyListeners();
      await _save();
    }
  }

  Future<void> resume(DownloadTask t) async {
    t.status = TaskStatus.queued;
    t.error = null;
    notifyListeners();
    await _save();
    unawaited(_pump());
  }

  Future<void> cancel(DownloadTask t) async {
    if (identical(_active, t)) {
      await _stopActive(TaskStatus.canceled);
    } else {
      t.status = TaskStatus.canceled;
      notifyListeners();
      await _save();
    }
  }

  Future<void> removeTask(DownloadTask t, {bool deleteFiles = false}) async {
    if (identical(_active, t)) await cancel(t);
    tasks.remove(t);
    if (deleteFiles) {
      for (final path in [t.savePath, t.partPath]) {
        final f = File(path);
        if (await f.exists()) await f.delete();
      }
    }
    notifyListeners();
    await _save();
  }

  Future<void> clearHistory() async {
    tasks.removeWhere(
      (t) =>
          t.status == TaskStatus.completed ||
          t.status == TaskStatus.failed ||
          t.status == TaskStatus.canceled,
    );
    notifyListeners();
    await _save();
  }

  Future<List<File>> libraryFiles() async {
    final out = <File>[];
    final root = Directory(downloadDir);
    if (!await root.exists()) return out;
    await for (final e in root.list(recursive: true)) {
      if (e is File && !e.path.endsWith('.part')) out.add(e);
    }
    out.sort((a, b) => b.path.compareTo(a.path));
    return out;
  }

  Future<int> downloadsSize() async {
    var total = 0;
    for (final f in await libraryFiles()) {
      total += await f.length();
    }
    return total;
  }
}
