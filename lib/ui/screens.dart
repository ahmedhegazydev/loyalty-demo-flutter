import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart' show BarcodeScanner, InputImage;
import 'package:image_picker/image_picker.dart';

import '../data/fake_loyalty_repository.dart';
import '../data/loyalty_repository.dart';
import '../state/loyalty_controller.dart';

const teal = Color(0xFF0F766E);

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(loyaltyProvider);
    final controller = ref.read(loyaltyProvider.notifier);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.stars, color: teal, size: 64),
                const SizedBox(height: 8),
                const Text('برنامج الولاء', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                const Text('اجمع نقاط مع كل شراء، واكسب كوبونات خصم', style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 32),
                TextField(
                  onChanged: controller.onPhoneChanged,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'رقم الموبايل', border: OutlineInputBorder()),
                ),
                if (state.otpSent) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'كود التحقق (SMS)',
                      helperText: 'ديمو: الكود ${FakeLoyaltyRepository.demoOtp}',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
                if (state.loginError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(state.loginError!, style: const TextStyle(color: Colors.red)),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: () => state.otpSent ? controller.verifyOtp(_code.text) : controller.sendOtp(),
                    child: Text(state.otpSent ? 'تسجيل الدخول' : 'إرسال كود التحقق'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _scanReceipt(WidgetRef ref) async {
    final controller = ref.read(loyaltyProvider.notifier);
    final photo = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (photo == null) return;
    final scanner = BarcodeScanner();
    try {
      final barcodes = await scanner.processImage(InputImage.fromFilePath(photo.path));
      final text = barcodes.isEmpty ? null : barcodes.first.rawValue;
      text != null ? controller.claimReceipt(text) : controller.onBarcodeNotFound();
    } catch (error) {
      controller.onScanFailed(error.toString());
    } finally {
      scanner.close();
    }
  }

  Future<void> _enterManually(BuildContext context, WidgetRef ref) async {
    final input = TextEditingController();
    final number = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('رقم الإيصال'),
        content: TextField(
          controller: input,
          decoration: const InputDecoration(labelText: 'الرقم المكتوب تحت الباركود'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(context, input.text), child: const Text('إضافة')),
        ],
      ),
    );
    if (number != null) ref.read(loyaltyProvider.notifier).claimReceipt(number);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(loyaltyProvider);
    final controller = ref.read(loyaltyProvider.notifier);

    ref.listen(loyaltyProvider.select((s) => s.message), (_, message) {
      if (message == null) return;
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(ref.read(loyaltyProvider).messageIsError ? 'تنبيه' : 'تم بنجاح'),
          content: Text(message),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('تمام'))],
        ),
      ).then((_) => controller.dismissMessage());
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('نقاطي'),
        backgroundColor: teal,
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: controller.openCashier, icon: const Icon(Icons.point_of_sale), tooltip: 'وضع الكاشير'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _PointsCard(state: state),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: () => _scanReceipt(ref),
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('امسح الإيصال'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => _enterManually(context, ref),
                    child: const Text('إدخال رقم الإيصال'),
                  ),
                ),
              ),
            ],
          ),
          if (state.coupons.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('كوبوناتي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            for (final coupon in state.coupons) CouponCard(coupon: coupon),
          ],
          if (state.history.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('إيصالاتي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            for (final item in state.history) _ReceiptTile(item: item),
          ],
        ],
      ),
    );
  }
}

class _PointsCard extends StatelessWidget {
  const _PointsCard({required this.state});

  final LoyaltyState state;

  @override
  Widget build(BuildContext context) {
    final goal = state.rules.pointsForCoupon;
    final left = (goal - state.points).clamp(0, goal);
    return Card(
      color: teal,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('رصيد نقاطك', style: TextStyle(color: Colors.white70)),
            Text('${state.points} نقطة', style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: (state.points / goal).clamp(0, 1).toDouble(),
              color: Colors.white,
              backgroundColor: Colors.white30,
              minHeight: 8,
            ),
            const SizedBox(height: 8),
            Text(
              'باقي $left نقطة على كوبون خصم ${state.rules.discountPercent}% • كل 1 دينار = ${state.rules.pointsPerCurrencyUnit} نقطة',
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReceiptTile extends StatelessWidget {
  const _ReceiptTile({required this.item});

  final ClaimedReceipt item;

  @override
  Widget build(BuildContext context) {
    final r = item.receipt;
    return Card(
      child: ListTile(
        title: Text(r.receiptNumber),
        subtitle: Text('${r.store} • ${r.date}'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('${r.amount.toStringAsFixed(2)} ${r.currency}'),
            Text('+${item.pointsEarned} نقطة', style: const TextStyle(color: teal, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class CouponCard extends StatelessWidget {
  const CouponCard({super.key, required this.coupon});

  final Coupon coupon;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              'خصم ${coupon.discountPercent}%',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: coupon.used ? Colors.grey : teal),
            ),
            Text(coupon.used ? 'اتستخدم' : 'اعرض الباركود ده للكاشير', style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 8),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(8),
              child: BarcodeWidget(barcode: Barcode.code128(), data: coupon.code, height: 90, drawText: false),
            ),
            Text(coupon.code, style: const TextStyle(fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

class CashierScreen extends ConsumerStatefulWidget {
  const CashierScreen({super.key});

  @override
  ConsumerState<CashierScreen> createState() => _CashierScreenState();
}

class _CashierScreenState extends ConsumerState<CashierScreen> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(loyaltyProvider);
    final controller = ref.read(loyaltyProvider.notifier);
    return Scaffold(
      appBar: AppBar(
        title: const Text('وضع الكاشير'),
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: Colors.white,
        leading: TextButton(
          onPressed: controller.openHome,
          child: const Text('رجوع', style: TextStyle(color: Colors.white)),
        ),
        leadingWidth: 72,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('امسح باركود الكوبون أو اكتب الكود', style: TextStyle(fontSize: 18)),
            const SizedBox(height: 12),
            TextField(
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
              decoration: const InputDecoration(labelText: 'كود الكوبون', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 52,
              child: FilledButton(onPressed: () => controller.redeem(_code.text), child: const Text('تحقق من الكوبون')),
            ),
            if (state.cashierMessage != null) ...[
              const SizedBox(height: 12),
              Card(
                color: state.cashierOk ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(state.cashierMessage!, style: const TextStyle(fontSize: 17)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
