import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_theme.dart';
import 'package:bff_app/controllers/admin_controller.dart';
import 'package:bff_app/models/admin_submission.dart';

Widget _buildApp({String initialRoute = Routes.adminDashboard}) {
  return MaterialApp(
    theme: AppTheme.light,
    initialRoute: initialRoute,
    routes: Routes.all,
  );
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() {
    AdminState.instance.resetForTest();
  });

  testWidgets('Admin dashboard displays stats, review queue card, and log out', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Hello, Admin'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('Approved today'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Rejected today'), findsOneWidget);
    expect(find.text('4 submissions waiting'), findsOneWidget);
    expect(find.text('Open review queue'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);

    await tester.tap(find.text('Open review queue'));
    await tester.pumpAndSettle();

    expect(find.text('Review queue'), findsOneWidget);
    expect(find.text("Aling Nena's Karinderya"), findsOneWidget);
  });

  testWidgets('Review queue filters and shows empty state when no submissions remain', (tester) async {
    await tester.pumpWidget(_buildApp(initialRoute: Routes.reviewQueue));
    await tester.pumpAndSettle();

    expect(find.text("Aling Nena's Karinderya"), findsOneWidget);
    expect(find.text("Kuya's Silogan"), findsOneWidget);
    expect(find.text('Lutong Bahay ni Lola'), findsOneWidget);
    expect(find.text('Tapa King Express'), findsOneWidget);

    await tester.tap(find.text('Prices'));
    await tester.pumpAndSettle();
    expect(find.text("Aling Nena's Karinderya"), findsOneWidget);
    expect(find.text("Kuya's Silogan"), findsNothing);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();

    // Approve all 4 submissions to reach empty state (JD-02).
    for (final name in [
      "Aling Nena's Karinderya",
      "Kuya's Silogan",
      'Lutong Bahay ni Lola',
      'Tapa King Express',
    ]) {
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Approve').last);
      await tester.pumpAndSettle();
    }

    expect(find.text('No pending submissions'), findsOneWidget);
    expect(find.text('New submissions will appear here.'), findsOneWidget);
  });

  testWidgets('Review submission supports Approve, Request changes, and Reject flows', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open review queue'));
    await tester.pumpAndSettle();

    // 1. Approve flow (JD-03 -> JD-04 -> JD-07)
    await tester.tap(find.text("Aling Nena's Karinderya"));
    await tester.pumpAndSettle();

    expect(find.text('Price change'), findsOneWidget);
    expect(find.text('Submitted vs. current'), findsOneWidget);
    expect(find.text('Adobong Manok + Rice'), findsOneWidget);
    expect(find.text('2 of 3 prices changed.'), findsOneWidget);

    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();
    expect(find.text('Approve and publish?'), findsOneWidget);

    await tester.tap(find.text('Approve').last);
    await tester.pumpAndSettle();
    expect(find.text('Approved and published. Contributor notified.'), findsOneWidget);
    expect(AdminState.instance.approvedToday, 6);
    expect(AdminState.instance.pendingCount, 3);

    // 2. Request changes flow (JD-05)
    await tester.tap(find.text("Kuya's Silogan"));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Request changes'));
    await tester.pumpAndSettle();

    expect(find.text('What should the contributor fix?'), findsOneWidget);
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    expect(find.text('Please tell the contributor what to fix.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Please add prices for all dishes.');
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    expect(find.text('Changes requested. Contributor notified.'), findsOneWidget);
    expect(AdminState.instance.pendingCount, 2);

    // 3. Reject flow (JD-06)
    await tester.tap(find.text('Tapa King Express'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Reject'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reject'));
    await tester.pumpAndSettle();

    expect(find.text('Reject submission'), findsOneWidget);
    expect(find.text('Reason'), findsOneWidget);
    await tester.enterText(
      find.byType(TextField),
      'This establishment is outside the supported area near UST.',
    );
    await tester.tap(find.text('Reject').last);
    await tester.pumpAndSettle();
    expect(find.text('Submission rejected. Contributor notified.'), findsOneWidget);
    expect(AdminState.instance.rejectedToday, 2);
    expect(AdminState.instance.pendingCount, 1);
  });

  test('extractCoordsForTest parses Latitude/Longitude, short labels, and combined coords', () {
    expect(
      AdminState.extractCoordsForTest(const [
        SubmissionDiffRow(label: 'Name', submittedValue: 'Test Place'),
        SubmissionDiffRow(label: 'Latitude', submittedValue: '14.609100'),
        SubmissionDiffRow(label: 'Longitude', submittedValue: '120.989600'),
      ]),
      {'lat': 14.6091, 'lng': 120.9896},
    );

    expect(
      AdminState.extractCoordsForTest(const [
        SubmissionDiffRow(label: 'lat', submittedValue: '14.61'),
        SubmissionDiffRow(label: 'lon', submittedValue: '120.99'),
      ]),
      {'lat': 14.61, 'lng': 120.99},
    );

    expect(
      AdminState.extractCoordsForTest(const [
        SubmissionDiffRow(label: 'Coordinates', submittedValue: '14.609100, 120.989600'),
      ]),
      {'lat': 14.6091, 'lng': 120.9896},
    );

    expect(
      AdminState.extractCoordsForTest(
        const [
          SubmissionDiffRow(label: 'Latitude', submittedValue: '14.610000', changed: true),
          SubmissionDiffRow(label: 'Longitude', submittedValue: '120.989600', changed: false),
        ],
        onlyChanged: true,
      ),
      {'lat': 14.61},
    );

    expect(
      AdminState.extractCoordsForTest(const [
        SubmissionDiffRow(label: 'Latitude', submittedValue: '99.0'),
        SubmissionDiffRow(label: 'Longitude', submittedValue: 'bad'),
      ]),
      isEmpty,
    );
  });

  testWidgets('ReviewSubmissionScreen hides Sample dish row when Dishes row is present', (tester) async {
    final submission = AdminSubmission.fromJson({
      'id': 'sub-new-1',
      'type': 'new_listing',
      'place_name': 'Kainan sa Dapitan',
      'created_at': DateTime.now().toIso8601String(),
      'payload': [
        {'label': 'Name', 'submitted': 'Kainan sa Dapitan', 'changed': true},
        {'label': 'Sample dish', 'submitted': 'Adobo + Rice - ₱65', 'changed': true},
        {
          'label': 'Dishes',
          'submitted': 'Adobo + Rice - ₱65; Sinigang - ₱75',
          'changed': true,
          'dishes': [
            {'name': 'Adobo + Rice', 'price': 65},
            {'name': 'Sinigang', 'price': 75},
          ],
        },
      ],
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => Navigator.pushNamed(
              context,
              Routes.adminReview,
              arguments: submission,
            ),
            child: const Text('Open'),
          ),
        ),
        routes: Routes.all,
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Sample dish'), findsNothing);
    expect(find.text('Dishes'), findsOneWidget);
    expect(find.text('Adobo + Rice – ₱65\nSinigang – ₱75'), findsOneWidget);
  });

  test('extractDishesForTest parses structured dishes and text fallback', () {
    final structuredRow = SubmissionDiffRow.fromJson({
      'label': 'Dishes',
      'submitted': 'Adobo + Rice - ₱65; Sinigang - ₱75',
      'changed': true,
      'dishes': [
        {'name': 'Adobo + Rice', 'price': 65},
        {'name': 'adobo + rice', 'price': 65},
        {'name': 'Sinigang', 'price': 75.5},
        {'name': '', 'price': 50},
        {'name': 'Bad Price', 'price': -10},
      ],
    });

    final structured = AdminState.extractDishesForTest([
      const SubmissionDiffRow(label: 'Sample dish', submittedValue: 'Adobo + Rice - ₱65'),
      structuredRow,
    ]);
    expect(structured.length, 2);
    expect(structured[0].name, 'Adobo + Rice');
    expect(structured[0].price, 65);
    expect(structured[1].name, 'Sinigang');
    expect(structured[1].price, 75.5);

    final fallback = AdminState.extractDishesForTest(const [
      SubmissionDiffRow(
        label: 'Dishes',
        submittedValue: 'Tapsilog - ₱85; Halo-Halo – ₱55.50',
      ),
    ]);
    expect(fallback.length, 2);
    expect(fallback[0].name, 'Tapsilog');
    expect(fallback[0].price, 85);
    expect(fallback[1].name, 'Halo-Halo');
    expect(fallback[1].price, 55.5);
  });
}
