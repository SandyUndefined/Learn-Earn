import 'package:flutter_test/flutter_test.dart';
import 'package:learn_earn/main.dart';

void main() {
  testWidgets('renders the PRD-aligned home shell', (tester) async {
    await tester.pumpWidget(const LearnEarnApp());

    expect(find.text('Learn&Earn'), findsOneWidget);
    expect(find.text('Parent'), findsOneWidget);
    expect(find.text('Smart Spending', skipOffstage: false), findsOneWidget);
    expect(find.text('AI Mentor', skipOffstage: false), findsOneWidget);
  });
}
