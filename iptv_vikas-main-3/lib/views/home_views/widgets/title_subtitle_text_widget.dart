import 'package:flutter/material.dart';

import '../../../src/colors/colors.dart';

class TitleSubtitleTextWidget extends StatelessWidget {
  final String? title;
  final String? subTitle;
  const TitleSubtitleTextWidget({super.key,this.title,this.subTitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title!,style: const TextStyle(color: AppColors.whiteColor,fontSize: 16,fontFamily: 'youtubeSansBold'),),
        const SizedBox(height: 4.0,),
        Text(subTitle!,style: const TextStyle(color: AppColors.primaryColor,fontSize: 14,fontFamily: 'youtubeSansSemiBold'),),
      ],
    );
  }
}
