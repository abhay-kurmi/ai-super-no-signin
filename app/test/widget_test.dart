import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ai_super/core/app_state.dart';
import 'package:ai_super/core/storage.dart';
import 'package:ai_super/main.dart';

void main() {
  testWidgets('Splash navigates directly to Dashboard with zero sign-in screens', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore();
    await store.init();
    final state = AppState(store);
    await state.init();

    await tester.pumpWidget(AiSuperApp(state: state));
    expect(find.text('AI SUPER'), findsOneWidget);
    expect(find.text('Login'), findsNothing);
    expect(find.text('Sign In'), findsNothing);
    expect(find.text('Sign Up'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();

    expect(find.text('What would you like to build or discover?'), findsOneWidget);
    expect(find.text('No Sign-In Edition'), findsOneWidget);
    expect(find.text('Login'), findsNothing);
    expect(find.text('Sign In'), findsNothing);
    expect(find.text('Register'), findsNothing);
  });
}
