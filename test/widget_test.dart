
import 'package:flutter_test/flutter_test.dart';
import 'package:rebilion/app/startup_error_screen.dart';

void main() {
  testWidgets('Startup error screen displays configuration message',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const StartupErrorScreen(
        message: 'Supabase configuration is missing.',
      ),
    );

    expect(find.text('Rebilion could not start'), findsOneWidget);
    expect(
      find.text('Supabase configuration is missing.'),
      findsOneWidget,
    );
  });
}
