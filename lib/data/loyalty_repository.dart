/// A sale read from the POS (LS Central / Business Central) by its receipt number.
class Receipt {
  const Receipt(this.receiptNumber, this.store, this.date, this.amount, {this.currency = 'LYD'});

  final String receiptNumber;
  final String store;
  final String date;
  final double amount;
  final String currency;
}

class Coupon {
  const Coupon(this.code, this.discountPercent, {this.used = false});

  final String code;
  final int discountPercent;
  final bool used;

  Coupon markUsed() => Coupon(code, discountPercent, used: true);
}

/// Loyalty rules the store owner sets from the admin panel.
class LoyaltyRules {
  const LoyaltyRules({this.pointsPerCurrencyUnit = 1, this.pointsForCoupon = 50, this.discountPercent = 10});

  final int pointsPerCurrencyUnit;
  final int pointsForCoupon;
  final int discountPercent;
}

class ClaimedReceipt {
  const ClaimedReceipt(this.receipt, this.pointsEarned);

  final Receipt receipt;
  final int pointsEarned;
}

sealed class ClaimResult {}

class ReceiptAdded extends ClaimResult {
  ReceiptAdded(this.receipt, this.pointsEarned, this.newCoupon);

  final Receipt receipt;
  final int pointsEarned;
  final Coupon? newCoupon;
}

class ReceiptAlreadyClaimed extends ClaimResult {}

class ReceiptNotFound extends ClaimResult {}

sealed class RedeemResult {}

class CouponRedeemed extends RedeemResult {
  CouponRedeemed(this.coupon);

  final Coupon coupon;
}

class CouponAlreadyUsed extends RedeemResult {}

class CouponInvalid extends RedeemResult {}

/// The app only talks to this interface. The demo uses FakeLoyaltyRepository;
/// the real app swaps in an implementation that calls our backend, which reads
/// the sale from Business Central (OData web service) on the store's server.
abstract interface class LoyaltyRepository {
  LoyaltyRules get rules;
  bool sendOtp(String phone);
  bool verifyOtp(String phone, String code);
  int points();
  List<ClaimedReceipt> history();
  List<Coupon> coupons();
  ClaimResult claimReceipt(String receiptNumber);
  RedeemResult redeemCoupon(String code);
}
