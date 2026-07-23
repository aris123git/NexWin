import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scratchwin/app.dart';

void main() {
  testWidgets('ScratchWin démarre sur l\'écran auth', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: ScratchWinApp()),
    );
    await tester.pumpAndSettle();

    expect(find.text('ScratchWin'), findsWidgets);
    expect(find.textContaining('Continuer en mode démo'), findsOneWidget);
  });
}
