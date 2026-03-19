import 'package:carousel_slider/carousel_controller.dart';
import 'package:get/get.dart';

class DashboardViewModel extends GetxController{

  CarouselSliderController buttonCarouselController = CarouselSliderController();

  RxInt selectedTabIndex = 0.obs;

  RxInt currentTabIndex = 0.obs;

  var scaffoldKey;


}