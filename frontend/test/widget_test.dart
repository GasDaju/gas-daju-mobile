
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/main.dart';

void main() {
  testWidgets('Gas Daju opens Login page', (WidgetTester tester) async {
    await tester.pumpWidget(const GasDaju());

    expect(find.text('GasDaju'), findsOneWidget);
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Phone Number'), findsOneWidget);
  });
}
