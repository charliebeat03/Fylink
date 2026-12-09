import 'package:flutter_test/flutter_test.dart';
import 'package:fylink/main.dart';

void main() {
  testWidgets('Fylink home screen renders the connection empty state', (tester) async {
    await tester.pumpWidget(const FylinkApp());
    expect(find.text('Fylink'), findsOneWidget);
    expect(find.text('Todavía no hay dispositivos'), findsOneWidget);
    expect(find.text('Transferencias'), findsOneWidget);
    expect(find.text('0 activas'), findsOneWidget);
  });
}
