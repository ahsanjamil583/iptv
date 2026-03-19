package fl.pip;

import android.app.Activity;
import android.app.AppOpsManager;
import android.app.PictureInPictureParams;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.graphics.Rect;
import android.net.Uri;
import android.os.Build;
import android.os.Process;
import android.provider.Settings;
import android.util.Rational;
import android.view.View;

import androidx.annotation.NonNull;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.embedding.engine.plugins.activity.ActivityAware;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.MethodChannel.MethodCallHandler;
import io.flutter.plugin.common.MethodChannel.Result;

public class PipPlugin implements FlutterPlugin, MethodCallHandler, ActivityAware {
    private static PipPlugin instance;

    private MethodChannel channel;
    private Activity activity;
    private Context context;
    private boolean autoPipEnabled = false;

    public PipPlugin() {
        instance = this;
    }

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        instance = this;
        context = binding.getApplicationContext();
        channel = new MethodChannel(binding.getBinaryMessenger(), "pip_permission_channel");
        channel.setMethodCallHandler(this);
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull Result result) {
        switch (call.method) {
            case "checkPiPPermission":
                result.success(checkPiPPermission());
                break;
            case "enterPipMode":
                Integer aspectRatioWidth = call.argument("aspectRatioWidth");
                Integer aspectRatioHeight = call.argument("aspectRatioHeight");
                result.success(enterPipMode(aspectRatioWidth, aspectRatioHeight));
                break;
            case "isPipAvailable":
                result.success(isPipAvailable());
                break;
            case "openPipSettings":
                openPipSettings();
                result.success(null);
                break;
            case "setAutoPipEnabled":
                autoPipEnabled = Boolean.TRUE.equals(call.argument("enabled"));
                result.success(autoPipEnabled);
                break;
            default:
                result.notImplemented();
                break;
        }
    }

    private boolean checkPiPPermission() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O || activity == null || context == null) {
            return false;
        }

        if (!isPipAvailable()) {
            return false;
        }

        try {
            AppOpsManager appOpsManager =
                    (AppOpsManager) context.getSystemService(Context.APP_OPS_SERVICE);
            if (appOpsManager == null) {
                return true;
            }

            int mode = appOpsManager.checkOpNoThrow(
                    AppOpsManager.OPSTR_PICTURE_IN_PICTURE,
                    Process.myUid(),
                    context.getPackageName()
            );

            return mode == AppOpsManager.MODE_ALLOWED || mode == AppOpsManager.MODE_DEFAULT;
        } catch (Exception exception) {
            return true;
        }
    }

    private boolean isPipAvailable() {
        return Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
                && activity != null
                && activity.getPackageManager().hasSystemFeature(
                PackageManager.FEATURE_PICTURE_IN_PICTURE
        );
    }

    private boolean enterPipMode(Integer aspectRatioWidth, Integer aspectRatioHeight) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O || activity == null) {
            return false;
        }

        if (!checkPiPPermission() || activity.isInPictureInPictureMode()) {
            return false;
        }

        int safeWidth = aspectRatioWidth != null && aspectRatioWidth > 0 ? aspectRatioWidth : 4;
        int safeHeight = aspectRatioHeight != null && aspectRatioHeight > 0 ? aspectRatioHeight : 3;

        PictureInPictureParams.Builder builder = new PictureInPictureParams.Builder()
                .setAspectRatio(new Rational(safeWidth, safeHeight));

        View decorView = activity.getWindow() != null ? activity.getWindow().getDecorView() : null;
        if (decorView != null) {
            builder.setSourceRectHint(new Rect(0, 0, decorView.getWidth(), decorView.getHeight()));
        }

        return activity.enterPictureInPictureMode(builder.build());
    }

    private void openPipSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && context != null) {
            Intent intent = new Intent(
                    "android.settings.PICTURE_IN_PICTURE_SETTINGS",
                    Uri.parse("package:" + context.getPackageName())
            );
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            context.startActivity(intent);
        }
    }

    public static void onUserLeaveHint() {
        if (instance != null) {
            instance.handleUserLeaveHint();
        }
    }

    private void handleUserLeaveHint() {
        if (autoPipEnabled) {
            enterPipMode(4, 3);
        }
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        if (channel != null) {
            channel.setMethodCallHandler(null);
        }
    }

    @Override
    public void onAttachedToActivity(@NonNull ActivityPluginBinding binding) {
        activity = binding.getActivity();
    }

    @Override
    public void onDetachedFromActivity() {
        activity = null;
    }

    @Override
    public void onReattachedToActivityForConfigChanges(@NonNull ActivityPluginBinding binding) {
        activity = binding.getActivity();
    }

    @Override
    public void onDetachedFromActivityForConfigChanges() {
        activity = null;
    }
}
