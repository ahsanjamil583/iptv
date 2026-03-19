import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../src/colors/colors.dart';
import '../../../src/strings/strings.dart';
import '../../../view_models/settings_view_model.dart';

SettingsViewModel settingsViewModel = Get.find();

class AutomationSettingWidget extends StatefulWidget {
  const AutomationSettingWidget({super.key});

  @override
  State<AutomationSettingWidget> createState() => _AutomationSettingWidgetState();
}

class _AutomationSettingWidgetState extends State<AutomationSettingWidget> {
  @override
  Widget build(BuildContext context) {
    return Obx((){
      return Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Text(
              AppStrings.automationSettings(context),
              style: TextStyle(
                  color: AppColors.greyColor,
                  fontSize: 14,
                  fontFamily: 'youtubeSansSemiBold'),
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 8.0,),
          autoUpdateAfterWidget(),
        ],
      );
    });
  }

  Widget autoUpdateAfterWidget(){
    return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0,vertical: 12.0),
        child: Row(
          children: [
             Expanded(
              child: Text(
                AppStrings.autoUpdateAfter(context),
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
                _daysBottomSheet(context);
              },
              child: SizedBox(
                height: 30,
                width: 45,
                child: Row(
                  children: [
                    Expanded(child: Text(settingsViewModel.selectedDay.value,maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(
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

  void _daysBottomSheet(context){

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
                          text: AppStrings.auto(bc),
                          style: TextStyle(color: AppColors.primaryColor,fontSize: 20,fontFamily: 'youtubeSansBold'),
                        ),
                        TextSpan(
                          text: AppStrings.updateDays(bc),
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
                      itemCount: settingsViewModel.days.length,
                      itemBuilder: (context, index) {
                        return InkWell(
                          hoverColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          focusColor: Colors.transparent,
                          splashColor: Colors.transparent,
                          onTap: () {
                            settingsViewModel.selectedDay.value = settingsViewModel.days[index];
                            settingsViewModel.updateSettings(context);
                            Get.back();
                          },
                          child:Container(
                            height: 45,
                            width: Get.size.width,
                            padding: const EdgeInsets.symmetric(horizontal: 10.0),
                            decoration: BoxDecoration(
                              color: settingsViewModel.selectedDay.value==settingsViewModel.days[index]?AppColors.primaryColor:null,
                              borderRadius: BorderRadius.circular(10.0),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.circle,color: AppColors.whiteColor,size: 6.0,),
                                const SizedBox(width: 10.0,),
                                Text(settingsViewModel.days[index],style: const TextStyle(color: AppColors.whiteColor,fontSize: 14,fontFamily: 'youtubeSansBold'),)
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
