import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'state/loyalty_controller.dart';
import 'ui/screens.dart';

void main() => runApp(const ProviderScope(child: LoyaltyApp()));

class LoyaltyApp extends ConsumerWidget {
  const LoyaltyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final screen = ref.watch(loyaltyProvider.select((s) => s.screen));
    return MaterialApp(
      title: 'نقاطي',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: teal, useMaterial3: true),
      // Arabic first: the whole app lays out right to left
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: switch (screen) {
        AppScreen.login => const LoginScreen(),
        AppScreen.home => const HomeScreen(),
        AppScreen.cashier => const CashierScreen(),
      },
    );
  }
}
