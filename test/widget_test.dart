import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scratchwin/app.dart';
import 'package:scratchwin/data/datasources/demo_data.dart';

void main() {
  setUp(() {
    DemoData.sessionActive = false;
  });

  testWidgets('ScratchWin démarre sur l\'écran auth', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: ScratchWinApp()),
    );
    await tester.pumpAndSettle();

    expect(find.text('ScratchWin'), findsWidgets);
    expect(find.textContaining('Continuer en mode démo'), findsOneWidget);
  });

  testWidgets('Mode démo authentifie et ouvre l\'accueil', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: ScratchWinApp()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continuer en mode démo'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Bonjour'), findsOneWidget);
    expect(find.text('Gratter maintenant'), findsOneWidget);
  });
}
