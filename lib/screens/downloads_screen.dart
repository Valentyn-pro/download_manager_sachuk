import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/download_file.dart';
import '../services/download_service.dart';
import '../widgets/file_tile.dart';

class DownloadsScreen extends StatefulWidget {
  final DownloadService service;

  const DownloadsScreen({super.key, required this.service});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  late Future<ServerData> _future;

  final Map<String, StreamController<double>> _progress = {};
  final Map<String, double> _lastProgress = {};
  final Map<String, StreamSubscription<double>> _subs = {};
  final Map<String, Completer<FileStatus>> _waiters = {};
  final Map<String, FileStatus> _status = {};
  final Map<String, int> _attempt = {};
  final Map<String, String> _errors = {};

  final StreamController<Duration> _elapsed =
      StreamController<Duration>.broadcast();
  Timer? _timer;
  bool _downloadingAll = false;
  Summary? _summary;

  @override
  void initState() {
    super.initState();
    _future = widget.service.loadData();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final sub in _subs.values) {
      sub.cancel();
    }
    for (final waiter in _waiters.values) {
      if (!waiter.isCompleted) {
        waiter.complete(FileStatus.idle);
      }
    }
    for (final controller in _progress.values) {
      controller.close();
    }
    _elapsed.close();
    super.dispose();
  }

  StreamController<double> _controllerFor(String id) {
    return _progress.putIfAbsent(
      id,
      () => StreamController<double>.broadcast(),
    );
  }

  FileStatus _statusOf(String id) => _status[id] ?? FileStatus.idle;

  String _errorText(Object e) {
    if (e is TimeoutException) {
      return 'немає прогресу 3 с';
    }
    if (e is StateError) {
      return e.message;
    }
    return e.toString();
  }

  void _setProgress(String id, double value) {
    _lastProgress[id] = value;
    final controller = _controllerFor(id);
    if (!controller.isClosed) {
      controller.add(value);
    }
  }

  Future<FileStatus> _attemptOnce(DownloadFile file) {
    final completer = Completer<FileStatus>();
    _waiters[file.id] = completer;

    _subs[file.id] = widget.service
        .download(file)
        .timeout(const Duration(seconds: 3))
        .listen(
          (value) {
            _setProgress(file.id, value);
            if (value >= 1 && !completer.isCompleted) {
              _subs.remove(file.id)?.cancel();
              completer.complete(FileStatus.done);
            }
          },
          onError: (Object e) {
            _subs.remove(file.id);
            _errors[file.id] = _errorText(e);
            if (!completer.isCompleted) {
              completer.complete(FileStatus.error);
            }
          },
          onDone: () {
            _subs.remove(file.id);
            if (!completer.isCompleted) {
              completer.complete(FileStatus.done);
            }
          },
          cancelOnError: true,
        );

    return completer.future;
  }

  Future<FileStatus> _download(DownloadFile file) async {
    setState(() {
      _status[file.id] = FileStatus.downloading;
      _errors.remove(file.id);
    });

    for (var attempt = 1; attempt <= 3; attempt++) {
      _setProgress(file.id, 0);
      setState(() {
        _attempt[file.id] = attempt;
      });

      final result = await _attemptOnce(file);
      if (!mounted) {
        return FileStatus.idle;
      }
      if (_statusOf(file.id) != FileStatus.downloading) {
        return FileStatus.idle;
      }
      if (result != FileStatus.error) {
        setState(() {
          _status[file.id] = result;
        });
        return result;
      }

      if (attempt < 3) {
        await Future<void>.delayed(Duration(seconds: attempt));
        if (!mounted || _statusOf(file.id) != FileStatus.downloading) {
          return FileStatus.idle;
        }
      }
    }

    setState(() {
      _status[file.id] = FileStatus.error;
    });
    return FileStatus.error;
  }

  void _cancel(DownloadFile file) {
    _subs.remove(file.id)?.cancel();
    final waiter = _waiters.remove(file.id);
    if (waiter != null && !waiter.isCompleted) {
      waiter.complete(FileStatus.idle);
    }
    _setProgress(file.id, 0);
    setState(() {
      _status[file.id] = FileStatus.idle;
      _attempt.remove(file.id);
    });
  }

  Future<void> _downloadAll(List<DownloadFile> files) async {
    final list = files
        .where((f) =>
            _statusOf(f.id) == FileStatus.idle ||
            _statusOf(f.id) == FileStatus.error)
        .toList();
    if (list.isEmpty) {
      return;
    }

    final stopwatch = Stopwatch()..start();
    setState(() {
      _downloadingAll = true;
      _summary = null;
    });
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!_elapsed.isClosed) {
        _elapsed.add(stopwatch.elapsed);
      }
    });

    final results = await Future.wait(list.map(_download));

    _timer?.cancel();
    stopwatch.stop();
    if (!mounted || !_downloadingAll) {
      return;
    }
    setState(() {
      _downloadingAll = false;
      _summary = Summary(
        ok: results.where((r) => r == FileStatus.done).length,
        failed: results.where((r) => r == FileStatus.error).length,
        cancelled: results.where((r) => r == FileStatus.idle).length,
        time: stopwatch.elapsed,
      );
    });
  }

  void _reload() {
    for (final sub in _subs.values) {
      sub.cancel();
    }
    _subs.clear();
    for (final waiter in _waiters.values) {
      if (!waiter.isCompleted) {
        waiter.complete(FileStatus.idle);
      }
    }
    _waiters.clear();
    _timer?.cancel();
    setState(() {
      _status.clear();
      _attempt.clear();
      _errors.clear();
      _lastProgress.clear();
      _summary = null;
      _downloadingAll = false;
      _future = widget.service.loadData();
    });
  }

  void _onMenu(String value) {
    if (value == 'empty') {
      widget.service.emptyList = !widget.service.emptyList;
      _reload();
      return;
    }
    setState(() {
      widget.service.api.failureRate = double.parse(value);
    });
  }

  String _seconds(Duration d) => (d.inMilliseconds / 1000).toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final rate = widget.service.api.failureRate;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Завантаження'),
        actions: [
          IconButton(
            tooltip: 'Оновити список',
            icon: const Icon(Icons.refresh),
            onPressed: _reload,
          ),
          PopupMenuButton<String>(
            tooltip: 'Налаштування сервера',
            onSelected: _onMenu,
            itemBuilder: (context) => [
              for (final r in ['0', '0.2', '0.5', '1'])
                CheckedPopupMenuItem(
                  value: r,
                  checked: rate == double.parse(r),
                  child: Text('Збої ${(double.parse(r) * 100).round()}%'),
                ),
              const PopupMenuDivider(),
              CheckedPopupMenuItem(
                value: 'empty',
                checked: widget.service.emptyList,
                child: const Text('Порожній список'),
              ),
            ],
          ),
        ],
      ),
      body: FutureBuilder<ServerData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Завантаження списку файлів...'),
                ],
              ),
            );
          }

          if (snapshot.hasError) {
            final error = snapshot.error;
            final text = error is TimeoutException
                ? 'Сервер не відповів за 5 секунд'
                : _errorText(error!);
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 64),
                    const SizedBox(height: 16),
                    Text(text, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _reload,
                      child: const Text('Повторити'),
                    ),
                  ],
                ),
              ),
            );
          }

          final data = snapshot.data!;
          if (data.files.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.folder_open, size: 64),
                  const SizedBox(height: 16),
                  const Text('На сервері немає файлів'),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: _reload,
                    child: const Text('Оновити'),
                  ),
                ],
              ),
            );
          }

          return _buildList(data);
        },
      ),
    );
  }

  Widget _buildList(ServerData data) {
    final summary = _summary;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Файлів: ${data.files.length}, вільно ${data.freeSpaceMb} МБ',
                ),
              ),
              FilledButton.icon(
                onPressed:
                    _downloadingAll ? null : () => _downloadAll(data.files),
                icon: const Icon(Icons.download),
                label: const Text('Завантажити всі'),
              ),
            ],
          ),
        ),
        if (_downloadingAll)
          StreamBuilder<Duration>(
            stream: _elapsed.stream,
            builder: (context, snapshot) {
              final d = snapshot.data ?? Duration.zero;
              return Text('Минуло: ${_seconds(d)} с');
            },
          ),
        if (summary != null)
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: ListTile(
              leading: const Icon(Icons.summarize),
              title: Text(
                'Успішно: ${summary.ok}, з помилкою: ${summary.failed}, '
                'скасовано: ${summary.cancelled}',
              ),
              subtitle: Text('Загальний час: ${_seconds(summary.time)} с'),
            ),
          ),
        Expanded(
          child: ListView.builder(
            itemCount: data.files.length,
            itemBuilder: (context, i) {
              final file = data.files[i];
              return FileTile(
                file: file,
                status: _statusOf(file.id),
                attempt: _attempt[file.id] ?? 1,
                error: _errors[file.id],
                progress: _controllerFor(file.id).stream,
                initialProgress: _lastProgress[file.id] ?? 0,
                onStart: () => _download(file),
                onCancel: () => _cancel(file),
              );
            },
          ),
        ),
      ],
    );
  }
}
