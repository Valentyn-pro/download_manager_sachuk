enum FileStatus { idle, downloading, done, error }

class DownloadFile {
  final String id;
  final String name;
  final int sizeMb;
  final int tickMs;

  const DownloadFile({
    required this.id,
    required this.name,
    required this.sizeMb,
    required this.tickMs,
  });
}

class ServerData {
  final List<DownloadFile> files;
  final int freeSpaceMb;

  const ServerData({required this.files, required this.freeSpaceMb});
}

class Summary {
  final int ok;
  final int failed;
  final int cancelled;
  final Duration time;

  const Summary({
    required this.ok,
    required this.failed,
    required this.cancelled,
    required this.time,
  });
}

const demoFiles = [
  DownloadFile(id: 'f1', name: 'Звіт.pdf', sizeMb: 12, tickMs: 120),
  DownloadFile(id: 'f2', name: 'Фото_відпустки.zip', sizeMb: 240, tickMs: 400),
  DownloadFile(id: 'f3', name: 'Музика.mp3', sizeMb: 8, tickMs: 90),
  DownloadFile(id: 'f4', name: 'Відео_лекції.mp4', sizeMb: 520, tickMs: 550),
  DownloadFile(id: 'f5', name: 'Презентація.pptx', sizeMb: 35, tickMs: 200),
  DownloadFile(id: 'f6', name: 'Книга.epub', sizeMb: 5, tickMs: 70),
];
