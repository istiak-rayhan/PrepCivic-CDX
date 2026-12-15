import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:prepcivic_app/app/providers.dart';
import 'package:prepcivic_app/app/routes.dart';
import 'package:prepcivic_app/app/session.dart';
import 'package:prepcivic_app/core/widgets/ui.dart';
import 'package:prepcivic_app/data/models/access_tier.dart';
import 'package:prepcivic_app/features/premium/paywall_screen.dart';
import 'package:prepcivic_app/features/premium/purchase_success_screen.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../support/fakes.dart';
import '../../support/pump_app.dart';

/// Pumps a minimal router: "/" shows "Open", the paywall is pushed on top
/// and its success route is the real [PurchaseSuccessScreen].
Future<GoRouter> openPaywall(
  WidgetTester tester,
  MemoryBilling billing, {
  Size size = const Size(390, 844),
  double textScale = 1,
  Locale locale = const Locale('en'),
}) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Center(child: Text('Open'))),
      ),
      GoRoute(
        path: Routes.paywall,
        builder: (_, _) => const PaywallScreen(),
      ),
      GoRoute(
        path: Routes.purchaseSuccess,
        builder: (_, _) => const PurchaseSuccessScreen(),
      ),
    ],
  );
  addTearDown(router.dispose);
  await pumpScreen(
    tester,
    Router.withConfig(config: router),
    size: size,
    textScale: textScale,
    locale: locale,
    overrides: [
      billingClientProvider.overrideWithValue(billing),
      sessionRepositoryProvider.overrideWithValue(
        MemorySessions(null, guest: true),
      ),
    ],
  );
  router.push(Routes.paywall);
  await tester.pumpAndSettle();
  return router;
}

AppButton purchaseButton(WidgetTester tester) =>
    tester.widget<AppButton>(find.byKey(PaywallScreen.purchaseButtonKey));

Future<void> tapPurchase(WidgetTester tester) async {
  final button = find.byKey(PaywallScreen.purchaseButtonKey);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> tapRetry(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Try again'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Try again'));
  await tester.pumpAndSettle();
}

AccessTier sessionTier(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(MaterialApp)),
).read(sessionProvider).tier;

void main() {
  testWidgets(
    'small screen with enlarged text keeps purchase and restore reachable',
    (tester) async {
      final billing = MemoryBilling(offering([plan('pkg_2_4_year')]));
      await openPaywall(
        tester,
        billing,
        size: const Size(320, 568),
        textScale: 1.8,
      );
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(PaywallScreen.restoreButtonKey));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Unlock for 29,99 €'), findsOneWidget);
      await tapPurchase(tester);
      expect(billing.purchases, 1);
      expect(find.text('Welcome to Premium!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the 10-year plan is selected by default and purchased', (
    tester,
  ) async {
    final billing = MemoryBilling(
      offering([
        plan('pkg_2_4_year'),
        plan('pkg_10_year'),
        plan('pkg_nationality'),
      ]),
    )..info = customer('access_pro');
    await openPaywall(tester, billing);
    final ten = tester.widget<PlanCard>(
      find.byWidgetPredicate(
        (w) => w is PlanCard && w.tier == AccessTier.tenYear,
      ),
    );
    expect(ten.selected, isTrue);
    expect(ten.badge, 'Most popular');
    expect(find.text('Try again'), findsNothing);
    await tapPurchase(tester);
    expect(billing.mirroredTier, '10_years');
    expect(sessionTier(tester), AccessTier.tenYear);
    expect(find.text('Welcome to Premium!'), findsOneWidget);
    expect(find.textContaining('10-year card'), findsOneWidget);
  });

  testWidgets(
    'unavailable device billing gives store guidance instead of a connection error',
    (tester) async {
      final billing = MemoryBilling(const Offerings({}))
        ..billingUnavailable = true;
      await openPaywall(tester, billing);
      expect(find.textContaining('Check your store sign-in'), findsOneWidget);
      expect(find.textContaining('Check your connection'), findsNothing);
      expect(purchaseButton(tester).onPressed, isNull);
      billing.billingUnavailable = false;
      billing.data = offering([plan('pkg_2_4_year')]);
      await tapRetry(tester);
      expect(find.text('29,99 €'), findsOneWidget);
      expect(purchaseButton(tester).onPressed, isNotNull);
    },
  );

  testWidgets(
    'empty offering disables payment; retry recovers and uses store price',
    (tester) async {
      final billing = MemoryBilling(const Offerings({}));
      await openPaywall(tester, billing);
      expect(purchaseButton(tester).onPressed, isNull);
      expect(find.text('€30'), findsNothing);
      billing.data = offering([plan('pkg_2_4_year')]);
      await tapRetry(tester);
      expect(find.text('29,99 €'), findsOneWidget);
      expect(purchaseButton(tester).onPressed, isNotNull);
      await tapPurchase(tester);
      expect(billing.purchases, 1);
      expect(billing.mirroredTier, '2_years');
      expect(sessionTier(tester), AccessTier.multiYear);
      expect(find.text('Welcome to Premium!'), findsOneWidget);
    },
  );

  testWidgets(
    'unknown package IDs stay unavailable instead of pretending to load',
    (tester) async {
      await openPaywall(tester, MemoryBilling(offering([plan('wrong_id')])));
      expect(purchaseButton(tester).onPressed, isNull);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('29,99 €'), findsNothing);
    },
  );

  testWidgets(
    'a purchase without the expected entitlement explains pending access',
    (tester) async {
      final billing = MemoryBilling(offering([plan('pkg_2_4_year')]))
        ..info = customer();
      await openPaywall(tester, billing);
      await tapPurchase(tester);
      expect(billing.purchases, 1);
      expect(billing.mirrors, 0);
      expect(find.textContaining('Do not pay again'), findsOneWidget);
      expect(find.byType(PaywallScreen), findsOneWidget);
      expect(sessionTier(tester), AccessTier.free);
    },
  );

  testWidgets('restore mirrors the highest tier and unlocks guest access', (
    tester,
  ) async {
    final billing = MemoryBilling(const Offerings({}))
      ..info = customer('access_max');
    await openPaywall(tester, billing);
    await tester.tap(find.byKey(PaywallScreen.restoreButtonKey));
    await tester.pumpAndSettle();
    expect(billing.mirroredTier, 'nationality');
    expect(find.text('Open'), findsOneWidget);
    expect(sessionTier(tester), AccessTier.nationality);
  });

  testWidgets(
    'cancelled purchases stay on the paywall without an error alert',
    (tester) async {
      final billing = MemoryBilling(offering([plan('pkg_2_4_year')]))
        ..cancel = true;
      await openPaywall(tester, billing);
      await tapPurchase(tester);
      expect(billing.purchases, 1);
      expect(find.byType(PaywallScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(billing.mirrors, 0);
    },
  );

  testWidgets('French copy and store price render on the paywall', (
    tester,
  ) async {
    final billing = MemoryBilling(offering([plan('pkg_2_4_year')]));
    await openPaywall(tester, billing, locale: const Locale('fr'));
    expect(find.text('Débloquer pour 29,99 €'), findsOneWidget);
    expect(find.text('Restaurer'), findsOneWidget);
  });
}
