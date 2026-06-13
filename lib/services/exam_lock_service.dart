import 'package:flutter/services.dart';

class ExamLockService {
  static const MethodChannel _channel =
      MethodChannel('ccsa_app/exam_mode');

  Future<void> enableExamMode() async {
    try {
      await _channel.invokeMethod('enableExamMode');
    } catch (_) {}
  }

  Future<void> disableExamMode() async {
    try {
      await _channel.invokeMethod('disableExamMode');
    } catch (_) {}
  }

  Future<bool> isInMultiWindowMode() async {
    try {
      final result = await _channel.invokeMethod<bool>('isInMultiWindowMode');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }
}
