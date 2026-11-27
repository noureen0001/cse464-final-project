import 'package:eventnest/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows setup instructions before Firebase is configured',
      (tester) async {
    await tester.pumpWidget(const EventNestApp());
    expect(find.text('Welcome to EventNest'), findsOneWidget);
    expect(find.textContaining('flutterfire configure'), findsOneWidget);
  });
}
