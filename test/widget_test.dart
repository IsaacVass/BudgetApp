import 'package:flutter_test/flutter_test.dart';
import 'package:budget_app/main.dart';
import 'package:budget_app/state/budget_state.dart';

void main() {
  testWidgets('Budget App dashboard smoke test', (WidgetTester tester) async {
    // Initialize BudgetState and enable guest mode to skip auth and route to Dashboard
    final state = BudgetState();
    state.setGuestMode(true);

    // Build our app and trigger a frame.
    await tester.pumpWidget(MyApp(state: state));
    await tester.pumpAndSettle(); // Settle any post-frame callbacks

    // Verify that the title is displayed.
    expect(find.text('Budget_App'), findsOneWidget);

    // Verify default categories exist
    expect(find.text('Housing & Bills'), findsOneWidget);
    expect(find.text('Needs & Dining'), findsOneWidget);
    expect(find.text('Fun & Wants'), findsOneWidget);
  });
}
