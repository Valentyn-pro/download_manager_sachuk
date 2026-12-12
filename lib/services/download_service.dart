import '../models/download_file.dart';
import 'fake_api.dart';

class DownloadService {
  DownloadService(this.api);

  final FakeApi api;
  bool emptyList = false;

  static const int steps = 20;

  Future<ServerData> loadData() async {
    final results = await Future.wait<Object>([
      api.request<List<DownloadFile>>(
        () => emptyList ? <DownloadFile>[] : demoFiles,
        delayMs: 1200,
      ),
      api.request<int>(() => 2048, delayMs: 700),
    ]).timeout(const Duration(seconds: 5));

    return ServerData(
      files: results[0] as List<DownloadFile>,
      freeSpaceMb: results[1] as int,
    );
  }

  Stream<double> download(DownloadFile file) async* {
    var failAt = -1;
    var stall = false;
    if (api.shouldFail()) {
      failAt = 1 + api.random.nextInt(steps - 1);
      stall = api.random.nextBool();
    }

    for (var i = 1; i <= steps; i++) {
      if (i == failAt) {
        if (stall) {
          await Future<void>.delayed(const Duration(seconds: 10));
        } else {
          throw StateError("Обрив з'єднання");
        }
      }
      await Future<void>.delayed(Duration(milliseconds: file.tickMs));
      yield i / steps;
    }
  }
}
