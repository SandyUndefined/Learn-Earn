import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_earn/main.dart';

void main() {
  testWidgets('renders the onboarding-first app foundation', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LearnEarnApp()));

    expect(find.text('Learn&Earn'), findsOneWidget);
    expect(find.text('Story-first lessons'), findsOneWidget);
    expect(
      find.text('Create child account', skipOffstage: false),
      findsOneWidget,
    );
    expect(find.text('Parent setup', skipOffstage: false), findsOneWidget);
  });
}
