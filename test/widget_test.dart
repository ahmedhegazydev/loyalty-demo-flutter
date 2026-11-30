import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_demo_flutter/data/fake_loyalty_repository.dart';
import 'package:loyalty_demo_flutter/data/loyalty_repository.dart';

void main() {
  test('a receipt adds points once, and 50 points give a 10% coupon', () {
    final repo = FakeLoyaltyRepository();

    expect(repo.claimReceipt('T0401000000004'), isA<ReceiptAdded>());
    expect(repo.points(), 12);
    expect(repo.claimReceipt('T0401000000004'), isA<ReceiptAlreadyClaimed>());

    repo.claimReceipt('T0401000000005');
    final last = repo.claimReceipt('T0401000000006') as ReceiptAdded;
    expect(last.newCoupon?.code, 'WL-10-0001');
    expect(repo.points(), 5);

    expect(repo.redeemCoupon('WL-10-0001'), isA<CouponRedeemed>());
    expect(repo.redeemCoupon('WL-10-0001'), isA<CouponAlreadyUsed>());
  });
}
