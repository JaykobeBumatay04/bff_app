import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:bff_app/main.dart';

void main() {
  // Tests have no network, so don't let google_fonts try to download Poppins.
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('App starts on the Splash placeholder', (WidgetTester tester) async {
    await tester.pumpWidget(const BffApp());
    await tester.pump();

    expect(find.text('KB-00'), findsOneWidget);
    expect(find.text('Continue to Login'), findsOneWidget);
  });
}
