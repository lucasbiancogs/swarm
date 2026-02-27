import 'package:flutter_test/flutter_test.dart';
import 'package:terminal_wrapper/app.dart';

void main() {
  testWidgets('Terminal app loads', (WidgetTester tester) async {
    await tester.pumpWidget(const TerminalApp());
    // Basic smoke test - app should load without errors
    await tester.pumpAndSettle();
  });
}
