/// Widget tests for the feedback screen: validation, diagnostics opt-in and
/// queueing with fake services.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pantry_app/database/database_helper.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/models/feedback_report.dart';
import 'package:pantry_app/providers/connectivity_provider.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/providers/diagnostics_provider.dart';
import 'package:pantry_app/providers/feedback_provider.dart';
import 'package:pantry_app/screens/feedback_screen.dart';
import 'package:pantry_app/services/feedback_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _MockFeedbackService extends Mock implements FeedbackService {}

void main() {
  setUpAll(sqfliteFfiInit);

  late DatabaseHelper helper;
  late Database db;
  late _MockFeedbackService service;
  late AppLocalizations l10n;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    helper = DatabaseHelper(
      databaseFactory: databaseFactoryFfi,
      inMemory: true,
    );
    addTearDown(helper.close);
    db = await helper.database;
    service = _MockFeedbackService();
    l10n = await AppLocalizations.delegate.load(const Locale('en'));
    registerFallbackValue(db);
    registerFallbackValue(
      const FeedbackReport(
        type: FeedbackType.bug,
        title: 'fallback',
        description: 'fallback description',
        createdAt: 0,
      ),
    );
  });

  Widget buildApp() => ProviderScope(
    overrides: [
      databaseHelperProvider.overrideWithValue(helper),
      isOnlineProvider.overrideWith((ref) async => true),
      feedbackServiceProvider.overrideWithValue(service),
      diagnosticsBundleProvider.overrideWith((ref) async => 'DIAG-BUNDLE'),
    ],
    child: const MaterialApp(
      locale: Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: FeedbackScreen(),
    ),
  );

  Future<void> pumpApp(WidgetTester tester) async {
    // Tall surface so the whole form (incl. the Send button) is built
    // without scrolling.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildApp());
    await tester.pump();
  }

  testWidgets('shows validation errors for short title and description', (
    tester,
  ) async {
    when(
      () => service.submit(any(), any(), online: any(named: 'online')),
    ).thenAnswer((_) async => FeedbackSubmitResult.delivered);
    await pumpApp(tester);

    await tester.ensureVisible(find.text(l10n.feedbackSend));
    await tester.tap(find.text(l10n.feedbackSend));
    await tester.pump();
    expect(find.text(l10n.feedbackTitleTooShort), findsOneWidget);
    expect(find.text(l10n.feedbackDescriptionTooShort), findsOneWidget);
    verifyNever(
      () => service.submit(any(), any(), online: any(named: 'online')),
    );
  });

  testWidgets('diagnostics toggle is OFF by default and submit delivers', (
    tester,
  ) async {
    FeedbackReport? submitted;
    when(
      () => service.submit(any(), any(), online: any(named: 'online')),
    ).thenAnswer((invocation) async {
      submitted = invocation.positionalArguments[1] as FeedbackReport;
      return FeedbackSubmitResult.delivered;
    });
    await pumpApp(tester);

    // Toggle stays off: diagnostics must be null.
    expect(find.byType(SwitchListTile), findsOneWidget);
    final switchTile = tester.widget<SwitchListTile>(
      find.byType(SwitchListTile),
    );
    expect(switchTile.value, isFalse);

    await tester.enterText(find.byType(TextFormField).at(0), 'Crash on scan');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'It crashes every time I scan a barcode',
    );
    await tester.ensureVisible(find.text(l10n.feedbackSend));
    await tester.tap(find.text(l10n.feedbackSend));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    verify(() => service.submit(any(), any(), online: true)).called(1);
    final report = submitted!;
    expect(report.type, FeedbackType.bug);
    expect(report.title, 'Crash on scan');
    expect(report.diagnostics, isNull);
    // Delivered -> the screen popped.
    expect(find.byType(FeedbackScreen), findsNothing);
  });

  testWidgets('enabling diagnostics attaches the bundle to the report', (
    tester,
  ) async {
    FeedbackReport? submitted;
    when(
      () => service.submit(any(), any(), online: any(named: 'online')),
    ).thenAnswer((invocation) async {
      submitted = invocation.positionalArguments[1] as FeedbackReport;
      return FeedbackSubmitResult.queuedOffline;
    });
    await pumpApp(tester);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField).at(0), 'Dark theme');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Please add a dark theme option',
    );
    // Choose "Feature request".
    await tester.tap(find.text(l10n.feedbackTypeFeature));
    await tester.pump();
    await tester.ensureVisible(find.text(l10n.feedbackSend));
    await tester.tap(find.text(l10n.feedbackSend));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    verify(
      () => service.submit(any(), any(), online: any(named: 'online')),
    ).called(1);
    final report = submitted!;
    expect(report.type, FeedbackType.feature);
    expect(report.diagnostics, 'DIAG-BUNDLE');
  });
}
