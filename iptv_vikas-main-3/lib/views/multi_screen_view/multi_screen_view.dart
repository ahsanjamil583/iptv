import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/multi_screen_view_model.dart';
import 'package:quick_iptv_player/views/multi_screen_view/widgets/screen_layout_design_1.dart';
import 'package:quick_iptv_player/views/multi_screen_view/widgets/screen_layout_design_2.dart';
import 'package:quick_iptv_player/views/multi_screen_view/widgets/screen_layout_design_3.dart';
import 'package:quick_iptv_player/views/multi_screen_view/widgets/screen_layout_design_4.dart';
import 'package:quick_iptv_player/views/multi_screen_view/widgets/screen_layout_design_5.dart';
import 'package:quick_iptv_player/views/multi_screen_view/widgets/screen_layout_design_6.dart';
import 'package:volume_controller/volume_controller.dart';

import '../../components/multi_screen_layout_widget.dart';
import '../../components/small_button_custom_widget.dart';
import '../../src/colors/colors.dart';

class MultiScreenView extends StatefulWidget {
  const MultiScreenView({super.key});

  @override
  State<MultiScreenView> createState() => _MultiScreenViewState();
}

class _MultiScreenViewState extends State<MultiScreenView>
    with WidgetsBindingObserver {
  MultiScreenViewModel multiScreenViewModel = Get.find();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  var data = Get.arguments;

  @override
  void initState() {
    // TODO: implement initState
    WidgetsBinding.instance.addObserver(this);
    multiScreenViewModel.selectedEditScreen.value = -1;
    if (data[0] == "multiScreen") {
      if (data.length > 1 && data[1] is List) {
        multiScreenViewModel
            .setPickerContext(List<dynamic>.from(data[1] as List));
      } else {
        multiScreenViewModel.setPickerContext(const <dynamic>[]);
      }
    } else {
      multiScreenViewModel.resetAllValues();
    }

    _listen(multiScreenViewModel.multiScreenType);
    super.initState();
  }

  void _listen(dynamic rx) {
    _subscriptions.add(rx.listen((_) {
      if (mounted) {
        setState(() {});
      }
    }));
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    WidgetsBinding.instance.removeObserver(this);
    for (int i = 0;
        i < multiScreenViewModel.betterPlayerControllers.length;
        i++) {
      if (multiScreenViewModel.betterPlayerControllers[i] != null) {
        multiScreenViewModel.betterPlayerControllers[i]!.pause();
        multiScreenViewModel.betterPlayerControllers[i]!.dispose();
      }
    }
    multiScreenViewModel.resetAllValues();
    if (data[0] == "liveTvScreen") {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
    super.dispose();
  }

  @override
  Future<void> didChangeAppLifecycleState(AppLifecycleState state) async {
    super.didChangeAppLifecycleState(state);
    switch (state) {
      case AppLifecycleState.hidden:
        break;
      case AppLifecycleState.inactive:
        for (int i = 0;
            i < multiScreenViewModel.betterPlayerControllers.length;
            i++) {
          if (multiScreenViewModel.betterPlayerControllers[i] != null) {
            multiScreenViewModel.videoPlayerVolumes[i] = 0;
          }
        }
        break;
      case AppLifecycleState.resumed:
        for (int i = 0;
            i < multiScreenViewModel.betterPlayerControllers.length;
            i++) {
          if (multiScreenViewModel.betterPlayerControllers[i] != null) {
            multiScreenViewModel.betterPlayerControllers[i]!.play();
            if (i == 0) {
              var val = await VolumeController.instance.getVolume();
              var volume = val * 100;
              multiScreenViewModel.videoPlayerVolumes[i] = volume.toInt();
            }
          }
        }

        break;
      case AppLifecycleState.paused:
        for (int i = 0;
            i < multiScreenViewModel.betterPlayerControllers.length;
            i++) {
          if (multiScreenViewModel.betterPlayerControllers[i] != null) {
            multiScreenViewModel.betterPlayerControllers[i]!.pause();
          }
        }
        break;
      case AppLifecycleState.detached:
        break;
    }
  }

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
              Expanded(
                child: layoutWidget(),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget layoutWidget() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final child = multiScreenViewModel.multiScreenType.value == 0
            ? multiScreenLayoutWidget(data, context)
            : showWhichLayout(multiScreenViewModel.multiScreenType.value);

        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: SizedBox(
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            child: Center(
              child: child,
            ),
          ),
        );
      },
    );
  }

  Widget showWhichLayout(value) {
    if (value == 1) {
      return ScreenLayoutDesign1(
        whichScreen: data[0],
      );
    } else if (value == 2) {
      return ScreenLayoutDesign2(
        whichScreen: data[0],
      );
    } else if (value == 3) {
      return ScreenLayoutDesign3(
        whichScreen: data[0],
      );
    } else if (value == 4) {
      return ScreenLayoutDesign4(
        whichScreen: data[0],
      );
    } else if (value == 5) {
      return ScreenLayoutDesign5(
        whichScreen: data[0],
      );
    } else {
      return ScreenLayoutDesign6(
        whichScreen: data[0],
      );
    }
  }

  Widget appBarWidget() {
    return Padding(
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
          const Expanded(
              child: Text(
            "Multi Screen",
            maxLines: 1,
            textAlign: TextAlign.start,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 22,
                color: AppColors.whiteColor,
                fontFamily: 'youtubeSansBold'),
          )),
        ],
      ),
    );
  }
}
