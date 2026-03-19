import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';
import 'package:flutter/foundation.dart'; 

class PerformanceMonitorWidget extends StatefulWidget {
  final Widget child;
  
  const PerformanceMonitorWidget({
    super.key,
    required this.child,
  });

  @override
  State<PerformanceMonitorWidget> createState() => _PerformanceMonitorWidgetState();
}

class _PerformanceMonitorWidgetState extends State<PerformanceMonitorWidget>
    with WidgetsBindingObserver {
  final frameTimes = <Duration>[];
  final maxFrames = 60;
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }
  
  void _onTimings(List<FrameTiming> timings) {
    for (var timing in timings) {
      final frameTime = timing.totalSpan;
      frameTimes.add(frameTime);
      
      if (frameTimes.length > maxFrames) {
        frameTimes.removeAt(0);
      }
      
      // Check for slow frames (>16ms for 60fps)
      if (frameTime > const Duration(milliseconds: 16)) {
        debugPrint('[Performance] Slow frame: ${frameTime.inMilliseconds}ms');
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (kDebugMode) _buildDebugOverlay(),
      ],
    );
  }
  
  Widget _buildDebugOverlay() {
    if (frameTimes.isEmpty) return const SizedBox.shrink();
    
    final avgFrameTime = frameTimes.reduce((a, b) => a + b) ~/ frameTimes.length;
    final fps = (1000 / avgFrameTime.inMilliseconds).round();
    
    return Positioned(
      top: 40,
      right: 10,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          'FPS: $fps',
          style: TextStyle(
            color: fps > 50 ? Colors.green : (fps > 30 ? Colors.orange : Colors.red),
            fontSize: 10,
          ),
        ),
      ),
    );
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}