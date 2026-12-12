import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:download_manager_sachuk/models/download_file.dart';
import 'package:download_manager_sachuk/screens/downloads_screen.dart';
import 'package:download_manager_sachuk/services/download_service.dart';
import 'package:download_manager_sachuk/services/fake_api.dart';

Widget app(DownloadService service) {
  return MaterialApp(home: DownloadsScreen(service: service));
}

Future<void> wait(WidgetTester tester, int ms) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  test('download stream goes from 5% to 100%', () async {
    final service = DownloadService(FakeApi(failureRate: 0));
    final values = await service.download(demoFiles[5]).toList();

    expect(values.length, DownloadService.steps);
    expect(values.first, 0.05);
    expect(values.last, 1.0);
  });

  testWidgets('loading and then files', (tester) async {
    await tester.pumpWidget(app(DownloadService(FakeApi(failureRate: 0))));
    expect(find.text('Завантаження списку файлів...'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Звіт.pdf'), findsOneWidget);
  });

  testWidgets('error with retry button', (tester) async {
    await tester.pumpWidget(app(DownloadService(FakeApi(failureRate: 1))));
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('Сервер недоступний'), findsOneWidget);
    expect(find.text('Повторити'), findsOneWidget);
  });

  testWidgets('empty list', (tester) async {
    final service = DownloadService(FakeApi(failureRate: 0));
    service.emptyList = true;
    await tester.pumpWidget(app(service));
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('На сервері немає файлів'), findsOneWidget);
  });

  testWidgets('one file downloads to 100%', (tester) async {
    await tester.pumpWidget(app(DownloadService(FakeApi(failureRate: 0))));
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.byTooltip('Завантажити').first);
    await wait(tester, 5000);

    expect(find.text('Завантажено'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
  });

  testWidgets('cancel returns file to start', (tester) async {
    await tester.pumpWidget(app(DownloadService(FakeApi(failureRate: 0))));
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.byTooltip('Завантажити').first);
    await wait(tester, 600);
    await tester.tap(find.byTooltip('Скасувати'));
    await wait(tester, 1000);

    expect(find.byTooltip('Скасувати'), findsNothing);
    expect(find.text('Завантажено'), findsNothing);
    expect(find.text('0%'), findsWidgets);
  });
}
