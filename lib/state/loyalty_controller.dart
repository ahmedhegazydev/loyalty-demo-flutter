import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/fake_loyalty_repository.dart';
import '../data/loyalty_repository.dart';

enum AppScreen { login, home, cashier }

class LoyaltyState {
  const LoyaltyState({
    this.screen = AppScreen.login,
    this.phone = '',
    this.otpSent = false,
    this.loginError,
    this.points = 0,
    this.rules = const LoyaltyRules(),
    this.history = const [],
    this.coupons = const [],
    this.message,
    this.messageIsError = false,
    this.cashierMessage,
    this.cashierOk = false,
  });

  final AppScreen screen;
  final String phone;
  final bool otpSent;
  final String? loginError;
  final int points;
  final LoyaltyRules rules;
  final List<ClaimedReceipt> history;
  final List<Coupon> coupons;
  final String? message;
  final bool messageIsError;
  final String? cashierMessage;
  final bool cashierOk;

  LoyaltyState copyWith({
    AppScreen? screen,
    String? phone,
    bool? otpSent,
    String? Function()? loginError,
    int? points,
    List<ClaimedReceipt>? history,
    List<Coupon>? coupons,
    String? Function()? message,
    bool? messageIsError,
    String? Function()? cashierMessage,
    bool? cashierOk,
  }) {
    return LoyaltyState(
      screen: screen ?? this.screen,
      phone: phone ?? this.phone,
      otpSent: otpSent ?? this.otpSent,
      loginError: loginError != null ? loginError() : this.loginError,
      points: points ?? this.points,
      rules: rules,
      history: history ?? this.history,
      coupons: coupons ?? this.coupons,
      message: message != null ? message() : this.message,
      messageIsError: messageIsError ?? this.messageIsError,
      cashierMessage: cashierMessage != null ? cashierMessage() : this.cashierMessage,
      cashierOk: cashierOk ?? this.cashierOk,
    );
  }
}

final loyaltyRepositoryProvider = Provider<LoyaltyRepository>((ref) => FakeLoyaltyRepository());

final loyaltyProvider = NotifierProvider<LoyaltyController, LoyaltyState>(LoyaltyController.new);

class LoyaltyController extends Notifier<LoyaltyState> {
  LoyaltyRepository get _repository => ref.read(loyaltyRepositoryProvider);

  @override
  LoyaltyState build() => LoyaltyState(rules: ref.read(loyaltyRepositoryProvider).rules);

  void onPhoneChanged(String phone) => state = state.copyWith(phone: phone, loginError: () => null);

  void sendOtp() {
    state = _repository.sendOtp(state.phone)
        ? state.copyWith(otpSent: true, loginError: () => null)
        : state.copyWith(loginError: () => 'اكتب رقم موبايل صحيح');
  }

  void verifyOtp(String code) {
    if (_repository.verifyOtp(state.phone, code)) {
      state = state.copyWith(screen: AppScreen.home, loginError: () => null);
      _refresh();
    } else {
      state = state.copyWith(loginError: () => 'الكود غير صحيح');
    }
  }

  void claimReceipt(String receiptNumber) {
    final (text, isError) = switch (_repository.claimReceipt(receiptNumber)) {
      ReceiptAdded(:final receipt, :final pointsEarned, :final newCoupon) => (
          'تمت إضافة $pointsEarned نقطة من إيصال ${receipt.receiptNumber}'
              '${newCoupon != null ? ' 🎉 وحصلت على كوبون خصم ${newCoupon.discountPercent}%' : ''}',
          false,
        ),
      ReceiptAlreadyClaimed() => ('الإيصال ده اتسجل قبل كده', true),
      ReceiptNotFound() => ('الإيصال ده مش موجود في سيستم المحل', true),
    };
    state = state.copyWith(message: () => text, messageIsError: isError);
    _refresh();
  }

  void onBarcodeNotFound() =>
      state = state.copyWith(message: () => 'مقدرناش نقرا الباركود، جرّب صورة أوضح', messageIsError: true);

  void onScanFailed(String reason) =>
      state = state.copyWith(message: () => 'حصلت مشكلة في قراءة الباركود: $reason', messageIsError: true);

  void dismissMessage() => state = state.copyWith(message: () => null);

  void openCashier() => state = state.copyWith(screen: AppScreen.cashier, cashierMessage: () => null);

  void openHome() {
    state = state.copyWith(screen: AppScreen.home);
    _refresh();
  }

  void redeem(String code) {
    final (text, ok) = switch (_repository.redeemCoupon(code)) {
      CouponRedeemed(:final coupon) => ('كوبون صالح ✅ طبّق خصم ${coupon.discountPercent}% على الفاتورة', true),
      CouponAlreadyUsed() => ('الكوبون ده اتستخدم قبل كده', false),
      CouponInvalid() => ('الكوبون غير صحيح', false),
    };
    state = state.copyWith(cashierMessage: () => text, cashierOk: ok);
  }

  void _refresh() {
    state = state.copyWith(
      points: _repository.points(),
      history: _repository.history(),
      coupons: _repository.coupons(),
    );
  }
}
