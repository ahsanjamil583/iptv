import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';  // ✅ Add this import
import 'package:quick_iptv_player/view_models/firebase_event_view_model.dart';

import '../../components/small_button_custom_widget.dart';
import '../../src/colors/colors.dart';
import 'widgets/automation_setting_widget.dart';
import 'widgets/general_setting_widget.dart';
import 'widgets/stream_format_setting_widget.dart';
import 'package:flutter/foundation.dart'; 

class SettingView extends StatefulWidget {
  const SettingView({super.key});

  @override
  State<SettingView> createState() => _SettingViewState();
}

class _SettingViewState extends State<SettingView> {

  FirebaseEventViewModel firebaseEventViewModel = Get.find();

  @override
  void initState() {
    super.initState();
    firebaseEventViewModel.firebaseCustomEvent(screenName: 'setting_screen');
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
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              appBarWidget(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 0.0),
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        const GeneralSettingWidget(),
                        const SizedBox(height: 20.0),
                        const StreamFormatSettingWidget(),
                        const SizedBox(height: 20.0),
                        const AutomationSettingWidget(),
                        
                        // ✅ DEBUG SECTION - ADD THIS
                       if (true) ...[  // Changed from kDebugMode to true
  const SizedBox(height: 30),
  _buildDebugSection(),
]
                      ],
                    ),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget appBarWidget(){
    return  Padding(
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
          const Expanded(child: Text("Settings",
            maxLines: 1,
            textAlign: TextAlign.start,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 22,color: AppColors.whiteColor,fontFamily: 'youtubeSansBold'),
          )),
        ],
      ),
    );
  }
  
  // ✅ NEW METHOD - Debug Section
  Widget _buildDebugSection() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.2),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.orange.withOpacity(0.5)),
          ),
          child: const Row(
            children: [
              Icon(Icons.bug_report, color: Colors.orange, size: 20),
              SizedBox(width: 8),
              Text(
                'DEBUG MODE - Testing Only',
                style: TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.warning, color: Colors.red, size: 24),
          ),
          title: const Text(
            'Test Crash',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          subtitle: const Text(
            'Force app to crash (tests Crashlytics)',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          trailing: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.arrow_forward, color: Colors.red, size: 16),
          ),
          onTap: _showCrashDialog,
        ),
        const SizedBox(height: 20),
      ],
    );
  }
  
  // ✅ NEW METHOD - Crash Dialog
  void _showCrashDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Row(
          children: [
            Icon(Icons.warning, color: Colors.red, size: 28),
            SizedBox(width: 8),
            Text(
              'Test Crash',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: const Text(
          'This will force the app to crash immediately.\n\n'
          'Crashlytics should report this crash in the Firebase console.\n\n'
          '⚠️ Only use this for testing!',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CANCEL',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Small delay to allow dialog to close
              Future.delayed(const Duration(milliseconds: 500), () {
                FirebaseCrashlytics.instance.crash();
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('CRASH NOW'),
          ),
        ],
      ),
    );
  }
}