import 'package:material_ui/material_ui.dart';

import '../models/download_file.dart';

class FileTile extends StatelessWidget {
  final DownloadFile file;
  final FileStatus status;
  final int attempt;
  final String? error;
  final Stream<double> progress;
  final double initialProgress;
  final VoidCallback onStart;
  final VoidCallback onCancel;

  const FileTile({
    super.key,
    required this.file,
    required this.status,
    required this.attempt,
    required this.error,
    required this.progress,
    required this.initialProgress,
    required this.onStart,
    required this.onCancel,
  });

  String _statusText() {
    switch (status) {
      case FileStatus.idle:
        return 'Очікує';
      case FileStatus.downloading:
        if (attempt > 1) {
          return 'Спроба $attempt з 3, попередня: ${error ?? 'помилка'}';
        }
        return 'Завантажується';
      case FileStatus.done:
        return 'Завантажено';
      case FileStatus.error:
        return 'Помилка: ${error ?? ''}';
    }
  }

  Widget _button() {
    switch (status) {
      case FileStatus.idle:
        return IconButton(
          tooltip: 'Завантажити',
          icon: const Icon(Icons.download),
          onPressed: onStart,
        );
      case FileStatus.downloading:
        return IconButton(
          tooltip: 'Скасувати',
          icon: const Icon(Icons.close),
          onPressed: onCancel,
        );
      case FileStatus.done:
        return const Padding(
          padding: EdgeInsets.all(12),
          child: Icon(Icons.check_circle, color: Colors.green),
        );
      case FileStatus.error:
        return IconButton(
          tooltip: 'Повторити',
          icon: const Icon(Icons.refresh),
          onPressed: onStart,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textColor = status == FileStatus.error ? scheme.error : null;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.insert_drive_file),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(file.name, style: const TextStyle(fontSize: 16)),
                      Text('${file.sizeMb} МБ'),
                    ],
                  ),
                ),
                _button(),
              ],
            ),
            StreamBuilder<double>(
              stream: progress,
              initialData: initialProgress,
              builder: (context, snapshot) {
                final value = snapshot.data ?? 0;
                final percent = (value * 100).round();
                return Padding(
                  padding: const EdgeInsets.only(right: 12, top: 4),
                  child: Row(
                    children: [
                      Expanded(child: LinearProgressIndicator(value: value)),
                      const SizedBox(width: 12),
                      SizedBox(width: 44, child: Text('$percent%')),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 4),
            Text(_statusText(), style: TextStyle(color: textColor)),
          ],
        ),
      ),
    );
  }
}
