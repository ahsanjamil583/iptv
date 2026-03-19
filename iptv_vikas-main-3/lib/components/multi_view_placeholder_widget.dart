// ignore_for_file: must_be_immutable

import 'package:flutter/material.dart';

import '../src/colors/colors.dart';

class MultiViewPlaceholderWidget extends StatelessWidget {
  Function()? onTap;
  MultiViewPlaceholderWidget({Key? key,this.onTap}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child:InkWell(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.all(5.0),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.greyColor),
            borderRadius: const BorderRadius.all(Radius.circular(8.0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add,color: AppColors.whiteColor.withOpacity(0.8)),
            ],
          ),
        ),
      ),
    );
  }
}
