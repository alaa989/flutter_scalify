# Quick start

From an empty app to a page that fits a phone, a tablet and a desktop window. It needs Flutter 3.50 or later, which comes with Dart 3.14.

## 1. Add the packages

```shell
flutter pub add flutter_scalify material_ui
```

`material_ui` is Flutter's Material library, which has moved into a package of its own. If your app still imports `package:flutter/material.dart`, run this once:

```shell
dart fix --apply --code=migrate_design_widgets
```

## 2. Set it up

Put a `ScalifyProvider` into the `builder` of your `MaterialApp`, with a `ScalifyTheme` directly below it. `designWidth` and `designHeight` are the size of your design.

```dart
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
      ),
      builder: (context, child) => ScalifyProvider(
        config: const ScalifyConfig(designWidth: 375, designHeight: 812),
        child: ScalifyTheme(child: child!),
      ),
      home: const HomePage(),
    );
  }
}
```

`ScalifyTheme` scales the text and the icons of your theme. Sizes that you write yourself need one of the methods below.

## 3. Build a page

```dart
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Shop')),
    // Not wider than 1200 pixels, and in the middle of a large window.
    body: AppWidthLimiter(
      maxWidth: 1200,
      child: ResponsiveGrid(
        minItemWidth: 150, // as many columns as fit
        padding: context.p(16),
        itemCount: 20,
        itemBuilder: (context, index) => Card(
          child: Center(
            child: Text(
              'Item $index',
              style: TextStyle(fontSize: context.fz(16)),
            ),
          ),
        ),
      ),
    ),
  );
}
```

| Write | For |
|---|---|
| `context.s(48)` | Sizes of any kind. Take this one if you aren't sure |
| `context.fz(16)` | Text of your own |
| `context.iz(24)` | Icons |
| `context.p(16)` | Padding |
| `context.br(12)` | Round corners |
| `context.gap(Spacing.md)` | A gap in a column |
| `context.w(200)`, `context.h(100)` | What should follow the width or the height of the window |

There is a shorter way as well: `48.s`, `16.fz`, `16.p`. These always follow the whole window. The methods of the context follow the nearest `ScalifySection` or `AppWidthLimiter`, if there is one.

## 4. Look at it in other sizes

Run it on a desktop or in a browser, and make the window narrower and wider:

```shell
flutter run -d windows
```

On other systems, write `macos`, `linux` or `chrome` instead of `windows`.

- On a phone there are two columns, and more as soon as there is room.
- Text and gaps grow a little on a large screen, and not in proportion to it.
- Beyond 1200 pixels, the page stays in the middle.

Then make the text larger in the settings of your device. Flutter applies that by itself.

## Where to go next

- [README.md](https://github.com/alaa989/flutter_scalify/blob/main/README.md) explains the sizes, every widget and the known limits.
- [example/](https://github.com/alaa989/flutter_scalify/tree/main/example) is a whole app with a page for each feature. Its inspector simulates windows of any size.
- Coming from 3.x? Read [Moving from 3.x to 4.0.0](https://github.com/alaa989/flutter_scalify/blob/main/README.md#moving-from-3x-to-400).
