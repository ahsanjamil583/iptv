import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

import '../src/colors/colors.dart';
class ImageCustomWidget extends StatelessWidget {
  final String? url;
  final String? errorIcon;
  final BoxFit? boxFit;
  final String? type;

  const ImageCustomWidget({
    this.type,
    this.url,
    this.errorIcon,
    this.boxFit,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) return _errorWidget();

    return Container(
      color: type == null ? AppColors.greyColor : AppColors.whiteColor,
      child: CachedNetworkImage(
        imageUrl: url!,
        fit: boxFit,
        fadeInDuration: const Duration(milliseconds: 150),
        placeholder: (_, __) => Container(
          color: type == null ? AppColors.greyColor : AppColors.whiteColor,
        ),
        errorWidget: (_, __, ___) => _errorWidget(),
      ),
    );
  }

  Widget _errorWidget() {
    return Container(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(8.0)),
      ),
      child: Center(
        child: SvgPicture.asset(
          "assets/icons/${errorIcon ?? 'live_tv_icon'}.svg",
          width: 30.0,
        ),
      ),
    );
  }
}
