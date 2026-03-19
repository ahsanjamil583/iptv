import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../components/switch_custom_widget.dart';
import '../../../src/colors/colors.dart';
import '../../../src/strings/strings.dart';
import '../../../view_models/settings_view_model.dart';

SettingsViewModel settingsViewModel = Get.find();

class GeneralSettingWidget extends StatefulWidget {
  const GeneralSettingWidget({super.key});

  @override
  State<GeneralSettingWidget> createState() => _GeneralSettingWidgetState();
}

class _GeneralSettingWidgetState extends State<GeneralSettingWidget> {
  @override
  Widget build(BuildContext context) {
    return Obx((){
      return Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Text(
              AppStrings.generalSettings(context),
              style: TextStyle(
                  color: AppColors.greyColor,
                  fontSize: 14,
                  fontFamily: 'youtubeSansSemiBold'),
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 8.0,),
          pictureInPictureWidget(context),
          channelHistoryLimitWidget(context)

        ],
      );
    });
  }

  Widget pictureInPictureWidget(BuildContext context){
    return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0,vertical: 12.0),
        child: Row(
          children: [
             Expanded(
              child: Text(
                AppStrings.pictureInPicture(context),
                style: TextStyle(
                    color: AppColors.whiteColor,
                    fontSize: 14,
                    fontFamily: 'youtubeSansSemiBold'),
              ),
            ),
            const SizedBox(width: 10.0,),
            SwitchCustomWidget(
              value: settingsViewModel.enablePip.value,
              onChanged: (value){
                settingsViewModel.enablePip.value = value;
                settingsViewModel.updateSettings(context);
              },
            )
          ],
        )
    );
  }

  Widget channelHistoryLimitWidget(BuildContext context){
    return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0,vertical: 12.0),
        child: Row(
          children: [
             Expanded(
              child: Text(
                AppStrings.channelsHistoryLimit(context),
                style: TextStyle(
                    color: AppColors.whiteColor,
                    fontSize: 14,
                    fontFamily: 'youtubeSansSemiBold'),
              ),
            ),
            const SizedBox(width: 10.0,),
            InkWell(
              hoverColor: Colors.transparent,
              highlightColor: Colors.transparent,
              focusColor: Colors.transparent,
              splashColor: Colors.transparent,
              onTap: () {
                _channelHistoryLimitBottomSheet(context);
              },
              child: SizedBox(
                height: 30,
                width: 45,
                child: Row(
                  children: [
                    Expanded(child: Text(settingsViewModel.selectedChannelHistoryLimit.value,maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(
                        color: AppColors.whiteColor,
                        fontSize: 14,
                        fontFamily: 'youtubeSansSemiBold'),)),
                    const Icon(Icons.arrow_drop_down_outlined,color: AppColors.greyColor,)
                  ],
                ),
              ),
            )
          ],
        )
    );
  }

  void _channelHistoryLimitBottomSheet(context){

    showModalBottomSheet(
        backgroundColor: AppColors.backgroundColor,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
                topRight: Radius.circular(25.0),
                topLeft: Radius.circular(25.0))),
        context: context,
        builder: (BuildContext bc) {
          return WillPopScope(
            onWillPop: () async {
              return true;
            },
            child: Container(
              height: Get.size.height * 0.40,
              width: Get.size.width,
              padding:
              const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Text.rich(
                    textAlign: TextAlign.center,
                    TextSpan(
                      children: [
                        TextSpan(
                          text: AppStrings.channel(context),
                          style: TextStyle(color: AppColors.primaryColor,fontSize: 20,fontFamily: 'youtubeSansBold'),
                        ),
                        TextSpan(
                          text: AppStrings.historyLimit(context),
                          style: TextStyle(color: AppColors.whiteColor,fontSize: 20,fontFamily: 'youtubeSansBold'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10.0,),
                  Expanded(
                    child: ListView.builder(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      itemCount: settingsViewModel.channelHistoryLimits.length,
                      itemBuilder: (context, index) {
                        return InkWell(
                          hoverColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          focusColor: Colors.transparent,
                          splashColor: Colors.transparent,
                          onTap: () {
                            settingsViewModel.selectedChannelHistoryLimit.value = settingsViewModel.channelHistoryLimits[index];
                            settingsViewModel.updateSettings(context);
                            Get.back();
                          },
                          child:Container(
                            height: 45,
                            width: Get.size.width,
                            padding: const EdgeInsets.symmetric(horizontal: 10.0),
                            decoration: BoxDecoration(
                              color: settingsViewModel.selectedChannelHistoryLimit.value==settingsViewModel.channelHistoryLimits[index]?AppColors.primaryColor:null,
                              borderRadius: BorderRadius.circular(10.0),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.circle,color: AppColors.whiteColor,size: 6.0,),
                                const SizedBox(width: 10.0,),
                                Text(settingsViewModel.channelHistoryLimits[index],style: const TextStyle(color: AppColors.whiteColor,fontSize: 14,fontFamily: 'youtubeSansBold'),)
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  )
                ],
              ),
            ),
          );
        }).then((result) {
    });
  }
}
