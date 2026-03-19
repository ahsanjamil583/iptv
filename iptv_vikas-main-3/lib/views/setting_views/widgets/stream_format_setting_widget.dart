import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/settings_view_model.dart';

import '../../../components/checkbox_custom_widget.dart';
import '../../../src/colors/colors.dart';

SettingsViewModel settingsViewModel = Get.find();

class StreamFormatSettingWidget extends StatefulWidget {
  const StreamFormatSettingWidget({super.key});

  @override
  State<StreamFormatSettingWidget> createState() => _StreamFormatSettingWidgetState();
}

class _StreamFormatSettingWidgetState extends State<StreamFormatSettingWidget> {

  @override
  Widget build(BuildContext context) {
    return Obx((){
      return Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
              'Stream Format',
              style: TextStyle(
                  color: AppColors.greyColor,
                  fontSize: 14,
                  fontFamily: 'youtubeSansSemiBold'),
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 8.0,),
          titleWidget(
            value: settingsViewModel.selectedStreamFormat.value=="Default"?true:false,
            title: "Default",
            onTapCheckbox: (){
              settingsViewModel.selectedStreamFormat.value="Default";
              settingsViewModel.updateSettings(context);
            },
          ),
          titleWidget(
            value: settingsViewModel.selectedStreamFormat.value=="ts"?true:false,
            title: "MPEGTS(.ts)",
            onTapCheckbox: (){
              settingsViewModel.selectedStreamFormat.value="ts";
              settingsViewModel.updateSettings(context);
            },
          ),
          titleWidget(
            value: settingsViewModel.selectedStreamFormat.value=="m3u8"?true:false,
            title: "HLS(.M3U8)",
            onTapCheckbox: (){
              settingsViewModel.selectedStreamFormat.value="m3u8";
              settingsViewModel.updateSettings(context);
            },
          ),
        ],
      );
    });
  }

  titleWidget({title,value,onTapCheckbox}){
    return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0,vertical: 12.0),
        child: Row(
          children: [
            Expanded(
              child: Text(
                "$title",
                style: const TextStyle(
                    color: AppColors.whiteColor,
                    fontSize: 14,
                    fontFamily: 'youtubeSansSemiBold'),
              ),
            ),
            const SizedBox(width: 10.0,),
            CheckboxCustomWidget(
              value: value,
              onTap: onTapCheckbox,
            ),
            const SizedBox(width: 10.0,),
          ],
        )
    );
  }
}
