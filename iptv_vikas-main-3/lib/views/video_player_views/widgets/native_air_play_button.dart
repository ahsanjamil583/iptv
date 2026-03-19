import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class NativeAirPlayButton extends StatelessWidget {
  const NativeAirPlayButton({super.key});

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return const SizedBox(
        width: 40,
        height: 40,
          child: const UiKitView(
            viewType: "AirPlayButton",
            key: ValueKey("AirPlayButton"),
          )
      );
    }
    return const SizedBox.shrink();
  }
}
