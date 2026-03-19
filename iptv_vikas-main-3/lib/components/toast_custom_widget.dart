import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

showToast({title,type}){
  Fluttertoast.showToast(
      msg: "$title",
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.TOP,
      timeInSecForIosWeb: 1,
      backgroundColor: type=="Error"?Colors.red:Colors.green,
      textColor: Colors.white,
      fontSize: 16.0
  );
}