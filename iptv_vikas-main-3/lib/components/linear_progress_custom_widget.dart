import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linear_progress_bar/linear_progress_bar.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../src/colors/colors.dart';

LoginViewModel loginViewModel = Get.find();

class LinearProgressCustomWidget extends StatelessWidget {
  final int? currentProgress;
  const LinearProgressCustomWidget({super.key,this.currentProgress});

  @override
  Widget build(BuildContext context) {
    return LinearProgressBar(
      maxSteps: 12,
      // progressType: LinearProgressBar.progressTypeLinear, // Use Linear progress
      progressType: ProgressType.linear, 
      currentStep: currentProgress!,
      progressColor: AppColors.primaryColor,
      backgroundColor: AppColors.greyColor,
      borderRadius: BorderRadius.circular(10), //  NEW
    );
  }
}
