// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forecast_app/widgets/liquid_goal_card.dart';
import 'package:forecast_app/models/goal_model.dart';
import 'package:flutter_animate/flutter_animate.dart';

void main() {
  testWidgets('LiquidGoalCard smoke test', (WidgetTester tester) async {
    final goal = Goal(
      id: '1',
      title: 'Test Goal',
      targetAmount: 1000,
      currentAmount: 500,
      deadline: DateTime.now(),
      color: Colors.blue,
      icon: 'e57f',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LiquidGoalCard(goal: goal),
        ),
      ),
    );

    await tester.pump(); // Start animations
    await tester.pump(const Duration(seconds: 1)); // Advance time

    expect(find.text('Test Goal'), findsOneWidget);
    expect(find.byType(LiquidGoalCard), findsOneWidget);
  });
}
