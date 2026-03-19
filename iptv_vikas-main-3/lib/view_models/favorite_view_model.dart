import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:quick_iptv_player/components/toast_custom_widget.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../models/custom_models/favorites_data_models/favorite_model.dart';
import '../models/custom_models/favorites_data_models/profile_favorite_model.dart';
import 'firebase_event_view_model.dart';

LoginViewModel loginViewModel = Get.find();

FirebaseEventViewModel firebaseEventViewModel = Get.find();

class FavoriteViewModel extends GetxController{

  RxBool? isFavorite = false.obs;

  RxInt selectedTabIndex = 0.obs;

  bool checkFavoriteItem({name, dataType}) {

    bool? isFavorite = false;

    var favoriteBox = Hive.box<ProfileFavoriteModel>('$dataType');

    var index = favoriteBox.keys.toList().indexOf(loginViewModel.userProfileInformation.value!.name);

    if (index >= 0) {

      ProfileFavoriteModel profileFavoriteModelData = favoriteBox.values.toList()[index];

      var ind = profileFavoriteModelData.favoriteModelData.indexWhere((element) => element.name == name);

      if (ind < 0) {
        isFavorite = false;
      } else {
        isFavorite = true;
      }
    }

    return isFavorite;

  }

  Future<void> addOrRemoveFromFavorites({key, index, name , type , dataType,context,action}) async {
    var favoriteBox = Hive.box<ProfileFavoriteModel>('$dataType');

    if (action=="Remove") {
      //firebaseEventViewModel.firebaseCustomEvent(screenName: 'remove_from_favorite_button');
      var indexValue = favoriteBox.keys.toList().indexOf(loginViewModel.userProfileInformation.value!.name);

      ProfileFavoriteModel profileFavoriteModelData = favoriteBox.values.toList()[indexValue];

      var ind = profileFavoriteModelData.favoriteModelData
          .indexWhere((element) => element.name == name);

      var oldData = profileFavoriteModelData.favoriteModelData;

      oldData.removeAt(ind);

      final profileFavoriteData = ProfileFavoriteModel(
        name: loginViewModel.userProfileInformation.value!.name,
        favoriteModelData: oldData,
      );

      await favoriteBox.putAt(indexValue, profileFavoriteData).then((value) {
        showToast(title: "Removed From Favorite",type: 'Success');
        //showSnackBar('${AppStrings.removedFromFavorite.tr}', AppColors.primaryColor, context,'Success');
      });
    }
    else {
      //firebaseEventViewModel.firebaseCustomEvent(screenName: 'add_to_favorite_button');
      if (favoriteBox.isEmpty) {
        List<FavoriteModel> favoriteData = [
          FavoriteModel(
            index: index,
            type: type,
            key: key,
            name: name,
          )
        ];

        final profileFavoriteData = ProfileFavoriteModel(
          name: loginViewModel.userProfileInformation.value!.name,
          favoriteModelData: favoriteData,
        );

        await favoriteBox.put(loginViewModel.userProfileInformation.value!.name, profileFavoriteData).then((value) {
          showToast(title: "Added To Favorite",type: 'Success');
          //showSnackBar('${AppStrings.addedToFavorite.tr}', AppColors.primaryColor, context,'Success');
        });
      }
      else {
        var indexValue = favoriteBox.keys.toList().indexOf(loginViewModel.userProfileInformation.value!.name);

        if(indexValue>=0){
          ProfileFavoriteModel profileFavoriteModelData =
          favoriteBox.values.toList()[indexValue];

          var newData = FavoriteModel(
            index: index,
            type: type,
            key: key,
            name: name,
          );

          var oldData = profileFavoriteModelData.favoriteModelData;

          oldData.add(newData);

          final profileFavoriteData = ProfileFavoriteModel(
            name: loginViewModel.userProfileInformation.value!.name,
            favoriteModelData: oldData,
          );

          await favoriteBox.putAt(indexValue, profileFavoriteData).then((value) {
            showToast(title: "Added To Favorite",type: 'Success');
            //showSnackBar('${AppStrings.addedToFavorite.tr}', AppColors.primaryColor, context,'Success');
          });
        }
        else{
          List<FavoriteModel> favoriteData = [
            FavoriteModel(
              index: index,
              type: type,
              key: key,
              name: name,
            )
          ];

          final profileFavoriteData = ProfileFavoriteModel(
            name: loginViewModel.userProfileInformation.value!.name,
            favoriteModelData: favoriteData,
          );

          await favoriteBox
              .put(loginViewModel.userProfileInformation.value!.name,
              profileFavoriteData)
              .then((value) {
            showToast(title: "Added To Favorite",type: 'Success');
            //showSnackBar('${AppStrings.addedToFavorite.tr}', AppColors.primaryColor, context,'Success');
          });
        }

      }
    }
  }

}