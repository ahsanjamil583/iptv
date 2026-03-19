// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:quick_iptv_player/view_models/login_view_model.dart';
//
// import '../../src/colors/colors.dart';
// import '../../src/strings/strings.dart';
//
// class LoadDataView extends StatefulWidget {
//   const LoadDataView({super.key});
//
//   @override
//   State<LoadDataView> createState() => _LoadDataViewState();
// }
//
// class _LoadDataViewState extends State<LoadDataView> {
//
//   LoginViewModel loginViewModel = Get.find();
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: AppColors.backgroundColor,
//       body: SafeArea(
//         child: Obx((){
//           return SizedBox(
//             height: Get.size.height,
//             width: Get.size.width,
//             child: Stack(
//               children: [
//                 backgroundImageWidget(),
//                 Positioned(
//                   bottom: 50.0,
//                   left: 16.0,
//                   right: 16.0,
//                   child: Column(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       titleAndTaglineTextWidget(),
//                       const SizedBox(height: 20.0,),
//                       Row(
//                         crossAxisAlignment: CrossAxisAlignment.center,
//                         mainAxisAlignment: MainAxisAlignment.center,
//                         children: [
//                           Expanded(child: customCardWidget(title: AppStrings.liveTv.tr,subtitle: loginViewModel.updatingLiveTvDetailData.value)),
//                           const SizedBox(width: 16.0,),
//                           Expanded(child: customCardWidget(title: AppStrings.movies.tr,subtitle: loginViewModel.updatingMovieDetailData.value)),
//                           const SizedBox(width: 16.0,),
//                           Expanded(child: customCardWidget(title: AppStrings.series.tr,subtitle: loginViewModel.updatingSeriesDetailData.value)),
//                         ],
//                       ),
//                       const SizedBox(height: 16.0,),
//                       customCardWidget(title: AppStrings.epg.tr,subtitle: loginViewModel.updatingEpgDetailData.value),
//                       const SizedBox(height: 60.0,),
//                       loginViewModel.nowUpdatingDataOf.value.isEmpty?
//                       Center(child: Text("${AppStrings.pleaseWait.tr} ....",style: const TextStyle(color: AppColors.whiteColor,fontSize: 16,fontFamily: 'youtubeSansSemiBold'),textAlign: TextAlign.center)):
//                       Center(
//                         child: Column(
//                           mainAxisAlignment: MainAxisAlignment.center,
//                           crossAxisAlignment: CrossAxisAlignment.center,
//                           children: [
//                             Text("${AppStrings.nowUpdating.tr} ${loginViewModel.nowUpdatingDataOf.value}",style: const TextStyle(color: AppColors.whiteColor,fontSize: 16,fontFamily: 'youtubeSansSemiBold'),textAlign: TextAlign.center),
//                             Text("${AppStrings.pleaseWait.tr} ....",style: const TextStyle(color: AppColors.greyColor,fontSize: 16,fontFamily: 'youtubeSansSemiBold'),textAlign: TextAlign.center)
//                           ],
//                         ),
//                       )
//                     ],
//                   ),
//                 )
//               ],
//             ),
//           );
//         }),
//       ),
//     );
//   }
//
//
//   Widget titleAndTaglineTextWidget(){
//     return Column(
//       mainAxisAlignment: MainAxisAlignment.start,
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text.rich(
//           textAlign: TextAlign.start,
//           TextSpan(
//             children: [
//               TextSpan(
//                 text: '${AppStrings.update.tr} ',
//                 style: const TextStyle(color: AppColors.primaryColor,fontSize: 24,fontFamily: 'youtubeSansBold'),
//               ),
//               TextSpan(
//                 text: AppStrings.mediaContents.tr,
//                 style: const TextStyle(color: AppColors.whiteColor,fontSize: 24,fontFamily: 'youtubeSansBold'),
//               ),
//             ],
//           ),
//         ),
//         const SizedBox(height: 6.0,),
//         Text(AppStrings.welcomeBack.tr,style: const TextStyle(color: AppColors.greyColor,fontSize: 14,fontFamily: 'youtubeSansSemiBold'),)
//       ],
//     );
//   }
//
//   Widget customCardWidget({title, subtitle}){
//     return Container(
//       decoration: BoxDecoration(
//           border: Border.all(color: AppColors.greyColor),
//           borderRadius: const BorderRadius.all(Radius.circular(16.0))
//       ),
//       height: 90,
//       width: Get.size.width,
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.center,
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Text("$title",style:  const TextStyle(color: AppColors.primaryColor,fontSize: 14,fontFamily: 'youtubeSansBold'),textAlign: TextAlign.center),
//           Text("$subtitle",style: const TextStyle(color: AppColors.greyColor,fontSize: 12, fontFamily: 'youtubeSansSemiBold'),textAlign: TextAlign.center)
//         ],
//       ),
//     );
//   }
//
//   Widget backgroundImageWidget(){
//     return Image.asset('assets/images/bg_img.png',fit: BoxFit.fitWidth,);
//   }
// }
