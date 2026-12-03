import 'package:flutter_test/flutter_test.dart';
import 'package:i24h_native/app.dart';

void main() {
  testWidgets('I24H démarre sur le premier écran d’accueil', (tester) async {
    await tester.pumpWidget(const I24HApp());
    expect(find.text('Votre radio. Votre moment.'), findsOneWidget);
    expect(find.text('Continuer'), findsOneWidget);
  });
}
