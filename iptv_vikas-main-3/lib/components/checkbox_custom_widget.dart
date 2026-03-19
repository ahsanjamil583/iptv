// ignore_for_file: must_be_immutable

import 'package:flutter/material.dart';

import '../src/colors/colors.dart';

class CheckboxCustomWidget extends StatelessWidget {
  final bool? value;
  final Function()? onTap;
  final double? height;
  final double? width;
  const CheckboxCustomWidget({super.key,this.value,this.onTap,this.width,this.height});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      focusColor: Colors.transparent,
      splashColor: Colors.transparent,
      onTap: onTap,
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: Colors.transparent,
          border: Border.all(
              color: value!?AppColors.primaryColor:AppColors.whiteColor.withOpacity(0.8),
              width: 1.0
          ),
          borderRadius: const BorderRadius.all(Radius.circular(4.0)),
        ),
        child: value!?const Center(child: Icon(Icons.check,color: AppColors.primaryColor,size: 20,)):const Offstage(),
      ),
    );
  }
}
