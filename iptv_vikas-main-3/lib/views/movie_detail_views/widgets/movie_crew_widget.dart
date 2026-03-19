import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../components/image_custom_widget.dart';
import '../../../src/colors/colors.dart';
import '../../../view_models/login_view_model.dart';

LoginViewModel loginViewModel = Get.find();

class MovieCrewWidget extends StatelessWidget {
  final String? keyValue;
  final int? indexValue;
  const MovieCrewWidget({super.key,this.keyValue,this.indexValue});

  @override
  Widget build(BuildContext context) {
   return Obx((){
     return loginViewModel.moviesDetailAllData[keyValue]![indexValue!].crew.isEmpty?const Offstage():Column(
       mainAxisAlignment: MainAxisAlignment.start,
       crossAxisAlignment: CrossAxisAlignment.start,
       children: [
         const Text("Crew",style: TextStyle(fontSize: 16,color: AppColors.primaryColor,fontFamily: 'youtubeSansBold'),),
         const SizedBox(height: 4.0),
         SizedBox(
           height: 165,
           child: ListView.builder(
             scrollDirection: Axis.horizontal,
             itemCount: loginViewModel.moviesDetailAllData[keyValue]![indexValue!].crew.length,
             itemBuilder: (_,index){
               return Container(
                 padding: const EdgeInsets.all(5.0),
                 child: Column(
                   children: [
                     Container(
                         width:100,
                         height: 120,
                         decoration: const BoxDecoration(
                             color: AppColors.greyColor,
                             borderRadius: BorderRadius.all(Radius.circular(16.0))
                         ),
                         child: ClipRRect(
                             borderRadius: BorderRadius.circular(16.0),
                             child:ImageCustomWidget(
                               url:"http://image.tmdb.org/t/p/w500${loginViewModel.moviesDetailAllData[keyValue]![indexValue!].crew[index]['profile_path']}",
                               errorIcon: "movies_icon",
                               boxFit: BoxFit.cover,
                             )
                         )),
                     const SizedBox(height: 4.0,),
                     SizedBox(
                       width:100,
                       height: 30.0,
                       child: Center(child: Text("${loginViewModel.moviesDetailAllData[keyValue]![indexValue!].crew[index]['name']}",style: const TextStyle(fontSize: 12,color: AppColors.whiteColor,fontFamily: 'youtubeSansSemiBold'),textAlign: TextAlign.center,maxLines: 2,overflow: TextOverflow.ellipsis)
                       ),
                     )
                   ],
                 ),
               );
             },
           ),
         ),
       ],
     );
   });
  }
}
