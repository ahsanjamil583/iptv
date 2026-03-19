import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/routes/app_pages.dart';

import '../../components/image_custom_widget.dart';
import '../../components/small_button_custom_widget.dart';
import '../../components/text_field_custom_widget.dart';
import '../../src/colors/colors.dart';
import '../../view_models/login_view_model.dart';

class EpgView extends StatefulWidget {
  const EpgView({super.key});

  @override
  State<EpgView> createState() => _EpgViewState();
}

class _EpgViewState extends State<EpgView> {

  LoginViewModel loginViewModel = Get.find();

  TextEditingController searchTextEditingController = TextEditingController();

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
              searchWidget(),
              SizedBox(height: 20.0,),
              Expanded(
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    SizedBox(
                      height: MediaQuery.of(context).size.height,
                      width: MediaQuery.of(context).size.width + 2750,
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0),
                            height: 80,
                            child: Row(
                              children: [
                                Container(
                                  width: 80,
                                  color: AppColors.redColor,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      SvgPicture.asset("assets/icons/live_tv_icon.svg"),
                                      Text("Live Tv",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                    border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("00:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("01:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("02:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("03:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("04:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("05:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("06:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("07:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("08:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("09:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("10:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("11:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("12:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("13:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("14:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("15:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("16:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("17:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("18:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("19:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("20:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("21:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("22:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("23:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.greyColor)
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text("24:00",style: TextStyle(color: AppColors.whiteColor),)
                                    ],
                                  ),
                                ),

                              ],
                            ),
                          ),
                          Expanded(
                            child: ListView.builder(
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.symmetric(horizontal: 16.0),
                              scrollDirection: Axis.vertical,
                              itemCount: loginViewModel.liveTvDetailAllData['All']==null?0:loginViewModel.liveTvDetailAllData['All']!.length,
                              itemBuilder: (context, index) {
                                return loginViewModel.liveTvDetailAllData['All']![index].name.toLowerCase().contains(searchTextEditingController.text)?cardWidget(
                                    keyValue: 'All',
                                    logoUrl: loginViewModel.liveTvDetailAllData['All']![index].logo.toString(),
                                    name: loginViewModel.liveTvDetailAllData['All']![index].name.toString(),
                                    index: index,
                                    onTap: (){
                                      Get.toNamed(Routes.singleEpgView,arguments: {
                                        'name':loginViewModel.liveTvDetailAllData['All']![index].name.toString(),
                                        'index':index,
                                        'keyValue': 'All'
                                      });
                                    }
                                ):Offstage();
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget searchWidget(){
    return Container(
      height: 45,
      margin: const EdgeInsets.symmetric(horizontal: 16.0),
      width: Get.size.width,
      decoration: BoxDecoration(
        color: AppColors.greyColor.withOpacity(0.2),
        borderRadius: const BorderRadius.all(Radius.circular(8.0)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 5,
            child: TextFieldCustomWidget(
              height: 45.0,
              fillColor: false,
              label: "Type your channel you want to search",
              textEditingController: searchTextEditingController,
              obscureText: false,
              autofocus: false,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (){

              },
              onChanged: (value){
                setState(() {
                  searchTextEditingController.text = value;
                });
              },
              textStyle: const TextStyle(color: AppColors.whiteColor,fontWeight: FontWeight.w400,fontSize: 12),
            ),
          ),
          Container(
            width: 1,
            height: 30,
            color: AppColors.greyColor.withOpacity(0.3),
          ),
          Expanded(
            flex: 1,
            child: InkWell(
                hoverColor: Colors.transparent,
                highlightColor: Colors.transparent,
                focusColor: Colors.transparent,
                splashColor: Colors.transparent,
                onTap: () {
                  setState(() {
                    searchTextEditingController.clear();
                  });
                },
                child: searchTextEditingController.text.isEmpty?SvgPicture.asset('assets/icons/search_icon.svg'):const Icon(Icons.close,color: AppColors.whiteColor,)),
          )
        ],
      ),
    );
  }


  Widget cardWidget({logoUrl,keyValue,index,onTap,name,isFavorite}){
    return InkWell(
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      focusColor: Colors.transparent,
      splashColor: Colors.transparent,
      onTap: onTap,
      child: SizedBox(
        width: Get.size.width,
        child: Row(
          children: [
            Container(
              width: 80,
              height: 80,
              padding: const EdgeInsets.all(6.0),
              decoration: BoxDecoration(
                  color: AppColors.whiteColor,
              ),
              child: ImageCustomWidget(url:logoUrl, errorIcon: "live_tv_icon",boxFit: BoxFit.fill,type: 'Live Tv'),
            ),
            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
              startRange: "00:00",
              endRange: "01:00"
            ),
            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "01:00",
                endRange: "02:00"
            ),
            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "02:00",
                endRange: "03:00"
            ),
            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "03:00",
                endRange: "04:00"
            ),

            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "04:00",
                endRange: "05:00"
            ),

            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "05:00",
                endRange: "06:00"
            ),

            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "06:00",
                endRange: "07:00"
            ),
            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "07:00",
                endRange: "08:00"
            ),

            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "08:00",
                endRange: "09:00"
            ),

            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "09:00",
                endRange: "10:00"
            ),

            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "10:00",
                endRange: "11:00"
            ),

            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "11:00",
                endRange: "12:00"
            ),

            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "12:00",
                endRange: "13:00"
            ),

            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "13:00",
                endRange: "14:00"
            ),

            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "14:00",
                endRange: "15:00"
            ),
            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "15:00",
                endRange: "16:00"
            ),
            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "16:00",
                endRange: "17:00"
            ),
            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "17:00",
                endRange: "18:00"
            ),
            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "18:00",
                endRange: "19:00"
            ),
            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "19:00",
                endRange: "20:00"
            ),
            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "20:00",
                endRange: "21:00"
            ),
            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "21:00",
                endRange: "22:00"
            ),
            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "22:00",
                endRange: "23:00"
            ),
            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "23:00",
                endRange: "24:00"
            ),
            epgTextWidget(
                keyValue: keyValue,
                indexValue: index,
                startRange: "24:00",
                endRange: "00:00"
            ),


          ],

        ),
      ),
    );
  }

  epgTextWidget({keyValue,indexValue,startRange,endRange}) {
    var index = loginViewModel.epgData.keys.toList().indexWhere((element) => element == loginViewModel.liveTvDetailAllData[keyValue]![indexValue].epgChannelId);
    var nowTitle;
    if (index < 0) {
      return  Container(width: 120,padding: EdgeInsets.symmetric(horizontal: 6.0),child: Center(child: const Text("No Program Found",maxLines: 3,textAlign:TextAlign.center,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 12,color: AppColors.greyColor,fontFamily: 'youtubeSans'))));
    } else {
      if (loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'].isEmpty) {
        return  Container(width: 120,padding: EdgeInsets.symmetric(horizontal: 6.0),child: Center(child: const Text("No Program Found",maxLines: 3,textAlign:TextAlign.center,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 12,color: AppColors.greyColor,fontFamily: 'youtubeSans'))));
      } else {
        for (int i = 0; i < loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'].length; i++) {
          bool a = loginViewModel.checkDateTimeNew(loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'][i]['start'], startRange , endRange);
          if (a) {
            if (i == loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'].length - 1) {
              nowTitle = "${loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'][i]['title']}";
            } else {
              nowTitle = "${loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'][i]['title']}";
            }
            break;
          }
        }
        return Container(width: 120,padding: EdgeInsets.symmetric(horizontal: 6.0),
          child: nowTitle == null
              ? Center(child: const Text("No Program Found",maxLines: 3,textAlign:TextAlign.center,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 12,color: AppColors.greyColor,fontFamily: 'youtubeSans')))
              : Center(child: Text("$nowTitle",maxLines: 3,textAlign:TextAlign.center,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 12,color: AppColors.primaryColor,fontFamily: 'youtubeSans'))),
        );
      }
    }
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
          const Expanded(child: Text("EPG",
            maxLines: 1,
            textAlign: TextAlign.start,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 22,color: AppColors.whiteColor,fontFamily: 'youtubeSansBold'),
          )),
        ],
      ),
    );
  }
}
