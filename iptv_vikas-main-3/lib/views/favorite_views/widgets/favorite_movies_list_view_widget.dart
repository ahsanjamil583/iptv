import 'package:flutter/material.dart';
import 'package:quick_iptv_player/components/favorite_modern_grid_view.dart';

class FavoriteMoviesListViewWidget extends StatelessWidget {
  const FavoriteMoviesListViewWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return const FavoriteModernGridView(
      type: 'movies',
      favoriteBox: 'favoriteMovies',
    );
  }
}
