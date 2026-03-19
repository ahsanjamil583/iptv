// ignore_for_file: must_be_immutable

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/views/multi_screen_view/widgets/single_video_player_widget.dart';
import 'package:volume_controller/volume_controller.dart';

import '../../../view_models/multi_screen_view_model.dart';


class ScreenLayoutDesign5 extends StatefulWidget {
  String? whichScreen;
  ScreenLayoutDesign5({Key? key,this.whichScreen}) : super(key: key);

  @override
  State<ScreenLayoutDesign5> createState() => _ScreenLayoutDesign5State();
}

class _ScreenLayoutDesign5State extends State<ScreenLayoutDesign5> {

  MultiScreenViewModel multiScreenViewModel = Get.find();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    _listen(multiScreenViewModel.isLoading);
    _listen(multiScreenViewModel.videoPlayerControllersInitialized);
    _listen(multiScreenViewModel.videoPlayerVolumes);
    _listen(multiScreenViewModel.isBuffering);
    _listen(multiScreenViewModel.slotErrors);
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
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: 1600,
            height: 900,
            child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SingleVideoPlayerWidget(
                      isLoading: multiScreenViewModel.isLoading[0],
                      isVideoInitialized: multiScreenViewModel.videoPlayerControllersInitialized[0],
                      volume: multiScreenViewModel.videoPlayerVolumes[0],
                      videoController: multiScreenViewModel.videoControllers[0],
                      isBuffering: multiScreenViewModel.isBuffering[0],
                      index:0,
                      onTapFullScreen: (){
                        multiScreenViewModel.onTapFullScreen(index: 0 , whichScreen: widget.whichScreen , context: context);
                      },
                      onTapPlaceholder: (){
                        multiScreenViewModel.onTapPlaceholder(index: 0 , whichScreen: widget.whichScreen , context: context);
                      },
                      onTapVolumeButton: () async {
                        if(multiScreenViewModel.videoPlayerVolumes[0]==0){
                          var val = await VolumeController.instance.getVolume();
                          var volume = val*100;
                          multiScreenViewModel.videoPlayerVolumes[0]=volume.toInt();
                        }
                        else{
                          multiScreenViewModel.videoPlayerVolumes[0]=0;
                        }
                      },
                    ),
                    SingleVideoPlayerWidget(
                      isLoading: multiScreenViewModel.isLoading[1],
                      isVideoInitialized: multiScreenViewModel.videoPlayerControllersInitialized[1],
                      volume: multiScreenViewModel.videoPlayerVolumes[1],
                      videoController: multiScreenViewModel.videoControllers[1],
                      isBuffering: multiScreenViewModel.isBuffering[1],
                      index:1,
                      onTapFullScreen: (){
                        multiScreenViewModel.onTapFullScreen(index: 1 , whichScreen: widget.whichScreen , context: context);
                      },
                      onTapPlaceholder: (){
                        multiScreenViewModel.onTapPlaceholder(index: 1 , whichScreen: widget.whichScreen , context: context);
                      },
                      onTapVolumeButton: () async {
                        if(multiScreenViewModel.videoPlayerVolumes[1]==0){
                          var val = await VolumeController.instance.getVolume();
                          var volume = val*100;
                          multiScreenViewModel.videoPlayerVolumes[1]=volume.toInt();
                        }
                        else{
                          multiScreenViewModel.videoPlayerVolumes[1]=0;
                        }
                      },
                    )
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SingleVideoPlayerWidget(
                      isLoading: multiScreenViewModel.isLoading[2],
                      isVideoInitialized: multiScreenViewModel.videoPlayerControllersInitialized[2],
                      volume: multiScreenViewModel.videoPlayerVolumes[2],
                      videoController: multiScreenViewModel.videoControllers[2],
                      isBuffering: multiScreenViewModel.isBuffering[2],
                      index:2,
                      onTapFullScreen: (){
                        multiScreenViewModel.onTapFullScreen(index: 2 , whichScreen: widget.whichScreen , context: context);
                      },
                      onTapPlaceholder: (){
                        multiScreenViewModel.onTapPlaceholder(index: 2, whichScreen: widget.whichScreen , context: context);
                      },
                      onTapVolumeButton: () async {
                        if(multiScreenViewModel.videoPlayerVolumes[2]==0){
                          var val = await VolumeController.instance.getVolume();
                          var volume = val*100;
                          multiScreenViewModel.videoPlayerVolumes[2]=volume.toInt();
                        }
                        else{
                          multiScreenViewModel.videoPlayerVolumes[2]=0;
                        }
                      },
                    ),
                    SingleVideoPlayerWidget(
                      isLoading: multiScreenViewModel.isLoading[3],
                      isVideoInitialized: multiScreenViewModel.videoPlayerControllersInitialized[3],
                      volume: multiScreenViewModel.videoPlayerVolumes[3],
                      videoController: multiScreenViewModel.videoControllers[3],
                      isBuffering: multiScreenViewModel.isBuffering[3],
                      index:3,
                      onTapFullScreen: (){
                        multiScreenViewModel.onTapFullScreen(index: 3 , whichScreen: widget.whichScreen , context: context);
                      },
                      onTapPlaceholder: (){
                        multiScreenViewModel.onTapPlaceholder(index: 3 , whichScreen: widget.whichScreen , context: context);
                      },
                      onTapVolumeButton: () async {
                        if(multiScreenViewModel.videoPlayerVolumes[3]==0){
                          var val = await VolumeController.instance.getVolume();
                          var volume = val*100;
                          multiScreenViewModel.videoPlayerVolumes[3]=volume.toInt();
                        }
                        else{
                          multiScreenViewModel.videoPlayerVolumes[3]=0;
                        }
                      },
                    )
                  ],
                ),
              )
            ],
          ),
          ),
        );
      },
    );
  }
}
