import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../../components/small_button_custom_widget.dart';
import '../../src/colors/colors.dart';
import '../../src/strings/strings.dart';
import '../../view_models/firebase_event_view_model.dart';
import 'widgets/single_live_tv_category_list_view_widget.dart';
import 'live_tv_split_view.dart';

class SeeAllLiveTvView extends StatefulWidget {
  const SeeAllLiveTvView({super.key});

  @override
  State<SeeAllLiveTvView> createState() => _SeeAllLiveTvViewState();
}

class _SeeAllLiveTvViewState extends State<SeeAllLiveTvView> {

  var arguments = Get.arguments;

  LoginViewModel loginViewModel = Get.find();

  FirebaseEventViewModel firebaseEventViewModel = Get.find();

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    firebaseEventViewModel.firebaseCustomEvent(screenName: 'view_all_live_tv_screen');
  }

  @override
  Widget build(BuildContext context) {
    return LiveTvSplitScreenView(initialCategory: arguments[0]);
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
          Expanded(child: categoriesDropDownWidget())

        ],
      ),
    );
  }

  Widget categoriesDropDownWidget(){
    return  InkWell(
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      focusColor: Colors.transparent,
      splashColor: Colors.transparent,
      onTap: () {
        _categoriesBottomSheet(context);
      },
      child: Row(
        children: [
          Flexible(
              child: Text(
                "${arguments[0]}",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 20,color: AppColors.whiteColor,fontFamily: 'youtubeSansBold'),
              )),
          const SizedBox(
            width: 8.0,
          ),
          SvgPicture.asset('assets/icons/down_arrow_icon.svg')
        ],
      ),
    );
  }

  void _categoriesBottomSheet(context) {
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
              height: Get.size.height * 0.50,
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
                          text: '${AppStrings.all(context)} ',
                          style: const TextStyle(color: AppColors.primaryColor,fontSize: 20,fontFamily: 'youtubeSansBold'),
                        ),
                        TextSpan(
                          text: '${AppStrings.categories(context)} ',
                          style: const TextStyle(color: AppColors.whiteColor,fontSize: 20,fontFamily: 'youtubeSansBold'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10.0,),
                  Expanded(
                    child: ListView.builder(
                      itemCount: loginViewModel.liveTvDetailAllData.length,
                      itemBuilder: (context,index){
                        var liveTvKey = loginViewModel.liveTvDetailAllData.keys.elementAt(index);
                        return InkWell(
                          hoverColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          focusColor: Colors.transparent,
                          splashColor: Colors.transparent,
                          onTap: (){
                            arguments[0] = liveTvKey;
                            setState(() {});
                            Get.back();
                          },
                          child: Container(
                            height: 45,
                            width: Get.size.width,
                            padding: const EdgeInsets.symmetric(horizontal: 10.0),
                            decoration: BoxDecoration(
                              color: arguments[0]==liveTvKey?AppColors.primaryColor:null,
                              borderRadius: BorderRadius.circular(10.0),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.circle,color: AppColors.whiteColor,size: 6.0,),
                                const SizedBox(width: 10.0,),
                                Text(liveTvKey,style: const TextStyle(color: AppColors.whiteColor,fontSize: 14,fontFamily: 'youtubeSansBold'),)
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
