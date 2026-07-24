import 'package:flutter_test/flutter_test.dart';
import 'package:scratchwin/data/datasources/demo_data.dart';
import 'package:scratchwin/data/repositories/lottery_repository.dart';

void main() {
  test('achat démo génère des tickets serveur-like', () async {
    DemoData.sessionActive = true;
    final before = DemoData.availableTickets.length;
    final repo = LotteryRepository(null);
    final result = await repo.purchaseTickets(
      gameId: DemoData.lotteryGames.first.id,
      quantity: 2,
      provider: 'orange_money',
    );
    expect(result.quantity, 2);
    expect(result.ticketIds.length, 2);
    expect(DemoData.availableTickets.length, before + 2);
  });

  test('retrait cash exige KYC en démo si non vérifié', () async {
    DemoData.user = DemoData.user.copyWith(kycStatus: 'none');
    final repo = LotteryRepository(null);
    expect(
      () => repo.requestCashWithdrawal(
        amountXof: 1000,
        provider: 'wave',
        destination: '+22670123456',
      ),
      throwsA(isA<Exception>()),
    );
    // restore
    DemoData.user = DemoData.user.copyWith(kycStatus: 'verified');
  });
}
