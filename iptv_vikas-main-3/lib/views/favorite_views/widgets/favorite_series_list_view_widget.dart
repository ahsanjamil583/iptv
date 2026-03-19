import 'package:flutter/material.dart';
import 'package:quick_iptv_player/components/favorite_modern_grid_view.dart';

class FavoriteSeriesListViewWidget extends StatelessWidget {
  const FavoriteSeriesListViewWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return const FavoriteModernGridView(
      type: 'series',
      favoriteBox: 'favoriteSeries',
    );
  }
}
