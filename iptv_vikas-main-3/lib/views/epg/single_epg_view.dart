import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/src/colors/colors.dart';

import '../../components/small_button_custom_widget.dart';
import '../../routes/app_pages.dart';
import '../../view_models/login_view_model.dart';

class SingleEpgView extends StatefulWidget {
  const SingleEpgView({super.key});

  @override
  State<SingleEpgView> createState() => _SingleEpgViewState();
}

class _SingleEpgViewState extends State<SingleEpgView> {

  var argument = Get.arguments;

  LoginViewModel loginViewModel = Get.find();

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    print(argument);
    print(argument['name']);
    print(argument['keyValue']);
    print(argument['index']);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        child: SizedBox(
          height: Get.size.height,
          width: Get.size.width,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              appBarWidget(),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "00:00",
                          endRange: "01:00",
                      ),
                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "01:00",
                          endRange: "02:00"
                      ),
                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "02:00",
                          endRange: "03:00"
                      ),
                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "03:00",
                          endRange: "04:00"
                      ),

                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "04:00",
                          endRange: "05:00"
                      ),

                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "05:00",
                          endRange: "06:00"
                      ),

                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "06:00",
                          endRange: "07:00"
                      ),
                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "07:00",
                          endRange: "08:00"
                      ),

                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "08:00",
                          endRange: "09:00"
                      ),

                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "09:00",
                          endRange: "10:00"
                      ),

                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "10:00",
                          endRange: "11:00"
                      ),

                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "11:00",
                          endRange: "12:00"
                      ),

                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "12:00",
                          endRange: "13:00"
                      ),

                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "13:00",
                          endRange: "14:00"
                      ),

                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "14:00",
                          endRange: "15:00"
                      ),
                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "15:00",
                          endRange: "16:00"
                      ),
                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "16:00",
                          endRange: "17:00"
                      ),
                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "17:00",
                          endRange: "18:00"
                      ),
                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "18:00",
                          endRange: "19:00"
                      ),
                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "19:00",
                          endRange: "20:00"
                      ),
                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "20:00",
                          endRange: "21:00"
                      ),
                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "21:00",
                          endRange: "22:00"
                      ),
                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "22:00",
                          endRange: "23:00"
                      ),
                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "23:00",
                          endRange: "24:00"
                      ),
                      epgTextWidget(
                          keyValue: argument['keyValue'],
                          indexValue: argument['index'],
                          startRange: "24:00",
                          endRange: "00:00"
                      ),
                    ],
                  ),
                )
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget appBarWidget(){
    return  Padding(
      padding: const EdgeInsets.fromLTRB(8.0, 16.0, 8.0, 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SmallButtonCustomWidget(
            icon: 'back_icon',
            height: 40.0,
            width: 40.0,
            iconColor: AppColors.whiteColor,
            onTap: () {
              Get.back();
            },
          ),
          const SizedBox(width: 10.0),
          Expanded(child: Text(argument['name'],
            maxLines: 1,
            textAlign: TextAlign.start,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 22,color: AppColors.whiteColor,fontFamily: 'youtubeSansBold'),
          )),
        ],
      ),
    );
  }

  epgTextWidget({keyValue,indexValue,startRange,endRange}) {
    var index = loginViewModel.epgData.keys.toList().indexWhere((element) => element == loginViewModel.liveTvDetailAllData[keyValue]![indexValue].epgChannelId);
    var nowTitle;
    var now;
    bool b = loginViewModel.checkDateTimeCurrent(startRange , endRange);
    setState(() {
      now = b?"Now":"";
    });
    if (index < 0) {
      return  Container(
        height: 40.0,
          padding: EdgeInsets.symmetric(horizontal: 6.0),
          child: Row(
            children: [
              Text(startRange,maxLines: 3,textAlign:TextAlign.start,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 14,color: AppColors.whiteColor,fontFamily: 'youtubeSans')),
              SizedBox(width: 10.0,),
              const Text("No Program Found1",maxLines: 3,textAlign:TextAlign.center,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 12,color: AppColors.greyColor,fontFamily: 'youtubeSans')),
            ],
          ));
    } else {
      if (loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'].isEmpty) {
        return  Container(
            height: 40.0,
            padding: EdgeInsets.symmetric(horizontal: 6.0),
            child: Row(
              children: [
                Text(startRange,maxLines: 3,textAlign:TextAlign.start,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 14,color: AppColors.whiteColor,fontFamily: 'youtubeSans')),
                SizedBox(width: 10.0,),
                const Text("No Program Found2",maxLines: 3,textAlign:TextAlign.center,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 14,color: AppColors.greyColor,fontFamily: 'youtubeSans')),
              ],
            ));
      } else {
        for (int i = 0; i < loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'].length; i++) {
          bool a = loginViewModel.checkDateTimeNew(loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'][i]['start'], startRange , endRange);
          if (a) {
            if (i == loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'].length - 1) {
              setState(() {
                nowTitle = "${loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'][i]['title']}";

              });
            } else {
              setState(() {
                nowTitle = "${loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'][i]['title']}";
              });
            }
            break;
          }
        }
        return GestureDetector(
          onTap: (){
            var videoUrl = loginViewModel.buildStreamUrl(
              streamId: loginViewModel.liveTvDetailAllData[keyValue]![index].streamId,
              m3uPlayUrl: loginViewModel.liveTvDetailAllData[keyValue]![index].m3uPlayUrl,
              streamType: "live tv",
            );
            var name = loginViewModel.liveTvDetailAllData[keyValue]![index].name;
            Get.toNamed(Routes.videoPlayerView,arguments: [videoUrl,loginViewModel.liveTvDetailAllData[keyValue]![index].logo.toString(),name,"live tv",keyValue,index]);
          },
          child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16.0,vertical: 10.0),
            child: nowTitle == null
                ? Row(
                  children: [
                    Text(startRange,maxLines: 1,textAlign:TextAlign.start,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 16,color: AppColors.whiteColor,fontFamily: 'youtubeSans')),
                    SizedBox(width: 10.0,),
                    Expanded(child: const Text("No Program Found3",maxLines: 3,textAlign:TextAlign.start,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 14,color: AppColors.greyColor,fontFamily: 'youtubeSans'))),
                    SizedBox(width: 10.0,),
                    Text(now??"",maxLines: 1,textAlign:TextAlign.start,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 16,color: AppColors.primaryColor,fontFamily: 'youtubeSans')),
                  ],
                )
                : Row(
              children: [
                Text(startRange,maxLines: 1,textAlign:TextAlign.start,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 16,color: AppColors.whiteColor,fontFamily: 'youtubeSans')),
                SizedBox(width: 10.0,),
                Expanded(child: Text("$nowTitle",maxLines: 3,textAlign:TextAlign.start,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 14,color: AppColors.primaryColor,fontFamily: 'youtubeSans'))),
                SizedBox(width: 10.0,),
                Text(now??"",maxLines: 1,textAlign:TextAlign.start,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 16,color: AppColors.primaryColor,fontFamily: 'youtubeSans')),

              ],
            )),
        );
      }
    }
  }
}
