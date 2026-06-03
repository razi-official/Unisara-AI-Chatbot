import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pakai_cuba/login_or_register.dart';

void main() {
  testWidgets('toggles between login and register screens', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LoginOrRegisterPage(),
      ),
    );

    expect(find.text('Welcome back!'), findsOneWidget);
    expect(find.text('Create an account'), findsNothing);

    await tester.tap(find.text('Register now'));
    await tester.pump();

    expect(find.text('Create an account'), findsOneWidget);
    expect(find.text('Welcome back!'), findsNothing);
  });

  testWidgets('password visibility toggle is available', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LoginOrRegisterPage(),
      ),
    );

    expect(find.byIcon(Icons.visibility), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility));
    await tester.pump();

    expect(find.byIcon(Icons.visibility_off), findsOneWidget);
  });
}
