import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';

import '../../data/billing/billing_client.dart';
import '../../data/billing/purchase_service.dart';
import '../../data/models/access_tier.dart';

/// Store calls that can hang (identity, offerings) give up after this.
const billingTimeout = Duration(seconds: 20);

/// Translation key fragment for a paid tier (`premium.plans.<key>.*`).
String planKey(AccessTier tier) => switch (tier) {
  AccessTier.multiYear => 'multi_year',
  AccessTier.tenYear => 'ten_year',
  _ => 'nationality',
};

/// Localised plan name ("10-year card").
String planTitle(AccessTier tier) =>
    'premium.plans.${planKey(tier)}.title'.tr();

enum RestoreOutcome { restored, nothingFound, accountChanged, failed }

@immutable
class RestoreResult {
  const RestoreResult(this.outcome, [this.tier = AccessTier.free]);
  final RestoreOutcome outcome;

  /// Highest tier RevenueCat reported (only meaningful when [restored]).
  final AccessTier tier;

  /// Translation key of the message shown to the user.
  String get messageKey => switch (outcome) {
    RestoreOutcome.restored => 'premium.messages.restore_success',
    RestoreOutcome.nothingFound => 'premium.messages.restore_empty',
    RestoreOutcome.accountChanged => 'premium.messages.account_changed',
    RestoreOutcome.failed => 'premium.messages.restore_failed',
  };
}

/// Restores store purchases for the current identity. Shared by the paywall
/// and Settings so both follow the audited rules: identity is synchronised
/// first, the result is discarded if the signed-in account changed while the
/// store call was running, and the highest active entitlement wins.
Future<RestoreResult> restorePurchases(BillingClient billing) async {
  final accountId = billing.accountId;
  try {
    await billing.identify().timeout(billingTimeout);
    if (billing.accountId != accountId) {
      return const RestoreResult(RestoreOutcome.accountChanged);
    }
    final info = await billing.restore();
    if (billing.accountId != accountId) {
      return const RestoreResult(RestoreOutcome.accountChanged);
    }
    await billing.mirror(info, accountId);
    final tier = AccessTier.fromId(PurchaseService.tier(info));
    return tier.isPaid
        ? RestoreResult(RestoreOutcome.restored, tier)
        : const RestoreResult(RestoreOutcome.nothingFound);
  } catch (error) {
    debugPrint('RevenueCat restore failed: $error');
    return const RestoreResult(RestoreOutcome.failed);
  }
}
