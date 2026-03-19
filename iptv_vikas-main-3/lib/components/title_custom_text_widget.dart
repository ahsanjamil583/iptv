import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/src/colors/colors.dart';

class TitleCustomTextWidget extends StatelessWidget {
  final String? title;
  final String? subTitle;
  final Function()? onTapSubTitle;
  const TitleCustomTextWidget({super.key,this.onTapSubTitle,this.title,this.subTitle});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: Get.size.width,
      height: 30.0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              SvgPicture.asset('assets/icons/side_design_icon.svg'),
              Expanded(child: Text("$title",maxLines: 1,overflow: TextOverflow.ellipsis,style: const TextStyle(fontSize: 12,color: AppColors.primaryColor,fontFamily: 'youtubeSansSemiBold'))),
            ],
          )),
          const SizedBox(width: 20.0),
          if(subTitle!= null)
          InkWell(
              hoverColor: Colors.transparent,
              highlightColor: Colors.transparent,
              focusColor: Colors.transparent,
              splashColor: Colors.transparent,
              onTap: onTapSubTitle,
              child: SizedBox(height:30.0,child: Center(child: Text("$subTitle",maxLines: 1,overflow: TextOverflow.ellipsis,style: const TextStyle(fontSize: 12,color: AppColors.greyColor,fontFamily: 'youtubeSansSemiBold',decoration: TextDecoration.underline,decorationColor: AppColors.greyColor))))),
        ],
      ),
    );
  }
}
