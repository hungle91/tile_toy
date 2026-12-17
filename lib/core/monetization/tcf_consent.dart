/// The IAB TCF purposes whose consent Firebase Analytics and Crashlytics
/// need where GDPR applies: 1, store and/or access information on a device
/// (the installation IDs); 8, measure content performance (the gameplay
/// events); 10, develop and improve services (the crash reports).
///
/// Google maps no TCF purpose to `analytics_storage`
/// (developers.google.com/tag-platform/security/guides/implement-TCF-strings,
/// read 2026-12-17), so these are our choice. Only consent counts, not
/// legitimate interest, because the Privacy Policy promises collection only
/// with consent.
const analyticsPurposes = [1, 8, 10];

/// Whether the TCF data the consent form stored allows analytics.
/// [gdprApplies] and [purposeConsents] are the values of `IABTCF_gdprApplies`
/// and `IABTCF_PurposeConsents`, null when absent. Without GDPR no TCF
/// consent is needed.
bool tcfAllowsAnalytics({
  required int? gdprApplies,
  required String? purposeConsents,
}) {
  if (gdprApplies != 1) return true;
  final given = purposeConsents ?? '';
  return analyticsPurposes.every(
    (purpose) => given.length >= purpose && given[purpose - 1] == '1',
  );
}
