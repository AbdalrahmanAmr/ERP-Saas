import 'package:daftar_erp/app_shell.dart';
import 'package:daftar_erp/erp_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ErpRepository repository;

  setUpAll(() async {
    await initializeDateFormatting('ar_EG');
    await initializeDateFormatting('en_US');
  });

  setUp(() async {
    repository = ErpRepository(databasePath: ':memory:');
    await repository.initialize();
  });

  tearDown(() async {
    await repository.close();
    repository.dispose();
  });

  testWidgets('dashboard opens and navigation shows the chart of accounts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: AppShell(repository: repository),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('مرحبًا بك، محمد 👋'), findsOneWidget);
    await tester.tap(find.text('دليل الحسابات').first);
    await tester.pumpAndSettle();

    expect(find.text('النقدية بالصندوق'), findsOneWidget);
    expect(find.text('الحساب البنكي'), findsOneWidget);
  });
}
