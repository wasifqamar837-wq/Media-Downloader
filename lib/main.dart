import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';

import 'app_state.dart';
import 'l10n.dart';
import 'models.dart';
import 'services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MediaDownloaderApp());
}

class MediaDownloaderApp extends StatefulWidget {
  const MediaDownloaderApp({super.key});
  @override
  State<MediaDownloaderApp> createState() => _MediaDownloaderAppState();
}

class _MediaDownloaderAppState extends State<MediaDownloaderApp> {
  final state = AppState();
  @override
  void initState() {
    super.initState();
    state.init();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        const seed = Color(0xFF6C4CF1);
        return MaterialApp(
          title: 'Media Downloader',
          debugShowCheckedModeBanner: false,
          locale: state.urdu ? const Locale('ur') : const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('ur')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          themeMode: state.themeMode,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(seedColor: seed),
            cardTheme: const CardThemeData(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(20)),
              ),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: seed,
              brightness: Brightness.dark,
            ),
            cardTheme: const CardThemeData(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(20)),
              ),
            ),
          ),
          home: state.ready
              ? Shell(state: state)
              : const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                ),
        );
      },
    );
  }
}

class Shell extends StatefulWidget {
  final AppState state;
  const Shell({super.key, required this.state});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int index = 0;
  @override
  Widget build(BuildContext context) {
    final s = S(widget.state.urdu);
    final pages = [
      HomePage(
        state: widget.state,
        goDownloads: () => setState(() => index = 1),
      ),
      DownloadsPage(state: widget.state),
      LibraryPage(state: widget.state),
      SettingsPage(state: widget.state),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final destinations = [
      (Icons.home_rounded, s.home),
      (Icons.download_rounded, s.downloads),
      (Icons.folder_rounded, s.library),
      (Icons.settings_rounded, s.settings),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.cloud_download_rounded),
            const SizedBox(width: 10),
            Text(
              s.appName,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: s.theme,
            icon: Icon(
              widget.state.themeMode == ThemeMode.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
            onPressed: () => widget.state.setTheme(
              widget.state.themeMode == ThemeMode.dark
                  ? ThemeMode.light
                  : ThemeMode.dark,
            ),
          ),
        ],
      ),
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: (i) => setState(() => index = i),
                  labelType: NavigationRailLabelType.all,
                  destinations: destinations
                      .map(
                        (d) => NavigationRailDestination(
                          icon: Icon(d.$1),
                          label: Text(d.$2),
                        ),
                      )
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: KeyedSubtree(
                      key: ValueKey(index),
                      child: pages[index],
                    ),
                  ),
                ),
              ],
            )
          : AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: KeyedSubtree(key: ValueKey(index), child: pages[index]),
            ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (i) => setState(() => index = i),
              destinations: destinations
                  .map(
                    (d) => NavigationDestination(icon: Icon(d.$1), label: d.$2),
                  )
                  .toList(),
            ),
    );
  }
}

class HomePage extends StatefulWidget {
  final AppState state;
  final VoidCallback goDownloads;
  const HomePage({super.key, required this.state, required this.goDownloads});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final controller = TextEditingController();
  AnalyzeResult? result;
  bool busy = false;
  bool authorized = false;
  String? error;

  Future<void> analyze() async {
    final s = S(widget.state.urdu);
    setState(() {
      busy = true;
      error = null;
      result = null;
      authorized = false;
    });
    try {
      final r = await analyzeUrl(controller.text);
      setState(() => result = r);
    } on FormatException {
      setState(() => error = s.invalidUrl);
    } catch (e) {
      setState(
        () => error = widget.state.urdu
            ? 'لنک نہیں کھل سکا۔ انٹرنیٹ اور لنک چیک کریں۔ ($e)'
            : 'Could not reach this link. Check internet and the URL. ($e)',
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> download() async {
    final s = S(widget.state.urdu);
    final r = result;
    if (r == null) return;
    if (!authorized) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.checkAuthorize)));
      return;
    }
    await widget.state.enqueue(r);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(s.addedQueue)));
    widget.goDownloads();
  }

  @override
  Widget build(BuildContext context) {
    final s = S(widget.state.urdu);
    final cs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              colors: [cs.primary, cs.tertiary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.download_for_offline_rounded,
                size: 44,
                color: cs.onPrimary,
              ),
              const SizedBox(height: 12),
              Text(
                s.heroTitle,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: cs.onPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.heroSub,
                style: TextStyle(color: cs.onPrimary.withValues(alpha: .9)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                TextField(
                  controller: controller,
                  keyboardType: TextInputType.url,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    hintText: s.pasteHint,
                    prefixIcon: const Icon(Icons.link_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onSubmitted: (_) => analyze(),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.content_paste_rounded),
                      label: Text(s.paste),
                      onPressed: () async {
                        final data = await Clipboard.getData(
                          Clipboard.kTextPlain,
                        );
                        if (data?.text != null) {
                          controller.text = data!.text!.trim();
                          setState(() {});
                        }
                      },
                    ),
                    FilledButton.icon(
                      icon: busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.search_rounded),
                      label: Text(busy ? s.analyzing : s.analyze),
                      onPressed: busy ? null : analyze,
                    ),
                  ],
                ),
                if (error != null) ...[
                  const SizedBox(height: 14),
                  Text(error!, style: TextStyle(color: cs.error)),
                ],
              ],
            ),
          ),
        ),
        if (result != null) ...[const SizedBox(height: 16), _resultCard(s, cs)],
        const SizedBox(height: 24),
        Text(
          s.recent,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        if (widget.state.tasks.isEmpty)
          Text(s.emptyQueue)
        else
          ...widget.state.tasks
              .take(5)
              .map(
                (t) => TaskTile(state: widget.state, task: t, compact: true),
              ),
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(Icons.verified_user_rounded, size: 18, color: cs.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(s.legalNote)),
          ],
        ),
      ],
    );
  }

  Widget _resultCard(S s, ColorScheme cs) {
    final r = result!;
    if (r.isPlatform) {
      return Card(
        color: cs.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.info_rounded),
                  const SizedBox(width: 8),
                  Text(
                    s.platformTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(s.platformBody),
              const SizedBox(height: 14),
              FilledButton.icon(
                icon: const Icon(Icons.open_in_browser_rounded),
                label: Text(s.openBrowser),
                onPressed: () => launchUrl(
                  Uri.parse(r.url),
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (!r.isDirectMedia) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Text(s.notDirect),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (r.isImage)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  r.url,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            if (r.isImage) const SizedBox(height: 14),
            _row(s.fileName, r.fileName),
            _row(s.type, r.contentType),
            _row(
              s.size,
              r.sizeBytes > 0 ? formatBytes(r.sizeBytes) : s.unknown,
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: authorized,
              onChanged: (v) => setState(() => authorized = v ?? false),
              title: Text(s.authorize),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            FilledButton.icon(
              icon: const Icon(Icons.download_rounded),
              label: Text(s.download),
              onPressed: download,
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(k, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        Expanded(child: Text(v, textDirection: TextDirection.ltr)),
      ],
    ),
  );
}

class TaskTile extends StatelessWidget {
  final AppState state;
  final DownloadTask task;
  final bool compact;
  const TaskTile({
    super.key,
    required this.state,
    required this.task,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = S(state.urdu);
    final t = task;
    final statusText = switch (t.status) {
      TaskStatus.queued => state.urdu ? 'قطار میں' : 'Queued',
      TaskStatus.downloading =>
        state.urdu ? 'ڈاؤن لوڈ ہو رہا ہے' : 'Downloading',
      TaskStatus.paused => state.urdu ? 'رکا ہوا' : 'Paused',
      TaskStatus.completed => state.urdu ? 'مکمل' : 'Completed',
      TaskStatus.failed => state.urdu ? 'ناکام' : 'Failed',
      TaskStatus.canceled => state.urdu ? 'منسوخ' : 'Canceled',
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_iconFor(t.fileName)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    t.fileName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Chip(label: Text(statusText)),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: t.totalBytes > 0 ? t.progress : null,
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 8),
            Text(
              '${(t.progress * 100).toStringAsFixed(0)}% • '
              '${formatBytes(t.receivedBytes)} / ${t.totalBytes > 0 ? formatBytes(t.totalBytes) : s.unknown}'
              '${t.status == TaskStatus.downloading ? ' • ${formatBytes(t.speedBps)}/s • ETA ${formatDuration(t.eta)}' : ''}',
              textDirection: TextDirection.ltr,
            ),
            if (t.error != null) ...[
              const SizedBox(height: 6),
              Text(
                t.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (!compact) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  if (t.status == TaskStatus.downloading ||
                      t.status == TaskStatus.queued)
                    OutlinedButton.icon(
                      onPressed: () => state.pause(t),
                      icon: const Icon(Icons.pause_rounded),
                      label: Text(s.pause),
                    ),
                  if (t.status == TaskStatus.paused ||
                      t.status == TaskStatus.failed ||
                      t.status == TaskStatus.canceled)
                    FilledButton.icon(
                      onPressed: () => state.resume(t),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(
                        t.status == TaskStatus.failed ? s.retry : s.resume,
                      ),
                    ),
                  if (t.status == TaskStatus.downloading ||
                      t.status == TaskStatus.queued ||
                      t.status == TaskStatus.paused)
                    OutlinedButton.icon(
                      onPressed: () => state.cancel(t),
                      icon: const Icon(Icons.close_rounded),
                      label: Text(s.cancel),
                    ),
                  if (t.status == TaskStatus.completed)
                    FilledButton.icon(
                      onPressed: () => OpenFilex.open(t.savePath),
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: Text(s.open),
                    ),
                  IconButton(
                    tooltip: s.delete,
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () async {
                      final ok = await _confirm(context, s);
                      if (ok) await state.removeTask(t, deleteFiles: true);
                    },
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  IconData _iconFor(String name) {
    final ext = extensionOf(name);
    if (['mp4', 'webm', 'mov', 'mkv'].contains(ext)) {
      return Icons.movie_rounded;
    }
    if (['mp3', 'm4a', 'wav', 'ogg'].contains(ext)) {
      return Icons.audiotrack_rounded;
    }
    if (['jpg', 'jpeg', 'png', 'webp', 'gif'].contains(ext)) {
      return Icons.image_rounded;
    }
    return Icons.insert_drive_file_rounded;
  }
}

Future<bool> _confirm(BuildContext context, S s) async {
  return await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(s.delete),
          content: Text(
            s.ur
                ? 'کیا آپ واقعی حذف کرنا چاہتے ہیں؟'
                : 'Are you sure you want to delete this?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(s.delete),
            ),
          ],
        ),
      ) ??
      false;
}

class DownloadsPage extends StatelessWidget {
  final AppState state;
  const DownloadsPage({super.key, required this.state});
  @override
  Widget build(BuildContext context) {
    final s = S(state.urdu);
    final active = state.tasks
        .where(
          (t) =>
              t.status == TaskStatus.queued ||
              t.status == TaskStatus.downloading ||
              t.status == TaskStatus.paused,
        )
        .toList();
    final history = state.tasks
        .where(
          (t) =>
              t.status == TaskStatus.completed ||
              t.status == TaskStatus.failed ||
              t.status == TaskStatus.canceled,
        )
        .toList();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          s.queue,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        if (active.isEmpty) Text(s.emptyQueue),
        ...active.map((t) => TaskTile(state: state, task: t)),
        const SizedBox(height: 20),
        Text(
          s.history,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        if (history.isEmpty) Text(s.emptyHistory),
        ...history.map((t) => TaskTile(state: state, task: t)),
      ],
    );
  }
}

class LibraryPage extends StatefulWidget {
  final AppState state;
  const LibraryPage({super.key, required this.state});
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  String filter = 'All';
  late Future<List<File>> future;
  @override
  void initState() {
    super.initState();
    future = widget.state.libraryFiles();
  }

  void refresh() => setState(() => future = widget.state.libraryFiles());

  @override
  Widget build(BuildContext context) {
    final s = S(widget.state.urdu);
    final filters = {
      'All': s.all,
      'Videos': s.videos,
      'Images': s.images,
      'Audio': s.audio,
      'Other': s.other,
    };
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: filters.entries
                        .map(
                          (e) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(e.value),
                              selected: filter == e.key,
                              onSelected: (_) => setState(() => filter = e.key),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
              IconButton(
                tooltip: s.refresh,
                onPressed: refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<File>>(
            future: future,
            builder: (context, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              var files = snap.data!;
              if (filter != 'All') {
                files = files
                    .where((f) => p.basename(p.dirname(f.path)) == filter)
                    .toList();
              }
              if (files.isEmpty) return Center(child: Text(s.emptyLibrary));
              return ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: files.length,
                itemBuilder: (context, i) {
                  final f = files[i];
                  final name = p.basename(f.path);
                  final isImage = [
                    'jpg',
                    'jpeg',
                    'png',
                    'webp',
                    'gif',
                  ].contains(extensionOf(name));
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: isImage
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.file(
                                f,
                                width: 52,
                                height: 52,
                                fit: BoxFit.cover,
                              ),
                            )
                          : const Icon(
                              Icons.insert_drive_file_rounded,
                              size: 36,
                            ),
                      title: Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: FutureBuilder<int>(
                        future: f.length(),
                        builder: (_, snap2) => Text(
                          '${p.basename(p.dirname(f.path))} • ${snap2.hasData ? formatBytes(snap2.data!) : ''}',
                        ),
                      ),
                      trailing: Wrap(
                        children: [
                          IconButton(
                            tooltip: s.open,
                            icon: const Icon(Icons.play_circle_rounded),
                            onPressed: () => OpenFilex.open(f.path),
                          ),
                          IconButton(
                            tooltip: s.delete,
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () async {
                              if (await _confirm(context, s)) {
                                await f.delete();
                                refresh();
                              }
                            },
                          ),
                        ],
                      ),
                      onTap: () => OpenFilex.open(f.path),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class SettingsPage extends StatelessWidget {
  final AppState state;
  const SettingsPage({super.key, required this.state});
  @override
  Widget build(BuildContext context) {
    final s = S(state.urdu);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _section(context, s.theme, [
          SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(value: ThemeMode.system, label: Text(s.system)),
              ButtonSegment(value: ThemeMode.light, label: Text(s.light)),
              ButtonSegment(value: ThemeMode.dark, label: Text(s.dark)),
            ],
            selected: {state.themeMode},
            onSelectionChanged: (v) => state.setTheme(v.first),
          ),
        ]),
        _section(context, s.language, [
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(s.english)),
              ButtonSegment(value: true, label: Text(s.urdu)),
            ],
            selected: {state.urdu},
            onSelectionChanged: (v) => state.setUrdu(v.first),
          ),
        ]),
        _section(context, s.downloadFolder, [
          SelectableText(state.downloadDir, textDirection: TextDirection.ltr),
          if (Platform.isAndroid) ...[
            const SizedBox(height: 6),
            Text(s.androidFolderNote),
          ],
          if (!Platform.isAndroid) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.folder_open_rounded),
              label: Text(s.change),
              onPressed: () async {
                // ignore: deprecated_member_use
                final dir = await FilePicker.getDirectoryPath();
                if (dir != null) await state.setCustomDir(dir);
              },
            ),
          ],
        ]),
        _section(context, s.qualityPref, [
          DropdownButton<String>(
            value: state.quality,
            items: [
              DropdownMenuItem(value: 'best', child: Text(s.best)),
              const DropdownMenuItem(value: '1080p', child: Text('1080p')),
              const DropdownMenuItem(value: '720p', child: Text('720p')),
              const DropdownMenuItem(value: '480p', child: Text('480p')),
              const DropdownMenuItem(value: 'audio', child: Text('Audio')),
            ],
            onChanged: (v) {
              if (v != null) state.setQuality(v);
            },
          ),
          const SizedBox(height: 6),
          Text(s.qualityNote),
        ]),
        _section(context, s.storage, [
          FutureBuilder<int>(
            future: state.downloadsSize(),
            builder: (_, snap) => Text(
              snap.hasData
                  ? '${formatBytes(snap.data!)} • ${state.tasks.where((t) => t.status == TaskStatus.completed).length} ${s.files}'
                  : '…',
            ),
          ),
        ]),
        _section(context, s.history, [
          OutlinedButton.icon(
            icon: const Icon(Icons.delete_sweep_rounded),
            label: Text(s.clearHistory),
            onPressed: () async {
              if (await _confirm(context, s)) await state.clearHistory();
            },
          ),
        ]),
        const SizedBox(height: 8),
        Text(s.legalNote),
      ],
    );
  }

  Widget _section(BuildContext context, String title, List<Widget> children) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}
