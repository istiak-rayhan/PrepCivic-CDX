import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../app/providers.dart';
import '../../app/session.dart';
import '../../data/billing/billing_client.dart';
import '../../data/billing/purchase_service.dart';
import '../../data/models/access_tier.dart';
import 'purchase_flow.dart';

/// Why some or all plans cannot be bought right now.
enum PaywallIssue {
  /// The store refused purchases on this device/account (not a network issue).
  billingNotAllowed,

  /// Identity or offerings could not be loaded (network, timeout, store).
  loadFailed,

  /// The offering loaded but one or more expected package IDs are missing.
  unavailable;

  String get messageKey => switch (this) {
    billingNotAllowed => 'premium.errors.billing_not_allowed',
    loadFailed => 'premium.errors.load_failed',
    unavailable => 'premium.errors.unavailable',
  };
}

enum PurchaseOutcome {
  success,

  /// The user closed the store sheet – stay silently.
  cancelled,

  /// Paid but the expected entitlement is not active (yet).
  pending,
  accountChanged,
  failed,

  /// Nothing to buy (loading, busy or package missing).
  unavailable;

  String? get messageKey => switch (this) {
    success || cancelled => null,
    pending => 'premium.messages.access_pending',
    accountChanged => 'premium.messages.account_changed',
    failed => 'premium.messages.payment_failed',
    unavailable => 'premium.messages.plan_unavailable',
  };
}

@immutable
class PaywallState {
  const PaywallState({
    this.loading = true,
    this.busy = false,
    this.packages = const {},
    this.selected = AccessTier.tenYear,
    this.issue,
  });

  /// Offerings are being fetched.
  final bool loading;

  /// A purchase or restore is running.
  final bool busy;

  /// Packages matched by their exact RevenueCat package ID.
  final Map<AccessTier, Package> packages;
  final AccessTier selected;
  final PaywallIssue? issue;

  Package? get selectedPackage => packages[selected];
  bool get canPurchase => !loading && !busy && selectedPackage != null;

  PaywallState copyWith({bool? busy, AccessTier? selected}) => PaywallState(
    loading: loading,
    busy: busy ?? this.busy,
    packages: packages,
    selected: selected ?? this.selected,
    issue: issue,
  );
}

/// Loads RevenueCat offerings and runs purchases/restores for the paywall.
/// Ported from the audited legacy SubscriptionScreen: packages are matched
/// only by [AccessTier.packageId] (never by price or order), prices come from
/// the store, and every purchase is verified against the expected
/// entitlement and the account that started it.
class PaywallController extends Notifier<PaywallState> {
  /// Default choice, then fallbacks when a package is missing.
  static const _preference = [
    AccessTier.tenYear,
    AccessTier.multiYear,
    AccessTier.nationality,
  ];

  int _generation = 0;

  BillingClient get _billing => ref.read(billingClientProvider);

  @override
  PaywallState build() {
    ref.onDispose(() => _generation++);
    scheduleMicrotask(load);
    return const PaywallState();
  }

  Future<void> load() async {
    if (!ref.mounted) return;
    final generation = ++_generation;
    final preferred = state.selected;
    state = PaywallState(selected: preferred, busy: state.busy);
    final billing = _billing;
    try {
      await billing.identify().timeout(billingTimeout);
      final offerings = await billing.offerings().timeout(billingTimeout);
      if (!ref.mounted || generation != _generation) return;
      final current = offerings.current;
      if (current == null) {
        debugPrint(
          'RevenueCat: no current offering. Available offering IDs: '
          '${offerings.all.keys.join(', ')}',
        );
      }
      final packages = <AccessTier, Package>{};
      for (final package in current?.availablePackages ?? const <Package>[]) {
        final tier = AccessTier.fromPackage(package.identifier);
        debugPrint(
          'RevenueCat package ${package.identifier}, '
          'product ${package.storeProduct.identifier}'
          '${tier == null ? ' (not an expected package ID – ignored)' : ''}',
        );
        if (tier != null) packages[tier] = package;
      }
      final selected = packages.containsKey(preferred)
          ? preferred
          : _preference.firstWhere(
              packages.containsKey,
              orElse: () => preferred,
            );
      state = PaywallState(
        loading: false,
        busy: state.busy,
        packages: packages,
        selected: selected,
        issue: packages.length < AccessTier.paid.length
            ? PaywallIssue.unavailable
            : null,
      );
    } catch (error) {
      debugPrint('RevenueCat offerings failed: $error');
      if (!ref.mounted || generation != _generation) return;
      state = PaywallState(
        loading: false,
        busy: state.busy,
        selected: preferred,
        issue: _billingNotAllowed(error)
            ? PaywallIssue.billingNotAllowed
            : PaywallIssue.loadFailed,
      );
    }
  }

  void select(AccessTier tier) {
    if (state.busy || !state.packages.containsKey(tier)) return;
    state = state.copyWith(selected: tier);
  }

  Future<PurchaseOutcome> purchase() async {
    final current = state;
    final package = current.selectedPackage;
    if (!current.canPurchase || package == null) {
      return PurchaseOutcome.unavailable;
    }
    final entitlement = current.selected.entitlement!;
    final billing = _billing;
    final session = ref.read(sessionProvider.notifier);
    final accountId = billing.accountId;
    state = current.copyWith(busy: true);
    try {
      await billing.identify().timeout(billingTimeout);
      if (billing.accountId != accountId) return PurchaseOutcome.accountChanged;
      final info = await billing.purchase(package);
      if (billing.accountId != accountId) return PurchaseOutcome.accountChanged;
      if (!info.entitlements.active.containsKey(entitlement)) {
        debugPrint(
          'Purchase returned without expected entitlement $entitlement; '
          'active: ${info.entitlements.active.keys}',
        );
        return PurchaseOutcome.pending;
      }
      await billing.mirror(info, accountId);
      // The highest active entitlement wins (e.g. an earlier bigger plan).
      session.applyTier(AccessTier.fromId(PurchaseService.tier(info)));
      return PurchaseOutcome.success;
    } on PlatformException catch (error) {
      final code = PurchasesErrorHelper.getErrorCode(error);
      debugPrint('RevenueCat purchase failed: $code; ${error.message}');
      return switch (code) {
        PurchasesErrorCode.purchaseCancelledError => PurchaseOutcome.cancelled,
        PurchasesErrorCode.paymentPendingError => PurchaseOutcome.pending,
        _ => PurchaseOutcome.failed,
      };
    } catch (error) {
      debugPrint('Purchase failed: $error');
      return PurchaseOutcome.failed;
    } finally {
      if (ref.mounted) state = state.copyWith(busy: false);
    }
  }

  Future<RestoreResult> restore() async {
    if (state.busy) return const RestoreResult(RestoreOutcome.failed);
    final billing = _billing;
    final session = ref.read(sessionProvider.notifier);
    state = state.copyWith(busy: true);
    try {
      final result = await restorePurchases(billing);
      if (result.outcome == RestoreOutcome.restored) {
        session.applyTier(result.tier);
      }
      return result;
    } finally {
      if (ref.mounted) state = state.copyWith(busy: false);
    }
  }

  static bool _billingNotAllowed(Object error) =>
      error is PlatformException &&
      PurchasesErrorHelper.getErrorCode(error) ==
          PurchasesErrorCode.purchaseNotAllowedError;
}

final paywallProvider =
    NotifierProvider.autoDispose<PaywallController, PaywallState>(
      PaywallController.new,
    );
