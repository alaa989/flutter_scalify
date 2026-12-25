# The example of flutter_scalify

A small shop for art prints that fits a phone of 240×390 as well as a large desktop window, and a page for every feature of the package.

```shell
cd example
flutter run
```

The download from pub.dev has no folders for the platforms. There, run `flutter create .` first.

It starts in **English**, whatever the language of your device is. The button with the translate icon in the bar changes the whole app to **Arabic**, from right to left, and back. The open page, the text in a form and the place in a list stay. It is the same setting as the language on the page "Settings" and in the inspector. Where the bar has no room for the button, on a watch and on a second page of a very small phone, use one of those.

It works without a network: all pictures are in the app. Only the web version loads Flutter's engine and its fonts from Google's servers.

## The shop

| Page | What to look at |
|---|---|
| **Home** | A bar, a rail or a sidebar, depending on the window. Four numbers in one, two or four columns. A ring that keeps its proportions (`ScalifyBox`), and a chart that follows its own width (`ContainerQuery`) |
| **Catalog** | A grid with as many columns as fit. In a wide window, the details of a print are beside it, and in a narrow one on a page of their own, with a picture that closes to a title (`ScalifySliverAppBar`). They stand below each other or side by side, depending on their own space (`AdaptiveContainer`) |
| **Orders** | 200 orders: cards on a phone, and a table that can be sorted in a wider window (`ResponsiveTable`) |
| **Settings** | A form that keeps its text and its focus while the phone is turned. Also the language, the colors and the text size of the app |

## The lab

28 pages, one for each feature. Each has a demo that you can change, the live values, an explanation, and the code to copy:

- **Sizes:** numbers and methods, shares of the window, padding, gaps, corners, spacing tokens, the theme, watches
- **Parts of a page:** sections, the width limiter, insets, container queries, `AdaptiveContainer`, `ScalifyBox`
- **Layout by class:** values, grid, flex, wrap, orientation, visibility, constraints, navigation, transitions
- **Content and tools:** text, images, tables, slivers, the debug panel

## The inspector

The button with the sliders opens it. It simulates a window of any size up to 5120×2880, a watch, a notch, a keyboard, larger text and the text sizes of Android 14, changes the language, the direction, the theme and every setting of the package, and shows the four scales. It also counts what is built again.

## How it is built

The setup is the one that the package supports, in [`lib/app/example_app.dart`](lib/app/example_app.dart): a `ScalifyProvider` in the `builder` of the `MaterialApp`, and a `ScalifyTheme` directly below it. Your own app needs nothing else. The simulated window, the inspector and the counters around it are tools of this example.

Worth a look for your own app:

- [`lib/app/app_shell.dart`](lib/app/app_shell.dart): tabs with pages of their own, and Android's back button
- [`lib/shared/list_with_details.dart`](lib/shared/list_with_details.dart): what is open stays open when the window gets wider or narrower
- [`lib/shared/focus_in_sight.dart`](lib/shared/focus_in_sight.dart): the Tab key scrolls to whatever it comes to
- [`lib/shared/app_page.dart`](lib/shared/app_page.dart): a page that isn't wider than 1200 pixels, while its bar reaches the edges

## What was checked

- **Real:** windows on Windows from 240×390 to 1709×1047, and a Redmi Note 8, also with its display set to 240×390, 240×427 and 320×568. In both languages, light and dark, with text at 1.0×, 1.4× and 2.0×.
- **Simulated,** in the inspector: 1920×1080 to 5120×2880, and a watch of 200×200.
- **Not checked:** iOS, macOS and Linux.

The tests of the example open every page in 15 windows from 240×390 to 5120×2880: `flutter test`.

## Measure it yourself

[`integration_test/frame_times_test.dart`](integration_test/frame_times_test.dart) records Flutter's timeline while the example scrolls, turns, types and changes tabs. With a phone connected, in this folder:

```shell
flutter drive --profile --no-dds --endless-trace-buffer --driver=test_driver/integration_test.dart --target=integration_test/frame_times_test.dart
```

`build/` then has two files for each part: one for a viewer like Perfetto, and one with the times. What came out on a Redmi Note 8 is in the [README of the package](https://github.com/alaa989/flutter_scalify/blob/main/README.md#performance).
