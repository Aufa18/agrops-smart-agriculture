import 'package:agrops/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Agrops membuka halaman login', (tester) async {
    await tester.pumpWidget(const AgropsApp());
    expect(find.text('Agrops'), findsOneWidget);
    expect(find.text('Masuk'), findsWidgets);
  });
}
