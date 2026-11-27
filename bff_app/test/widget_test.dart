import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:bff_app/main.dart';

void main() {
  // Tests have no network, so don't let google_fonts try to download Poppins.
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('App starts on Splash, then goes to Login', (WidgetTester tester) async {
    await tester.pumpWidget(const BffApp());
    await tester.pump();

    expect(find.text('Eat Big, Spend Small'), findsOneWidget);
    expect(find.text('Log in'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();

    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
  });
}
