import Flutter
import UIKit
import AVKit
import AVFoundation

final class AirPlayStatusBridge: NSObject {
    static let shared = AirPlayStatusBridge()

    private var channel: FlutterMethodChannel?
    private var isObserving = false

    private override init() {
        super.init()
    }

    func configure(binaryMessenger: FlutterBinaryMessenger) {
        channel = FlutterMethodChannel(
            name: "com.nimdechavest.iptvplayer/airplay",
            binaryMessenger: binaryMessenger
        )
        startObservingIfNeeded()
        publishCurrentStatus()
    }

    private func startObservingIfNeeded() {
        guard !isObserving else { return }
        isObserving = true
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRouteChange),
            name: AVAudioSession.routeChangeNotification,
            object: nil
        )
    }

    @objc private func handleRouteChange(_ notification: Notification) {
        publishCurrentStatus()
    }

    func publishCurrentStatus() {
        let outputs = AVAudioSession.sharedInstance().currentRoute.outputs
        let airPlayRoute = outputs.first { output in
            output.portType == .airPlay
        }

        channel?.invokeMethod("airPlayStatus", arguments: [
            "connected": airPlayRoute != nil,
            "routeName": airPlayRoute?.portName ?? "AirPlay"
        ])
    }
}

class AirPlayButtonFactory: NSObject, FlutterPlatformViewFactory {
    private var messenger: FlutterBinaryMessenger

    init(messenger: FlutterBinaryMessenger) {
        self.messenger = messenger
        super.init()
        AirPlayStatusBridge.shared.configure(binaryMessenger: messenger)
    }

    func create(
        withFrame frame: CGRect,
        viewIdentifier viewId: Int64,
        arguments args: Any?
    ) -> FlutterPlatformView {
        return AirPlayButtonView(frame, viewId: viewId, args: args, messenger: messenger)
    }
}

class AirPlayButtonView: NSObject, FlutterPlatformView {
    private var _view: AVRoutePickerView

    init(_ frame: CGRect,
         viewId: Int64,
         args: Any?,
         messenger: FlutterBinaryMessenger?) {
        _view = AVRoutePickerView(frame: frame)
        _view.activeTintColor = .white
        _view.tintColor = .white
        super.init()
        AirPlayStatusBridge.shared.publishCurrentStatus()
    }

    func view() -> UIView {
        return _view
    }
}
