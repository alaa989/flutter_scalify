import 'package:flutter_driver/flutter_driver.dart';
import 'package:integration_test/integration_test_driver.dart';

/// Runs on the computer, and writes what `integration_test/frame_times_test.dart` has recorded
/// into `build/`.
Future<void> main() => integrationDriver(
  responseDataCallback: (timelines) async {
    for (final MapEntry(key: name, value: timeline) in timelines!.entries) {
      await TimelineSummary.summarize(
        Timeline.fromJson(timeline as Map<String, dynamic>),
      ).writeTimelineToFile(name);
    }
  },
);
