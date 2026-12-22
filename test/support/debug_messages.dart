import 'package:flutter/foundation.dart';

/// Returns what a debug build prints while [action] runs, instead of printing it.
Future<List<String>> debugMessagesDuring(
  Future<void> Function() action,
) async {
  final messages = <String>[];
  final original = debugPrint;
  debugPrint = (message, {wrapWidth}) => messages.add('$message');
  try {
    await action();
  } finally {
    debugPrint = original;
  }
  return messages;
}
