package com.nimdechavest.iptvplayer;

import android.os.Build;
import android.content.res.Configuration;
import fl.pip.PipPlugin; 
import fl.pip.FlPiPActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlPiPActivity {
    private static final String ANDROID_PLAYBACK_CHANNEL =
            "com.nimdechavest.iptvplayer/android_playback";
    
    @Override
    public void configureFlutterEngine(FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        // Register PipPlugin manually
        flutterEngine.getPlugins().add(new PipPlugin());

        new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(),
                ANDROID_PLAYBACK_CHANNEL
        ).setMethodCallHandler((call, result) -> {
            if ("getDeviceInfo".equals(call.method)) {
                java.util.HashMap<String, Object> payload = new java.util.HashMap<>();
                payload.put("manufacturer", Build.MANUFACTURER);
                payload.put("brand", Build.BRAND);
                payload.put("model", Build.MODEL);
                payload.put("device", Build.DEVICE);
                payload.put("sdkInt", Build.VERSION.SDK_INT);
                result.success(payload);
            } else {
                result.notImplemented();
            }
        });
    }
    
    // ✅ ADD THIS - PiP mode change listener
    @Override
    public void onPictureInPictureModeChanged(boolean isInPictureInPictureMode, Configuration newConfig) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig);
        // You can notify Flutter about PiP mode change if needed
        // This is optional but good to have
    }

    @Override
    public void onUserLeaveHint() {
        super.onUserLeaveHint();
        PipPlugin.onUserLeaveHint();
    }
    
    // ✅ ADD THIS - Handle back button in PiP mode
    @Override
    public void onBackPressed() {
        if (isInPictureInPictureMode()) {
            // In PiP mode, back button should NOT close the app
            // Just do nothing or move to home
            moveTaskToBack(true);
        } else {
            super.onBackPressed();
        }
    }
}
