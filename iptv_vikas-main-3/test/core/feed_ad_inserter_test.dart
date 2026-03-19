import 'package:flutter_test/flutter_test.dart';
import 'package:quick_iptv_player/core/feed_ad_inserter.dart';

void main() {
  group('FeedAdInserter', () {
    test('calculates item count with ads every 8 items', () {
      expect(
        FeedAdInserter.itemCountWithAds(16, interval: 8, adsEnabled: true),
        18,
      );
    });

    test('identifies ad slots correctly', () {
      expect(FeedAdInserter.isAdIndex(8, interval: 8, adsEnabled: true), true);
      expect(FeedAdInserter.isAdIndex(7, interval: 8, adsEnabled: true), false);
    });

    test('maps visual index back to content index', () {
      expect(
        FeedAdInserter.contentIndexFor(9, interval: 8, adsEnabled: true),
        8,
      );
    });
  });
}
