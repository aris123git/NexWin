import 'package:flutter_test/flutter_test.dart';
import 'package:scratchwin/data/datasources/demo_data.dart';

void main() {
  test('demo scratch retourne un ScratchResult valide', () {
    final result = DemoData.demoScratch('tkt-001');
    expect(result.ticketId, 'tkt-001');
    expect(result.message, isNotNull);
    if (result.isWinner) {
      expect(result.reward, isNotNull);
      expect(result.reward!.name, isNotEmpty);
    }
  });

  test('données démo exposent des tickets assignés', () {
    expect(DemoData.availableTickets, isNotEmpty);
    expect(
      DemoData.availableTickets.every((t) => t.isAvailable),
      isTrue,
    );
  });
}
