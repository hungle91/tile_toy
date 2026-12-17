import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/core/monetization/tcf_consent.dart';

/// A purpose consent string with consent for exactly [purposes].
String purposes(Set<int> purposes) =>
    [for (var p = 1; p <= 11; p++) purposes.contains(p) ? '1' : '0'].join();

void main() {
  test('without GDPR, analytics needs no TCF consent', () {
    expect(tcfAllowsAnalytics(gdprApplies: 0, purposeConsents: ''), isTrue);
    expect(tcfAllowsAnalytics(gdprApplies: null, purposeConsents: null), isTrue);
  });

  test('under GDPR, consent to purposes 1, 8 and 10 allows analytics', () {
    expect(
      tcfAllowsAnalytics(gdprApplies: 1, purposeConsents: purposes({1, 8, 10})),
      isTrue,
    );
    expect(
      tcfAllowsAnalytics(
        gdprApplies: 1,
        purposeConsents: purposes({for (var p = 1; p <= 11; p++) p}),
      ),
      isTrue,
    );
  });

  test('under GDPR, a refusal or a missing purpose keeps analytics off', () {
    for (final given in [<int>{}, {1, 8}, {1, 10}, {8, 10}, {2, 3, 4, 7, 9}]) {
      expect(
        tcfAllowsAnalytics(gdprApplies: 1, purposeConsents: purposes(given)),
        isFalse,
        reason: 'consent to $given',
      );
    }
  });

  test('under GDPR, a missing or short consent string keeps analytics off', () {
    expect(tcfAllowsAnalytics(gdprApplies: 1, purposeConsents: null), isFalse);
    expect(tcfAllowsAnalytics(gdprApplies: 1, purposeConsents: ''), isFalse);
    expect(
      tcfAllowsAnalytics(gdprApplies: 1, purposeConsents: '1111111'),
      isFalse,
    );
  });
}
