import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:quick_iptv_player/components/toast_custom_widget.dart';
import 'package:quick_iptv_player/models/custom_models/user_profile_data_models/user_profile_data_model.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../components/button_custom_widget.dart';
import '../../components/custom_animation/bouncing_animation.dart';
import '../../components/text_field_custom_widget.dart';
import '../../src/colors/colors.dart';
import '../../src/constants/constants.dart';
import '../../src/strings/strings.dart';
import '../../view_models/firebase_event_view_model.dart';
import '../../view_models/login_view_model.dart';

class AddApiView extends StatefulWidget {
  const AddApiView({super.key});

  @override
  State<AddApiView> createState() => _AddApiViewState();
}

class _AddApiViewState extends State<AddApiView> {

  LoginViewModel loginViewModel = Get.find();

  FirebaseEventViewModel firebaseEventViewModel = Get.find();


  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    firebaseEventViewModel.firebaseCustomEvent(screenName: 'login_with_api_screen');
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
              Align(
               alignment: Alignment.bottomCenter,
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        titleTextAndBackButtonWidget(),
                        const SizedBox(height: 20.0,),
                        addApiCodeFormWidget(),
                        const SizedBox(height: 30.0,),
                        ButtonCustomWidget(
                          height: 50.0,
                          title: AppStrings.addPlaylist(context),
                          buttonColor: AppColors.primaryColor,
                          onTap: () async {
                            if(loginViewModel.loginFormKey.currentState!.validate()){
                              var profilesBox = await Hive.box<UserProfileDataModel>('profiles');

                              final inputUserName = loginViewModel.usernameTextEditingController!.text.trim();
                              final inputHostUrl = loginViewModel.hostUrlTextEditingController!.text.trim();
                              final isMatched = profilesBox.values.any((profile) =>
                                  profile.loginType == 'api' &&
                                  profile.userName.trim() == inputUserName &&
                                  profile.url.trim() == inputHostUrl);


                              if(isMatched){
                                showToast(
                                  title: 'This Xtream username is already saved on this device. Switch to that profile or delete it first.',
                                  type: "Error",
                                );
                              }
                              else{
                                loginViewModel.logoutAllProfiles();

                                loginViewModel.loginStatusApiCalling(
                                  name: loginViewModel.fullNameTextEditingController!.text,
                                  userName: loginViewModel.usernameTextEditingController!.text.trim(),
                                  password: loginViewModel.passwordTextEditingController!.text.trim(),
                                  hostUrl: loginViewModel.hostUrlTextEditingController!.text.trim(),
                                  fullUrl: '',
                                  loginType: 'api',
                                );
                              }
                            }
                          },
                        ),
                        const SizedBox(height: 20.0,),
                        termOfUseTextWidget(),
                        const SizedBox(height: 50.0,),
                      ],
                    ),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget addApiCodeFormWidget(){
    return SizedBox(
      height: 335.0,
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
                autofocus: false,
                validator: null,
                textEditingController: loginViewModel.fullNameTextEditingController,
                focusNode: loginViewModel.loginFormFocusNodes[0],
                label: AppStrings.enterYourFullName(context),
                obscureText: false,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.next,
                onFieldSubmitted: (){
                  loginViewModel.loginFormFocusNodes[1].requestFocus();
                },
              ),
              const SizedBox(height: 10.0),
              Text("${AppStrings.userName(context)} (${AppStrings.required(context)})",style: const TextStyle(color: AppColors.whiteColor,fontSize: 14,fontFamily: 'youtubeSansBold'),),
              const SizedBox(height: 6.0),
              TextFieldCustomWidget(
                height: 50.0,
                autofocus: false,
                validator: ((value) {
                  if (value == null || value.isEmpty) {
                    return "Field Required";
                  }
                  return null;
                }),
                textEditingController: loginViewModel.usernameTextEditingController,
                focusNode: loginViewModel.loginFormFocusNodes[1],
                label: AppStrings.enterYourUsername(context),
                obscureText: false,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.next,
                onFieldSubmitted: (){
                  loginViewModel.loginFormFocusNodes[2].requestFocus();
                },
              ),
              const SizedBox(height: 10.0),
              Text("${AppStrings.password(context)} (${AppStrings.required(context)})",style: const TextStyle(color: AppColors.whiteColor,fontSize: 14,fontFamily: 'youtubeSansBold'),),
              const SizedBox(height: 6.0),
              TextFieldCustomWidget(
                height: 50.0,
                autofocus: false,
                validator: ((value) {
                  if (value == null || value.isEmpty) {
                    return "Field Required";
                  }
                  return null;
                }),
                textEditingController: loginViewModel.passwordTextEditingController,
                focusNode: loginViewModel.loginFormFocusNodes[2],
                label: AppStrings.enterPassword(context),
                obscureText: true,
                passwordField: true,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.next,
                onFieldSubmitted: (){
                  loginViewModel.loginFormFocusNodes[3].requestFocus();
                },
              ),
              const SizedBox(height: 10.0),
              Text("${AppStrings.hostUrl(context)} (${AppStrings.required(context)})",style: const TextStyle(color: AppColors.whiteColor,fontSize: 14,fontFamily: 'youtubeSansBold'),),
              const SizedBox(height: 6.0),
              TextFieldCustomWidget(
                height: 50.0,
                autofocus: false,
                validator: ((value) {
                  if (value == null || value.isEmpty) {
                    return "Field Required";
                  }
                  return null;
                }),
                textEditingController: loginViewModel.hostUrlTextEditingController,
                focusNode: loginViewModel.loginFormFocusNodes[3],
                label: AppStrings.hostUrlExample(context),
                obscureText: false,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (){
                  loginViewModel.loginFormFocusNodes[3].unfocus();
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
                      text: '${AppStrings.add(context)} ',
                      style: const TextStyle(color: AppColors.primaryColor,fontSize: 24,fontFamily: 'youtubeSansBold'),
                    ),
                    TextSpan(
                      text: AppStrings.yourXtreamCode(context),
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
              recognizer: TapGestureRecognizer()..onTap = () async {
                await launchUrl(
                Uri.parse("${Constants.termOfUse}"),
                mode: LaunchMode.externalApplication);
              },
              text: AppStrings.termsOfUse(context),
              style: const TextStyle(color: AppColors.primaryColor,fontSize: 16,fontFamily: 'youtubeSansSemiBold'),
            ),
          ],
        ),
      ),
    );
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
