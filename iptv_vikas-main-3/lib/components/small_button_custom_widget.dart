import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class SmallButtonCustomWidget extends StatelessWidget {
  final Function()? onTap;
  final String? icon;
  final Color? iconColor;
  final double? height;
  final double? width;
  final bool? addBg;
  final Color? bgColor;
  const SmallButtonCustomWidget({super.key,this.bgColor,this.addBg,this.width,this.height,this.onTap,this.icon,this.iconColor});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      splashColor: Colors.transparent,
      focusColor: Colors.transparent,
      onTap: onTap,
      child: Container(
        height: height,
        width: width,
        decoration: addBg==null?null:BoxDecoration(
          shape: BoxShape.circle,
          color: bgColor
        ),
        child: SvgPicture.asset('assets/icons/$icon.svg',colorFilter: iconColor==null?null:ColorFilter.mode(iconColor!, BlendMode.srcIn,),fit: BoxFit.scaleDown,),
      ),
    );
  }
}
