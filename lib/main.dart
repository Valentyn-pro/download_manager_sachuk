import 'package:material_ui/material_ui.dart';

import 'screens/downloads_screen.dart';
import 'services/download_service.dart';
import 'services/fake_api.dart';

void main() {
  runApp(DownloadsApp(service: DownloadService(FakeApi(failureRate: 0.2))));
}

class DownloadsApp extends StatelessWidget {
  final DownloadService service;

  const DownloadsApp({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Менеджер завантажень',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
      ),
      home: HomeScreen(service: service),
    );
  }
}

class HomeScreen extends StatelessWidget {
  final DownloadService service;

  const HomeScreen({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Менеджер завантажень')),
      body: Center(
        child: FilledButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => DownloadsScreen(service: service),
            ),
          ),
          icon: const Icon(Icons.download),
          label: const Text('Відкрити завантаження'),
        ),
      ),
    );
  }
}
