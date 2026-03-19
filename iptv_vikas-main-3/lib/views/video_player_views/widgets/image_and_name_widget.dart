import 'package:flutter/material.dart';

import '../../../components/image_custom_widget.dart';
import '../../../src/colors/colors.dart';

class ImageAndNameWidget extends StatelessWidget {
  final String? name;
  final String? imageUrl;
  final String? type;
  const ImageAndNameWidget({super.key,this.name,this.imageUrl,this.type});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 40,
          height: 40,
          child:  ImageCustomWidget(url:imageUrl!, errorIcon: type=="live tv"?"live_tv_icon":type=="series"?"series_icon":"movies_icon",boxFit: BoxFit.contain,type: type=="live tv"?"live tv":null,)
        ),
        const SizedBox(width: 10.0,),
        Expanded(
          child: SizedBox(
            width: 250.0,
            child: Text(
              name!,style: const TextStyle(fontSize: 16.0,color: AppColors.whiteColor,fontFamily: 'youtubeSansBold'),maxLines: 2,overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }
}
