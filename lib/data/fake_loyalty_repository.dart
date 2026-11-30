import 'loyalty_repository.dart';

/// Demo data until the store's Business Central is connected.
/// The first receipt matches the real sample receipt (T0401000000004, 12.73 LYD).
class FakeLoyaltyRepository implements LoyaltyRepository {
  static const demoOtp = '1234';

  @override
  final LoyaltyRules rules = const LoyaltyRules();

  final Map<String, Receipt> _posSales = {
    for (final r in const [
      Receipt('T0401000000004', 'الفرع الرئيسي', '24/11/2026', 12.73),
      Receipt('T0401000000005', 'الفرع الرئيسي', '25/11/2026', 25.50),
      Receipt('T0401000000006', 'الفرع الرئيسي', '27/11/2026', 18.00),
      Receipt('T0401000000007', 'الفرع الرئيسي', '28/11/2026', 40.00),
    ])
      r.receiptNumber: r,
  };

  final List<ClaimedReceipt> _claimed = [];
  final List<Coupon> _coupons = [];
  int _balance = 0;
  int _couponSequence = 1;

  @override
  bool sendOtp(String phone) => phone.replaceAll(RegExp(r'\D'), '').length >= 9;

  // Demo code; the real app sends it through the store's SMS service
  @override
  bool verifyOtp(String phone, String code) => code == demoOtp;

  @override
  int points() => _balance;

  @override
  List<ClaimedReceipt> history() => _claimed.reversed.toList();

  @override
  List<Coupon> coupons() => _coupons.reversed.toList();

  @override
  ClaimResult claimReceipt(String receiptNumber) {
    final number = receiptNumber.trim().toUpperCase();
    if (_claimed.any((c) => c.receipt.receiptNumber == number)) return ReceiptAlreadyClaimed();
    final receipt = _posSales[number];
    if (receipt == null) return ReceiptNotFound();

    final earned = receipt.amount.floor() * rules.pointsPerCurrencyUnit;
    _claimed.add(ClaimedReceipt(receipt, earned));
    _balance += earned;

    Coupon? coupon;
    if (_balance >= rules.pointsForCoupon) {
      _balance -= rules.pointsForCoupon;
      final code = 'WL-${rules.discountPercent.toString().padLeft(2, '0')}-${(_couponSequence++).toString().padLeft(4, '0')}';
      coupon = Coupon(code, rules.discountPercent);
      _coupons.add(coupon);
    }
    return ReceiptAdded(receipt, earned, coupon);
  }

  @override
  RedeemResult redeemCoupon(String code) {
    final index = _coupons.indexWhere((c) => c.code == code.trim().toUpperCase());
    if (index == -1) return CouponInvalid();
    final coupon = _coupons[index];
    if (coupon.used) return CouponAlreadyUsed();
    _coupons[index] = coupon.markUsed();
    return CouponRedeemed(coupon);
  }
}
