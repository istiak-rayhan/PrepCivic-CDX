/// Paid access tiers. The string IDs are the values PurchaseService returns
/// and mirrors to Firestore (`subscription_tier`); RevenueCat entitlements and
/// package IDs are listed in AUDIT.md and must not be guessed.
enum AccessTier {
  free('free', null, null),
  multiYear('2_years', 'pkg_2_4_year', 'access_basic'),
  tenYear('10_years', 'pkg_10_year', 'access_pro'),
  nationality('nationality', 'pkg_nationality', 'access_max');

  const AccessTier(this.id, this.packageId, this.entitlement);

  final String id;
  final String? packageId;
  final String? entitlement;

  bool get isPaid => this != AccessTier.free;

  static AccessTier fromId(String? id) => AccessTier.values.firstWhere(
    (t) => t.id == id,
    orElse: () => AccessTier.free,
  );

  static AccessTier? fromPackage(String packageId) {
    for (final t in AccessTier.values) {
      if (t.packageId == packageId) return t;
    }
    return null;
  }

  static const paid = [multiYear, tenYear, nationality];
}
