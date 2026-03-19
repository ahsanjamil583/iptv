import 'package:flutter/material.dart';

import '../src/colors/colors.dart';

class SwitchCustomWidget extends StatelessWidget {
  final bool? value;
  final Function(bool)? onChanged;
  const SwitchCustomWidget({super.key,this.value,this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: 0.7,
      child: Switch(
        onChanged: onChanged,
        value: value!,
        trackOutlineColor: WidgetStateProperty.all(AppColors.primaryColor),
        activeThumbColor: AppColors.primaryColor,
        activeTrackColor:  AppColors.backgroundColor,
        inactiveThumbColor: AppColors.primaryColor,
        inactiveTrackColor: AppColors.backgroundColor,
      ),
    );
  }
}
