import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../models/custom_models/user_account_detail_models/user_account_detail_model.dart';

LoginViewModel loginViewModel = Get.find();

class UserAccountDetailViewModel extends GetxController{

  final userAccountDetail = Rxn<UserAccountDetailModel>();

  addUserAccountDetail({accountDetailModel, name , hostUrl}) async {

    var expiryDate = convertTimeStampIntoDate(int.parse(accountDetailModel.userInfo!.expDate.toString()));
    var createDate = convertTimeStampIntoDate(int.parse(accountDetailModel.userInfo!.createdAt.toString()));

    userAccountDetail.value = UserAccountDetailModel(
      accountStatus: accountDetailModel.userInfo!.status.toString(),
      activeConnections: accountDetailModel.userInfo!.activeCons.toString(),
      createdAt: createDate,
      expiryDate: expiryDate,
      isTrialAccount: accountDetailModel.userInfo!.isTrial=="0"?"No":"Yes",
      maxConnections: accountDetailModel.userInfo!.maxConnections.toString(),
      userName: accountDetailModel.userInfo!.username.toString(),
      password: accountDetailModel.userInfo!.password.toString(),
      hostUrl: hostUrl,
    );

    var userAccountDetailBox = Hive.box<UserAccountDetailModel>('userAccountDetail');

    if(userAccountDetailBox.isEmpty){
      await userAccountDetailBox.put(name, userAccountDetail.value!);
    }
    else{
      if (userAccountDetailBox.keys.toString().contains(name)) {

        var index = userAccountDetailBox.keys.toList().indexWhere((element) => element==name);

        if(index>=0){
          await userAccountDetailBox.putAt(index, userAccountDetail.value!);
        }
      }
      else {

        await userAccountDetailBox.put(name, userAccountDetail.value!);

      }
    }
  }

  getUserAccountDetail() async {

    if(userAccountDetail.value==null){

      var box;

      if(Hive.isBoxOpen('userAccountDetail')){
        box = await Hive.box<UserAccountDetailModel>('userAccountDetail');
      }
      else{
        box = await Hive.box<UserAccountDetailModel>('userAccountDetail');
      }

      if(box.isNotEmpty){

        if(box.keys.contains(loginViewModel.userProfileInformation.value!.name)){

          var index = box.keys.toList().indexOf(loginViewModel.userProfileInformation.value!.name);

          userAccountDetail.value = UserAccountDetailModel(
            userName: box.values.toList()[index].userName,
            accountStatus: box.values.toList()[index].accountStatus,
            expiryDate: box.values.toList()[index].expiryDate,
            isTrialAccount: box.values.toList()[index].isTrialAccount,
            activeConnections: box.values.toList()[index].activeConnections,
            createdAt: box.values.toList()[index].createdAt,
            maxConnections: box.values.toList()[index].maxConnections,
            password: box.values.toList()[index].password,
            hostUrl: box.values.toList()[index].hostUrl,
          );

        }

      }
    }

  }

  String convertTimeStampIntoDate(timeStamp){
    final DateTime date = DateTime.fromMillisecondsSinceEpoch(timeStamp * 1000);
    String  formattedDate = DateFormat('MMMM dd, yyyy').format(date);
    return formattedDate;
  }
}