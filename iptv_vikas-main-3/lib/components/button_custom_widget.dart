import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../src/colors/colors.dart';

class ButtonCustomWidget extends StatelessWidget {
  final String? title;
  final Function()? onTap;
  final double? height;
  final width;
  final buttonColor;

  const ButtonCustomWidget({
    super.key,
    this.width,
    this.onTap,
    this.title,
    this.height,
    this.buttonColor,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      focusColor: Colors.transparent,
      splashColor: Colors.transparent,
      onTap: onTap,
      child: Container(
        height: height,
        width: width ?? Get.size.width-32,
        decoration: BoxDecoration(
          color: buttonColor,
          borderRadius: const BorderRadius.all(Radius.circular(8.0)),
        ),
        child: Center(
          child: Text("$title",style: TextStyle(color: AppColors.whiteColor,fontSize: 14,fontWeight: FontWeight.bold,fontFamily: 'youtubeSans'),textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
