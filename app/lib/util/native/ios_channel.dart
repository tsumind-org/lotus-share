import 'dart:async';

import 'package:flutter/services.dart';

const _methodChannel = MethodChannel('ios-delegate-channel');

Future<bool> isReduceMotionEnabledIOS() async {
  return await _methodChannel.invokeMethod('isReduceMotionEnabled') ?? false;
}

/// `true` khi người dùng đã từ chối quyền Mạng cục bộ; `false` khi được phép, chưa trả lời hoặc không biết.
Future<bool> isLocalNetworkDeniedIOS() async {
  return await _methodChannel.invokeMethod<bool>('isLocalNetworkDenied') ?? false;
}
