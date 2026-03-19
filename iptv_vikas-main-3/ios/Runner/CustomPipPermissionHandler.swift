//
//  CustomPipPermissionHandler.swift
//  Runner
//
//  Created by SindhuVikas on 18/04/25.
//

import Flutter
import UIKit

@objc class CustomPipPermissionHandler: NSObject {
  static func register(with controller: FlutterViewController) {
    let channel = FlutterMethodChannel(name: "pip_permission_channel", binaryMessenger: controller.binaryMessenger)

    channel.setMethodCallHandler { (call, result) in
      if call.method == "checkPiPPermission" {
        result(true) // iOS doesn't require PiP permission
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
