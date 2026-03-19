class FeedAdInserter {
  const FeedAdInserter._();

  static int itemCountWithAds(
    int contentCount, {
    int interval = 8,
    bool adsEnabled = true,
  }) {
    if (!adsEnabled || contentCount <= 0) {
      return contentCount;
    }
    return contentCount + (contentCount ~/ interval);
  }

  static bool isAdIndex(
    int index, {
    int interval = 8,
    bool adsEnabled = true,
  }) {
    if (!adsEnabled || index <= 0) {
      return false;
    }
    return (index + 1) % (interval + 1) == 0;
  }

  static int contentIndexFor(
    int index, {
    int interval = 8,
    bool adsEnabled = true,
  }) {
    if (!adsEnabled) {
      return index;
    }
    return index - (index ~/ (interval + 1));
  }
}
