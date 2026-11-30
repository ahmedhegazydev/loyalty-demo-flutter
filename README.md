# Loyalty Demo (Flutter)

Customer loyalty demo for a store running LS Central on Microsoft Dynamics 365 Business Central.
Customers scan the barcode on their POS receipt, earn points, and get a discount coupon with a barcode; the cashier checks the coupon in cashier mode.

## Stack
- Flutter, Material 3, Riverpod (Notifier) for state
- ML Kit barcode scanning on the receipt photo (`image_picker`), `barcode_widget` for the coupon barcode
- `LoyaltyRepository` interface: `FakeLoyaltyRepository` now, a Business Central backed implementation later
- Arabic first, right-to-left layout

## Run
```
flutter test
flutter build apk --release --obfuscate --split-debug-info=build/debug-info --target-platform android-arm64
```
The release is signed with a key kept outside the repo (`~/.config/loyalty-demo`). Demo OTP: `1234`. Sample receipts: `T0401000000004` to `T0401000000007`.
