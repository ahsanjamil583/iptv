import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/components/toast_custom_widget.dart';

import '../../components/button_custom_widget.dart';
import '../../components/custom_animation/bouncing_animation.dart';
import '../../components/text_field_custom_widget.dart';
import '../../src/colors/colors.dart';
import '../../src/strings/strings.dart';
import '../../view_models/firebase_event_view_model.dart';
import '../../view_models/login_view_model.dart';

class LoadM3uView extends StatefulWidget {
  const LoadM3uView({super.key});

  @override
  State<LoadM3uView> createState() => _LoadM3uViewState();
}

class _LoadM3uViewState extends State<LoadM3uView> {

  LoginViewModel loginViewModel = Get.find();

  FirebaseEventViewModel firebaseEventViewModel = Get.find();

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    firebaseEventViewModel.firebaseCustomEvent(screenName: 'login_with_m3u_screen');
  }

  @override
  void dispose() {
    // TODO: implement dispose
    loginViewModel.resetTextControllerValue();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        child: SizedBox(
          height: Get.size.height,
          width: Get.size.width,
          child: Stack(
            children: [
              backgroundImageWidget(),
              Positioned(
                bottom: 50.0,
                left: 16.0,
                right: 16.0,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleTextAndBackButtonWidget(),
                    const SizedBox(height: 20.0,),
                    loadM3uFormWidget(),
                    const SizedBox(height: 30.0,),
                    ButtonCustomWidget(
                      height: 50.0,
                      title: AppStrings.addPlaylist(context),
                      buttonColor: AppColors.primaryColor,
                      onTap: () async {
                        if(loginViewModel.loginFormKey.currentState!.validate()){
                          if(loginViewModel.m3uUrlTextEditingController!.text.toLowerCase().endsWith(".m3u")){
                            await loginViewModel.loginWithM3uUrl(
                                name: loginViewModel.fullNameTextEditingController!.text,
                                fullUrl: loginViewModel.m3uUrlTextEditingController!.text.trim(),
                                newProfile: true
                            );
                            // Load EPG from external URL if provided
                            if (loginViewModel.epgUrlTextEditingController!.text.isNotEmpty) {
                              loginViewModel.getEpgFromExternalUrl(
                                epgUrl: loginViewModel.epgUrlTextEditingController!.text.trim(),
                              );
                            }
                          }
                          else{
                            showToast(title: "Invalid M3U url", type: "Error");
                          }
                        }
                      },
                    ),
                    const SizedBox(height: 20.0,),
                    termOfUseTextWidget()
                  ],
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget termOfUseTextWidget(){
    return Center(
      child: Text.rich(
        textAlign: TextAlign.center,
        TextSpan(
          children: [
            TextSpan(
              text: '${AppStrings.byContinuingYouAgreedToOur(context)} ',
              style: const TextStyle(color: AppColors.greyColor,fontSize: 16,fontFamily: 'youtubeSansSemiBold'),
            ),
            TextSpan(
              text: AppStrings.termsOfUse(context),
              style: const TextStyle(color: AppColors.primaryColor,fontSize: 16,fontFamily: 'youtubeSansSemiBold'),
            ),
          ],
        ),
      ),
    );
  }

  Widget loadM3uFormWidget(){
    return SizedBox(
      height: 240.0,
      child: SingleChildScrollView(
        child: Form(
          key: loginViewModel.loginFormKey,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppStrings.fullName(context),style: const TextStyle(color: AppColors.whiteColor,fontSize: 14,fontFamily: 'youtubeSansBold'),),
              const SizedBox(height: 6.0),
              TextFieldCustomWidget(
                height: 50.0,
                textEditingController: loginViewModel.fullNameTextEditingController,
                focusNode: loginViewModel.loginFormFocusNodes[0],
                label: AppStrings.enterYourFullName(context),
                autofocus: false,
                obscureText: false,
                validator: null,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.next,
                onFieldSubmitted: (){
                  loginViewModel.loginFormFocusNodes[1].requestFocus();
                },
              ),
              const SizedBox(height: 10.0),
              Text("${AppStrings.m3u(context)} (${AppStrings.required(context)})",style: const TextStyle(color: AppColors.whiteColor,fontSize: 14,fontFamily: 'youtubeSansBold'),),
              const SizedBox(height: 6.0),
              TextFieldCustomWidget(
                height: 50.0,
                validator: ((value) {
                  if (value == null || value.isEmpty) {
                    return "Field Required";
                  }
                  return null;
                }),
                textEditingController: loginViewModel.m3uUrlTextEditingController,
                focusNode: loginViewModel.loginFormFocusNodes[1],
                label: AppStrings.enterM3uUrl(context),
                autofocus: false,
                obscureText: false,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.next,
                onFieldSubmitted: (){
                  loginViewModel.loginFormFocusNodes[2].requestFocus();
                },
              ),
              const SizedBox(height: 10.0),
              Text("EPG URL (Optional)",style: const TextStyle(color: AppColors.whiteColor,fontSize: 14,fontFamily: 'youtubeSansBold'),),
              const SizedBox(height: 6.0),
              TextFieldCustomWidget(
                height: 50.0,
                validator: null,
                textEditingController: loginViewModel.epgUrlTextEditingController,
                focusNode: loginViewModel.loginFormFocusNodes[2],
                label: "Enter XMLTV EPG URL",
                autofocus: false,
                obscureText: false,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (){
                  loginViewModel.loginFormFocusNodes[2].unfocus();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget titleTextAndBackButtonWidget(){
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                textAlign: TextAlign.center,
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${AppStrings.loadYour(context)} ',
                      style: const TextStyle(color: AppColors.primaryColor,fontSize: 24,fontFamily: 'youtubeSansBold'),
                    ),
                    TextSpan(
                      text: AppStrings.m3uPlaylist(context),
                      style: const TextStyle(color: AppColors.whiteColor,fontSize: 24,fontFamily: 'youtubeSansBold'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16.0,),
        backButton()
      ],
    );
  }

  Widget backgroundImageWidget(){
    return Image.asset('assets/images/bg_img.png',fit: BoxFit.fitWidth,);
  }

  Widget backButton(){
    return BouncingAnimation(
      onPressed: (){
        Get.back();
      },
      child: Container(
        height: 30,
        width: 45,
        decoration: BoxDecoration(
          border: Border.all(
            width: 1,
            color: AppColors.greyColor,
          ),
          borderRadius: const BorderRadius.all(Radius.circular(50.0)),
        ),
        child: SvgPicture.asset('assets/icons/back_arrow_icon.svg'),
      ),
    );
  }
}
