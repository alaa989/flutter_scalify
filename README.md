# flutter_scalify

[![pub package](https://img.shields.io/pub/v/flutter_scalify.svg)](https://pub.dev/packages/flutter_scalify)

Sizes, text and spacing that follow the window, and widgets that change their layout with it: grids, navigation, tables, images and slivers. One design then works on small phones, tablets and large desktop windows, from left to right and from right to left.

<img src="https://raw.githubusercontent.com/alaa989/flutter_scalify/main/screenshots/desktop.png" alt="The example app in a window of 1280×720: a sidebar, four numbers side by side and a panel beside them" width="100%">

| Tablet window, 768×1024 | Phone, Redmi Note 8 | Laptop window, dark |
|---|---|---|
| <img src="https://raw.githubusercontent.com/alaa989/flutter_scalify/main/screenshots/tablet.png" alt="The same page in a tablet window: a navigation rail and two columns" width="260"> | <img src="https://raw.githubusercontent.com/alaa989/flutter_scalify/main/screenshots/phone.png" alt="The same page on a phone: one column and a bar at the bottom" width="190"> | <img src="https://raw.githubusercontent.com/alaa989/flutter_scalify/main/screenshots/dark.png" alt="200 orders as a table that can be sorted, beside the details of one order, in dark mode" width="400"> |

The same app while its window gets wider and narrower again:

![The example app in a real window, from 390 to 1280 pixels wide and back](https://raw.githubusercontent.com/alaa989/flutter_scalify/main/screenshots/demo.gif)

## Contents

- [When to use it](#when-to-use-it)
- [Requirements](#requirements)
- [Installation](#installation)
- [Setup](#setup)
- [How sizes work](#how-sizes-work)
- [Sizes in your code](#sizes-in-your-code)
- [Settings](#settings)
- [How widgets update](#how-widgets-update)
- [Widgets](#widgets)
- [Accessibility](#accessibility)
- [Right-to-left and localization](#right-to-left-and-localization)
- [Watches](#watches)
- [Several windows](#several-windows)
- [Name clashes](#name-clashes)
- [Known limits](#known-limits)
- [Performance](#performance)
- [Moving from 3.x to 4.0.0](#moving-from-3x-to-400)
- [Coming from flutter_screenutil](#coming-from-flutter_screenutil)
- [Coming from sizer](#coming-from-sizer)
- [Testing an app that uses it](#testing-an-app-that-uses-it)
- [Example](#example)

## When to use it

It fits when

- you have a design for one phone and want its proportions on other phones,
- the app also runs on tablets, foldables, desktops or the web, in windows that people resize,
- you want a grid, a navigation or a table that changes with the window, and pages that keep what somebody has typed.

It is not the right tool when

- your app looks right with Flutter's own sizes. A logical pixel is already about as large on every phone, and `MediaQuery.sizeOf` with a few `if`s may be all you need,
- you have to support Flutter before 3.50, or can't move to `material_ui` yet, see [Requirements](#requirements),
- a whole scene has to be larger or smaller as one picture, like in a game. That is what Flutter's `FittedBox` does.

You don't have to use all of it. The sizes work without the widgets, and most widgets don't care how you write your sizes.

## Requirements

| | |
|---|---|
| Flutter | 3.50 or later |
| Dart | 3.14 or later, which comes with Flutter 3.50 |
| Platforms | Android, iOS, Linux, macOS, web and Windows. [Known limits](#known-limits) says what was tested where |
| Dependencies | One direct dependency: [`material_ui`](https://pub.dev/packages/material_ui), published by flutter.dev. It brings a few packages of its own |

## Installation

```shell
flutter pub add flutter_scalify material_ui
```

Or add both to your `pubspec.yaml` by hand:

```text
dependencies:
  flutter_scalify: ^4.0.0
  material_ui: ^1.14.0
```

and run:

```shell
flutter pub get
```

### Your app has to use `material_ui`

Flutter has moved its Material library into the package `material_ui`, and `package:flutter/material.dart` is deprecated. The two have a `ThemeData`, a `Theme` and localizations of their own, and neither knows the other. This package uses the new one, so the app has to import it too:

```dart
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';
```

An app from `flutter create` in Flutter 3.50.4 already does. An older app needs one command:

```shell
dart fix --apply --code=migrate_design_widgets
```

It changes the imports. If it adds `material_ui: any` to `pubspec.yaml`, write `material_ui: ^1.14.0` there instead. If your app has localizations, `GlobalMaterialLocalizations` now comes from `material_ui` as well, and not from `flutter_localizations`.

In an app that still imports the old library, sizes, grids, sections and text work. But `ThemeData.scale()` doesn't compile, `ScalifyTheme` does nothing for the theme of the app, and `ResponsiveNavigation`, `ResponsiveTable` and `ScalifySliverAppBar` miss that theme and can fail.

If your app has moved, and another package of yours hasn't, `material_ui` has a `MaterialUiCompatibilityBridge` that hands the new theme to old widgets. Put it below `ScalifyTheme`, so that they get the scaled sizes too. It is meant to be temporary, and the analyzer reports it as deprecated:

```dart
MaterialApp(
  builder: (context, child) => ScalifyProvider(
    child: ScalifyTheme(child: MaterialUiCompatibilityBridge(child: child!)),
  ),
  home: const HomePage(),
)
```

## Setup

There is one supported setup: a `ScalifyProvider` in the `builder` of the `MaterialApp`, and a `ScalifyTheme` directly below it. Set `designWidth` and `designHeight` to the size of your design.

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

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: ListView(
        padding: context.p(16),
        children: [
          // The text of the theme is already scaled.
          Text('Welcome', style: Theme.of(context).textTheme.headlineSmall),
          context.gap(Spacing.md),
          Container(
            height: context.s(120),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: context.br(12),
            ),
            child: Text('Card', style: TextStyle(fontSize: context.fz(20))),
          ),
        ],
      ),
    );
  }
}
```

**Why inside the `builder`?** There, the provider is above the navigator, so every page, dialog and menu gets it, and below the window and the theme, which it needs. When the window changes, what uses a size is built again, and the `MaterialApp` is not. Around the `MaterialApp`, a provider would also build the `MaterialApp` again whenever a number extension gets a new value, and its context doesn't have the theme yet. The documentation of 3.x showed it there. Please move it.

Without a provider, the methods of the context throw an error that says so. Extensions on numbers like `16.w` don't: they give the size of the design, and a debug build prints a warning.

## How sizes work

The **shorter side** of the window decides how large things are. So turning a phone changes neither `.s` nor the size of text, and a window of 812×375 has the same ones as a phone of 375×812.

- **Up to 1.2 times the design, sizes follow the window exactly.** On a phone 393 wide, a design of 375 is drawn 1.05 times as large. On very small phones, text stops shrinking at 0.8 times the design, and `.s` at 0.5.
- **Beyond that, they grow slowly.** A large screen shows more content instead of larger controls. Text and icons grow even more slowly than the rest.
- **Text never shrinks below 11 pixels.** Text that was designed smaller than that doesn't shrink at all.
- **`.w` and `.h` also follow the width and the height, but only a little.** Both stay within 1.25 times of `.s`.

In numbers, for a design of 375×812 and the default settings. "Class" decides about the layout of the widgets, and only the width counts for that.

| Window | Class | `16.s` | `16.w` | `16.h` | `16.fz` | `12.fz` | Looked at |
|---|---|---|---|---|---|---|---|
| 240×390 | mobile | 10.2 | 10.2 | 8.2 | 12.8 | 11.0 | real window, phone |
| 240×427 | mobile | 10.2 | 10.2 | 8.4 | 12.8 | 11.0 | real window, phone |
| 320×568 | mobile | 13.7 | 13.7 | 11.2 | 13.7 | 11.0 | real window, phone |
| 375×812 | mobile | 16.0 | 16.0 | 16.0 | 16.0 | 12.0 | real window |
| 393×851 | mobile | 16.8 | 16.8 | 16.8 | 16.8 | 12.6 | phone |
| 812×375 | tablet | 16.0 | 20.0 | 12.8 | 16.0 | 12.0 | real window |
| 768×1024 | tablet | 20.8 | 26.0 | 20.2 | 20.0 | 15.0 | real window |
| 1024×768 | smallDesktop | 20.8 | 26.0 | 16.6 | 20.0 | 15.0 | real window |
| 1280×720 | desktop | 20.6 | 25.8 | 16.5 | 19.9 | 15.0 | real window |
| 1440×900 | desktop | 21.3 | 26.6 | 17.7 | 20.3 | 15.2 | real window |
| 1920×1080 | largeDesktop | 21.9 | 27.4 | 21.3 | 20.6 | 15.4 | simulated |
| 2560×1440 | largeDesktop | 22.9 | 28.6 | 28.4 | 21.1 | 15.8 | simulated |
| 3840×2160 | largeDesktop | 24.3 | 30.4 | 30.4 | 21.8 | 16.3 | simulated |
| 5120×2880 | largeDesktop | 25.4 | 31.7 | 31.7 | 22.3 | 16.7 | simulated |

"Real window" is a window of the example on Windows, and "phone" a Redmi Note 8, which also played the three smaller sizes with Android's own display settings. "Simulated" means the example's own frame, which scales a window of that size down to fit. No screen that large was at hand: the largest real window was 1709×1047.

These sizes come before the system's text size. If somebody has set that to 1.5×, Flutter makes `16.fz` 1.5 times as large, once. From Android 14 on, large text grows a little less than that. The package doesn't touch it.

### The classes

| Class | Width of the window |
|---|---|
| `ScreenType.mobile` | below 600 |
| `ScreenType.tablet` | 600 to 899 |
| `ScreenType.smallDesktop` | 900 to 1199 |
| `ScreenType.desktop` | 1200 to 1799 |
| `ScreenType.largeDesktop` | 1800 and more |
| `ScreenType.watch` | only with [watch support](#watches) |

A phone that is held sideways usually has the class `tablet`, and a very long one `smallDesktop`. `context.responsiveData.isShort` tells it from a real tablet: it is true below 480 pixels of height.

Where a widget or `valueByScreen` has values for some classes only, the others take that of the next smaller class that has one. So `mobile: 1` alone means one column everywhere. A watch without a value takes that of `mobile`.

## Sizes in your code

There are two ways to write the same size. **Methods of the context are the better choice**, because they follow the nearest section and build only the widget that uses them. Extensions on numbers are shorter, and always follow the whole window.

```dart
Container(
  width: context.w(200),
  padding: context.p(16),
  child: Text('Hello', style: TextStyle(fontSize: context.fz(16))),
)

// The same, shorter, and with the size of the window also inside of a section.
Container(
  width: 200.w,
  padding: 16.p,
  child: Text('Hello', style: TextStyle(fontSize: 16.fz)),
)
```

| Number | Context | What it is |
|---|---|---|
| `16.s` | `context.s(16)` | A size of any kind: buttons, cards, gaps. **Take this if you aren't sure** |
| `16.r` `.sc` `.ui` | `context.r(16)` | Other names for `.s` |
| `16.si` | `context.si(16)` | `.s`, rounded to a whole number |
| `16.fz` | `context.fz(16)`, `context.sp(16)` | The size of a text, with its limits. Numbers have no `.sp` |
| `24.iz` | `context.iz(24)` | The size of an icon. It grows like text, but has no limits in pixels |
| `200.w` | `context.w(200)` | Follows the width of the window |
| `100.h` | `context.h(100)` | Follows the height of the window |
| `50.pw` | `context.pw(50)` | 50% of the width of the window, exactly |
| `25.hp` | `context.hp(25)` | 25% of its height, exactly |

When do you need `.w` or `.h`? For something that should use more of a wide or a high window than the rest, like the space at the sides of a page. At 1280×720, `16.w` is 25.8, `16.s` is 20.6 and `16.h` is 16.5. For a square or a circle, use one of them for both sides, and best `.s`.

| Number | Context | What it is |
|---|---|---|
| `16.p` | `context.p(16)` | Padding on all sides, with `.s` |
| `16.ph` `16.pv` | `context.ph(16)` `context.pv(16)` | At the sides, with `.w`. Above and below, with `.h` |
| `16.pt` `.pb` `.pl` `.pr` | `context.pt(16)` … | One side: top, bottom, left, right |
| `16.ps` `16.pe` | `context.ps(16)` `context.pe(16)` | Start and end, which follow the direction of the text |
| `[16, 8].p` | `context.pList([16, 8])` | One number for all sides, two for horizontal and vertical, four for left, top, right, bottom. Any other length is an error |
| `[16, 8, 24, 8].pd` | `context.pd([16, 8, 24, 8])` | The same with start and end instead of left and right |
| `12.br` | `context.br(12)` | Four round corners |
| `12.brt` `.brb` `.brl` `.brr` | `context.brt(12)` … | Two of them: top, bottom, left, right |
| `12.brs` `12.bre` | `context.brs(12)` … | Two of them: start, end |
| `20.sbh` `20.sbw` | `context.sbh(20)` … | A `SizedBox` as a gap in a column or a row |
| `20.sbhw(width: 10)` | `context.sbhw(20, width: 10)` | A `SizedBox` with both, and `.sbwh` the other way round |

Everything horizontal here uses `.w`, and everything vertical `.h`. Only `.p`, a list with one number, and round corners use `.s`. So `16.p` and `[16, 16].p` differ in most windows.

A font size that is negative, infinite or NaN is an `ArgumentError` that names the value. So is `.si` of an infinite number or NaN. The other sizes are only multiplied, and not checked.

### Spacing tokens

Six names instead of numbers all over the app. They are sizes of the design, and scaled like `.s`:

```dart
Column(
  children: [
    const Text('Title'),
    context.gap(Spacing.sm),
    Padding(padding: context.insetsH(Spacing.lg), child: const Text('Body')),
  ],
)
```

| | `xs` | `sm` | `md` | `lg` | `xl` | `xxl` |
|---|---|---|---|---|---|---|
| Default | 4 | 8 | 16 | 24 | 32 | 48 |

- Gaps: `Spacing.md.gap` for a column, `.gapW` for a row, `.gapAll` for both.
- Padding: `.insets`, `.insetsH`, `.insetsV`, `.insetsT`, `.insetsB`, `.insetsL`, `.insetsR`, and `.insetsS` and `.insetsE` for start and end.
- The number itself: `Spacing.md.value`, or `context.spacing(Spacing.md)`.
- Your own numbers: `ScalifyConfig(spacing: SpacingScale(sm: 6, md: 12))`.

### Text of the theme

`ScalifyTheme` scales the theme of the app for everything below it. `myTheme.scale(context)` does the same for a theme of your own. Don't call it on `Theme.of(context)` below a `ScalifyTheme`: that theme is already scaled, and would be scaled twice. Exactly this changes:

- the font size of every style in `textTheme` and `primaryTextTheme`, like `context.fz()`,
- the sizes in `typography`. A style without a size of its own takes one from there, for the language of the app,
- the size in `iconTheme` and `primaryIconTheme`, like `context.iz()`.

Fonts, weights, colors and line heights stay as they are. So do the sizes in the theme of a single kind of widget, like `appBarTheme` or `chipTheme`, and all padding. If nothing changes, for example at the size of the design, you get the same theme back.

### A value for each class

```dart
final columns = context.valueByScreen(mobile: 1, tablet: 2, desktop: 4);
final isWide = context.responsiveData.width > 1000;
```

`context.responsiveData` has everything that is known about the window: `size`, `width`, `height`, `screenType`, the four scales, `isShort` and the config. `context.responsiveHelper` offers the class and the scales as methods.

## Settings

All are parameters of `ScalifyConfig`. A new config while the app runs applies at once.

| Setting | Default | What it does |
|---|---|---|
| `designWidth` | 375 | The size of your design |
| `designHeight` | 812 | |
| `mobileBreakpoint` | 600 | Where the class `tablet` begins |
| `tabletBreakpoint` | 900 | Where `smallDesktop` begins |
| `smallDesktopBreakpoint` | 1200 | Where `desktop` begins |
| `desktopBreakpoint` | 1800 | Where `largeDesktop` begins |
| `exactScaleLimit` | 1.2 | Up to this ratio, sizes follow the window exactly |
| `uiGrowth` | 0.15 | How fast sizes grow beyond that: 0 not at all, 1 fully |
| `fontGrowth` | 0.08 | The same for text and icons |
| `axisStretch` | 1.25 | How far `.w` and `.h` may be away from `.s` |
| `minScale` | 0.5 | Limits for `.s`. The upper one also holds for `.w` and `.h` |
| `maxScale` | 2 | |
| `minFontScale` | 0.8 | Limits for how much text and icons shrink and grow |
| `maxFontScale` | 1.5 | |
| `minFontSize` | 11 | The smallest size of a text in pixels. It never makes text larger than designed |
| `maxFontSize` | 256 | The largest one |
| `watch` | none | [Watch support](#watches) |
| `spacing` | see above | The [spacing tokens](#spacing-tokens) |

A pane that is narrower than a phone gets the sizes of a very small phone. To keep `.s` and text at the size of the design there, give its `ScalifySection` the config `ScalifyProvider.of(context).config.copyWith(minScale: 1, minFontScale: 1)`. `.w` and `.h` can still be up to 1.25 times smaller. Add `axisStretch: 1` if they shouldn't be.

## How widgets update

- **Methods of the context** build the widget that uses them again, and nothing else.
- **Extensions on numbers** can't know who uses them. When a value changes that any of them has used, everything below the provider is built once, also `const` widgets. All of it keeps its state. A value that nobody uses builds nothing: an app with only `.s` and `.fz` isn't built again when a phone is turned.
- **A keyboard** that opens changes no size, so the provider builds nothing for it. Nor does another text size of the system. Flutter does that part by itself.

Ask only for what you need, and a widget is built less often:

```dart
// Only when the class changes, and not with every pixel of a resize.
final type = ScalifyProvider.of(context, aspect: ScalifyAspect.type).screenType;
```

`ScalifyAspect.type` is the class, `.size` the size of the window, and `.scale` the four scales with the limits of text and the spacing tokens. `context.responsiveData` listens to everything. The methods for sizes, like `context.s()`, listen to `.scale`, so to all four scales together.

Only `build` methods follow. A size that you read in `initState`, or in a `CustomPainter`, stays as it was. And when number extensions build everything again, work that starts in a `build` method starts again too, like `FutureBuilder(future: load())`. Keep the future in the state, as Flutter asks for anyway.

## Widgets

Most of them follow the nearest provider or section. `ContainerQuery`, `AdaptiveContainer` and `ScalifyBox` follow the space that they get. The link at the end of each part leads to all parameters.

| | What it does |
|---|---|
| **Layout** | |
| [`ResponsiveGrid`](#responsivegrid) | A grid with columns for each class, or as many as fit |
| [`ResponsiveFlex`](#responsiveflex) | A column that becomes a row |
| [`ResponsiveWrap`](#responsivewrap) | A `Wrap` with scaled gaps |
| [`ResponsiveLayout`](#responsivelayout) | One layout upright, another one sideways |
| [`ResponsiveVisibility`](#responsivevisibility) | Shows something in some classes only |
| [`ResponsiveConstraints`](#responsiveconstraints) | Other limits for each class |
| [`ResponsiveBuilder`](#responsivebuilder) | A builder with the data of the window |
| [`ResponsiveNavigation`](#responsivenavigation) | A bar, a rail or a sidebar |
| [`AnimatedResponsiveTransition`](#animatedresponsivetransition) | Animates from one layout to another |
| **Parts of a page** | |
| [`ScalifySection`](#scalifysection) | A part of the page with sizes of its own |
| [`AppWidthLimiter`](#appwidthlimiter) | Keeps a page from getting too wide |
| [`ContainerQuery`, `AdaptiveContainer`](#containerquery-and-adaptivecontainer) | Follow the space of a widget, and not the window |
| [`ScalifyBox`](#scalifybox) | A component that grows like a picture |
| **Content** | |
| [`ResponsiveText`](#responsivetext) | Text that shrinks until it fits |
| [`ResponsiveImage`](#responsiveimage) | Another picture for each class |
| [`ResponsiveTable`](#responsivetable) | A table, or a card for each row |
| [`ScalifySliverAppBar` and two more](#slivers) | Slivers with a height or a content for each class |
| **While you develop** | |
| [`ScalifyDebugOverlay`](#scalifydebugoverlay) | Shows the size, the class and the scales |

### ResponsiveGrid

Give the columns for the classes, or a smallest width for a tile:

```dart
ResponsiveGrid(
  mobile: 2,
  tablet: 3,
  desktop: 5,
  children: tiles,
)

// As many columns as fit. With 375 pixels, that is 2 of 182.5 each.
ResponsiveGrid(
  minItemWidth: 150,
  itemCount: products.length,
  itemBuilder: (context, index) => ProductCard(products[index]),
)
```

- A tile is a square, unless you set `childAspectRatio`, its width divided by its height, or `mainAxisExtent`, a height in logical pixels. That one isn't scaled, because only you know how much of it is text.
- It scrolls by itself, so in a `Column` it needs an `Expanded`. Without any number of columns, there are 2, 3, 4, 4 and 5, from `mobile` to `largeDesktop`.
- With an `itemBuilder`, tiles are built when they get near the visible part.
- The gaps and `minItemWidth` are sizes of the design. `padding` is in logical pixels, and unlike a `GridView`, the grid adds no space for system bars.
- `useSliver: true` makes it a sliver for a `CustomScrollView`. Use that instead of `shrinkWrap` for many tiles.
- `followParentWidth: true` lets the width of the grid decide about the class, and not that of the window.

All parameters: [ResponsiveGrid](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ResponsiveGrid-class.html)

### ResponsiveFlex

A column on phones and a row from 600 pixels on. `breakpoint` or `switchOn` change that. The children keep their state.

```dart
ResponsiveFlex(
  spacing: 16,
  switchOn: ScreenType.tablet,
  children: const [Photo(), Description()],
)
```

- `switchOn` is the largest class that shows a column. The default is `ScreenType.mobile`. In the example above it is `tablet`, so the row begins at 900.
- An `Expanded` child fills the width of the row, but the height of the column. That has to be limited then.
- In right-to-left, the row starts on the right. `flipOnRtl: false` keeps it from left to right.

All parameters: [ResponsiveFlex](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ResponsiveFlex-class.html)

### ResponsiveWrap

Flutter's `Wrap` with gaps in the size of the design, for chips and tags.

```dart
ResponsiveWrap(
  spacing: 12,
  runSpacing: 8,
  children: [
    for (final name in ['All', 'Clothes', 'Shoes'])
      FilterChip(label: Text(name), onSelected: (isSelected) {}),
  ],
)
```

`scaleSpacing: false` turns the scaling off. All parameters: [ResponsiveWrap](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ResponsiveWrap-class.html)

### ResponsiveLayout

One layout while the window is higher than wide, or square, and another one while it is wider.

```dart
ResponsiveLayout(
  portrait: const SingleColumn(),
  landscape: const TwoColumns(),
)
```

- It only compares the two sides. A desktop window of 1280×720 is a landscape too.
- When the other layout is shown, what was typed in the first one is lost. With `maintainState: true` it stays, but then both are built and laid out all the time, and they don't share what was typed.
- With `maintainState`, some things reach further than the hidden layout: menus that it has opened, the fields of a `Form` around both, a `PopScope`. And on phones, two lists in it share the scroll controller of the page, unless you give them one.

All parameters: [ResponsiveLayout](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ResponsiveLayout-class.html)

### ResponsiveVisibility

```dart
ResponsiveVisibility(
  hiddenOn: const [ScreenType.watch, ScreenType.mobile],
  replacement: const MenuButton(),
  child: const Sidebar(),
)
```

Give `visibleOn` or `hiddenOn`, not both. `maintainState` works as in `ResponsiveLayout`. All parameters: [ResponsiveVisibility](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ResponsiveVisibility-class.html)

### ResponsiveConstraints

```dart
ResponsiveConstraints(
  alignment: Alignment.center,
  mobile: const BoxConstraints(maxWidth: 350),
  desktop: const BoxConstraints(maxWidth: 600),
  child: const LoginForm(),
)
```

- Without an `alignment`, it can't make a child smaller than its parent demands. That is how constraints work in Flutter.
- The limits are logical pixels. `scaleConstraints: true` makes them sizes of the design.

All parameters: [ResponsiveConstraints](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ResponsiveConstraints-class.html)

### ResponsiveBuilder

```dart
ResponsiveBuilder(
  builder: (context, data) => Text(
    data.isSmallScreen ? 'Menu' : 'Menu and settings',
    style: TextStyle(fontSize: context.fz(14)),
  ),
)
```

It is built again with every change of the window. For the class alone, `context.valueByScreen` is built less often. All parameters: [ResponsiveBuilder](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ResponsiveBuilder-class.html)

### ResponsiveNavigation

A `NavigationBar` at the bottom of a phone, a `NavigationRail` from 600 pixels on, and a sidebar from 1200 on. The page in it keeps its state when the navigation changes: its text, its focus, its place in a list and its own pages.

```dart
ResponsiveNavigation(
  destinations: const [
    NavDestination(icon: Icons.home, label: 'Home'),
    NavDestination(icon: Icons.receipt_long, label: 'Orders', badge: 3),
    NavDestination(icon: Icons.settings, label: 'Settings'),
  ],
  selectedIndex: _index,
  onChanged: (index) => setState(() => _index = index),
  body: _pages[_index],
)
```

- The page keeps its state in every window. But with `_pages[_index]`, it loses it when somebody opens another tab. To keep it then too, use an `IndexedStack` as below.
- `railFrom` and `sidebarFrom` name the first class with a rail or a sidebar. Null means never, so `sidebarFrom: null` keeps the rail in the widest window too.
- `bottomNavBuilder` builds a bar of your own for phones.
- `sidebarHeader` and `sidebarFooter` stand above and below the destinations of the sidebar.
- A keyboard covers the navigation and doesn't move it. A `SafeArea` in the page keeps nothing free twice.
- It needs at least two destinations. On a phone of 240 pixels, a bar has room for five with 48 pixels each.
- `drawerWidth`, the width of the sidebar, is 280 logical pixels. It isn't scaled and doesn't grow with the text. For larger text, make it wider, for example `100 + 180 * MediaQuery.textScalerOf(context).scale(14) / 14`. That is 280 at the normal text size and 460 at 2.0×.
- On the smallest phones, larger labels don't fit under the icons and end with dots. Flutter's own `NavigationBarTheme` with `labelBehavior: NavigationDestinationLabelBehavior.alwaysHide` leaves them out there. Screen readers still say them.

To give every tab pages of its own, put a `Navigator` for each into an `IndexedStack`. Then Android's back button needs a `NavigatorPopHandler`, or it leaves the app from every page:

```dart
class ShopTabs extends StatefulWidget {
  const ShopTabs({super.key});

  @override
  State<ShopTabs> createState() => _ShopTabsState();
}

class _ShopTabsState extends State<ShopTabs> {
  final _navigators = [
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
  ];
  int _tab = 0;

  @override
  Widget build(BuildContext context) => ResponsiveNavigation(
    destinations: const [
      NavDestination(icon: Icons.storefront, label: 'Catalog'),
      NavDestination(icon: Icons.settings, label: 'Settings'),
    ],
    selectedIndex: _tab,
    onChanged: (tab) => setState(() => _tab = tab),
    body: IndexedStack(
      index: _tab,
      children: [
        for (final (index, navigator) in _navigators.indexed)
          NavigatorPopHandler<void>(
            enabled: index == _tab,
            // Flutter asks the hidden tabs too. They must not close a page.
            onPopWithResult: index == _tab
                ? (_) => navigator.currentState!.maybePop()
                : null,
            child: Navigator(
              key: navigator,
              onGenerateRoute: (settings) => MaterialPageRoute<void>(
                builder: (context) => index == 0
                    ? const CatalogPage()
                    : const SettingsPage(),
              ),
            ),
          ),
      ],
    ),
  );
}
```

From Android 14 on, Flutter's default transition also shows a preview while somebody swipes back. With several navigators, it closed a page in every tab at once. The example sets `FadeForwardsPageTransitionsBuilder` for Android in its theme, and then the gesture is an ordinary step back.

All parameters: [ResponsiveNavigation](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ResponsiveNavigation-class.html), [NavDestination](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/NavDestination-class.html)

### AnimatedResponsiveTransition

```dart
AnimatedResponsiveTransition(
  transition: ResponsiveTransitionType.fadeSlide,
  mobile: const CompactCard(),
  tablet: const MediumCard(),
  desktop: const ExpandedCard(),
)
```

- It animates when another widget is shown, and not at every new class. Two widgets of one type without a key count as different. Give both the same key if they are the same one.
- If the window changes back during the animation, the old layout returns and keeps its state. Once the animation is over, the state of the old layout is lost.
- The types are `fade`, `fadeSlide`, `scale` and `fadeScale`. `customTransitionBuilder` takes one of your own.

All parameters: [AnimatedResponsiveTransition](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/AnimatedResponsiveTransition-class.html)

### ScalifySection

A part of the page that counts as a window of its own, for example a list beside its details. In it, the methods of the context and the widgets of this package use the size of the section instead of that of the window.

```dart
Row(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: const [
    SizedBox(
      width: 300,
      child: ScalifySection(child: ScalifyTheme(child: Sidebar())),
    ),
    Expanded(
      child: ScalifySection(child: ScalifyTheme(child: Details())),
    ),
  ],
)
```

- **Use the methods of the context in it.** `100.w` has no context, so it gives the size of the window there too.
- Text of the theme follows the section only with a `ScalifyTheme` in it, as above.
- In a section, `MediaQuery` reports notches, system bars and the keyboard only as far as they cover a part of it. For that it needs a fixed width and height, like from a `SizedBox` or an `Expanded`. Where its content decides about the size, it may keep more space free than needed.
- A `Scaffold` makes its body lower while a keyboard is open. A section in that body gets lower too, and if its height becomes the shorter side, everything in it gets smaller while somebody types. To prevent that, set `resizeToAvoidBottomInset: false` and leave the space for the keyboard free inside of the section, with `MediaQuery.viewInsetsOf(context).bottom`.
- Beside or above a `ResponsiveNavigation`, it reports only the part of the keyboard that really covers the section.
- Don't change the position of a section depending on its own insets. Each move would change the insets again. The section detects such a loop after a while, and then keeps the larger insets.

All parameters: [ScalifySection](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ScalifySection-class.html)

### AppWidthLimiter

```dart
AppWidthLimiter(
  maxWidth: 1200,
  minWidth: 360,
  backgroundColor: const Color(0xFFE2E8F0),
  child: const MyPage(),
)
```

- In a wider window, the page stands in the middle, with at least `horizontalPadding` free on both sides, 16 by default. In a narrower one than `minWidth`, it scrolls sideways. It keeps its state at both limits. All of these numbers are logical pixels, and `maxWidth` is 1000 by default.
- Inside, `MediaQuery.sizeOf` and the methods of the context follow the width of the page. Number extensions and the text of the theme follow the window. With a `ScalifyTheme` inside, the text of the theme follows the page too.
- Put it around the content and not around the whole `Scaffold`. Then the app bar and the scroll bar still reach the edges of the window.
- A `Text` without a style takes that of the `Scaffold`, which stands outside. A `DefaultTextStyle` inside of the limiter helps.

All parameters: [AppWidthLimiter](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/AppWidthLimiter-class.html)

### ContainerQuery and AdaptiveContainer

Both follow the space that a widget gets, and not the window. So one card can look different in a narrow list and in a wide one.

```dart
AdaptiveContainer(
  breakpoints: const [300, 500],
  xs: const CompactCard(),
  sm: const NormalCard(),
  md: const DetailedCard(),
)

ContainerQuery(
  onChanged: (previous, current) => debugPrint('Now ${current.tier}'),
  builder: (context, query) => Text('${query.width.round()} pixels wide'),
)
```

- The tiers are `xs`, `sm`, `md`, `lg`, `xl` and `xxl`. `xs` is everything below the first breakpoint. Without `breakpoints`, `sm` begins at 240, `md` at 600, `lg` at 900, `xl` at 1200 and `xxl` at 1800.
- `AdaptiveContainer` reports in debug builds if one of its widgets can never appear with these breakpoints.
- `onChanged` is called for another tier, or once the size is 4 pixels away from the last report. It isn't called for the first size.
- They change the layout and not the sizes. For sizes, use a `ScalifySection` or a `ScalifyBox`.

All parameters: [ContainerQuery](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ContainerQuery-class.html), [AdaptiveContainer](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/AdaptiveContainer-class.html)

### ScalifyBox

A component with a design of its own, that keeps its proportions at every size, like a picture. For a ticket, a credit card or a gauge.

```dart
ScalifyBox(
  referenceWidth: 320,
  referenceHeight: 200,
  fit: ScalifyFit.contain,
  builder: (context, ls) => Container(
    width: ls.w(320),
    height: ls.h(200),
    padding: ls.p(16),
    decoration: BoxDecoration(borderRadius: ls.br(12)),
    child: Text('4,056', style: TextStyle(fontSize: ls.fz(40))),
  ),
)
```

- Only the sizes that go through `ls` follow the box.
- The default fit is `ScalifyFit.width`, which ignores the height. `contain` looks at both and needs a `referenceHeight`.
- Text in it can get as small as 4 pixels, and as large as 400. `minFontSize` and `maxFontSize` change that. The system's text size still comes on top.

All parameters: [ScalifyBox](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ScalifyBox-class.html), [LocalScaler](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/LocalScaler-class.html)

### ResponsiveText

```dart
ResponsiveText(
  'Welcome to our amazing shop',
  shortText: 'Welcome',
  style: TextStyle(fontSize: context.fz(24)),
  autoResize: true,
  minFontSize: 12,
  maxLines: 1,
)
```

- With `autoResize`, the text has the size of its `style` if it fits, and otherwise the largest smaller size that does, down to `minFontSize`, 8 by default. It fits if it needs no more than `maxLines`, isn't higher than its space, and no word is broken. It is measured as it is drawn, with the system's text size.
- If it doesn't fit at `minFontSize` either, `overflow` decides. The default is dots.
- `shortText` replaces it in windows and sections of the class `mobile` or `watch`.
- Without `maxLines`, it takes as many lines as it needs.
- `stepGranularity` says how far apart the sizes are that it tries. The default is 0.5 pixels.
- There is a `LayoutBuilder` in it only with `autoResize`. Then it can't be in an `IntrinsicHeight`.

All parameters: [ResponsiveText](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ResponsiveText-class.html)

### ResponsiveImage

```dart
ResponsiveImage(
  mobile: const AssetImage('assets/banner_small.jpg'),
  tablet: const AssetImage('assets/banner_medium.jpg'),
  desktop: const AssetImage('assets/banner_large.jpg'),
  height: context.s(200),
  width: double.infinity,
  autoOptimize: true,
)
```

- Only the picture of the current class is loaded. When the class changes, the old one stays until the new one is there.
- `autoOptimize` decodes only as many pixels as the screen shows, which saves memory for large files. It is good for photos as JPEG. Thin lines and small text in a PNG suffer if the file has more than about twice as many pixels in each direction as needed.
- With `autoOptimize`, a new size can decode the file once more. A `NetworkImage` is downloaded again for that.
- `width` and `height` are logical pixels and aren't scaled.

All parameters: [ResponsiveImage](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ResponsiveImage-class.html)

### ResponsiveTable

A `DataTable` from 600 pixels on, and a card for each row below that.

```dart
ResponsiveTable(
  columns: const ['Name', 'Price', 'Status', 'Date'],
  rows: [for (final p in products) [p.name, p.price, p.status, p.date]],
  hiddenColumnsOnMobile: const [3],
  onRowTap: (index, row) => open(products[index]),
)
```

- With `onSort`, people sort a table with the names of its columns, and cards with a row of chips above them. The table doesn't sort anything itself. Set `sortColumnIndex`, `sortAscending` and `showSortIndicator: true` to show an arrow at the sorted column. `sortSemanticLabel` is what a screen reader says for the direction. Its default is English.
- `mobileCardBuilder` builds a card of your own.
- **Cards are built when they get near the visible part, as long as the height of the table is limited**, like in the body of a page or an `Expanded`. Inside another scroll view, all of them are built at once.
- **A table always builds all its rows**, because the widest cell decides about the width of a column. See [Performance](#performance). For many rows, show them in pages.
- It takes the whole width, so a `Center` around it has no effect. In a dialog, it needs a `SizedBox` with a width.
- To pull down a few cards in a `RefreshIndicator`, set `cardPhysics: const AlwaysScrollableScrollPhysics()`. A table with few rows can't be pulled down.
- When the window changes between cards and a table, it starts at the first row again.

All parameters: [ResponsiveTable](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ResponsiveTable-class.html)

### Slivers

`ScalifySliverAppBar` has a height for each class, `ScalifySliverHeader` another sliver for each class, and `ScalifySliverPersistentHeader` a header that shrinks and stays at the top.

```dart
CustomScrollView(
  slivers: [
    ScalifySliverAppBar(
      title: 'My Store',
      mobileExpandedHeight: context.s(200),
      desktopExpandedHeight: context.s(280),
      flexibleBackground: Image.asset('assets/banner.jpg', fit: BoxFit.cover),
    ),
    ScalifySliverPersistentHeader(
      mobileMaxHeight: 80,
      builder: (context, shrinkOffset, overlapsContent) => ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: Center(
          // The offset goes on growing, so keep the value between 0 and 1.
          child: Opacity(
            opacity: (1 - shrinkOffset / 40).clamp(0.0, 1.0),
            child: const Text('Filters'),
          ),
        ),
      ),
    ),
    ResponsiveGrid(useSliver: true, mobile: 2, desktop: 4, children: tiles),
  ],
)
```

- The heights are logical pixels and aren't scaled. Write `context.s(200)` if they should be.
- A long title in the closed bar ends with dots. If there are `actions`, give it a `titlePadding` with room for them.

All parameters: [ScalifySliverAppBar](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ScalifySliverAppBar-class.html), [ScalifySliverHeader](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ScalifySliverHeader-class.html), [ScalifySliverPersistentHeader](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ScalifySliverPersistentHeader-class.html)

### ScalifyDebugOverlay

A small panel with the size, the class, the four scales, the system's text size, and how often the provider had new data. It only exists in debug builds. It can stand around the whole app:

```dart
void main() => runApp(const ScalifyDebugOverlay(child: MyApp()));
```

A tap opens and closes it, and it can be moved. "Updates" isn't the number of rebuilds in your app. All parameters: [ScalifyDebugOverlay](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ScalifyDebugOverlay-class.html)

## Accessibility

- **Text size.** Flutter applies the system's setting, once, and nothing in this package limits it. Flutter itself has one limit: the labels in its `NavigationBar`, which `ResponsiveNavigation` uses on phones, grow to at most 1.3 times. A bar of your own, with `bottomNavBuilder`, doesn't have it. The sizes of Android 14, where large text grows less than small text, work too. If your app must have a limit, `MediaQuery.withClampedTextScaling` of Flutter sets one.
- **Icons don't grow with that setting,** as everywhere in Flutter. `IconThemeData(applyTextScaling: true)` in your theme changes that, and `ScalifyTheme` keeps it.
- **Taps.** Everything to tap in these widgets has at least 48×48 pixels, down to a window of 240×390. A bar with more than five places on such a phone can't have that.
- **Keyboard.** `ResponsiveNavigation` and `ResponsiveTable` scroll to whatever the Tab key reaches, up and down. In your own pages, Flutter doesn't scroll back up when the focus returns to the first control. [`focus_in_sight.dart`](https://github.com/alaa989/flutter_scalify/blob/main/example/lib/shared/focus_in_sight.dart) of the example repairs that in about 40 lines. Put it around whatever scrolls, and once above the navigator.
- **Screen readers.** The bar, the rail and the sidebar are lists of tabs, with "Tab 1 of 3" in the language of the app. A card with `onRowTap` is a button.

## Right-to-left and localization

<img src="https://raw.githubusercontent.com/alaa989/flutter_scalify/main/screenshots/arabic.png" alt="The catalog of the example in Arabic: the sidebar is on the right, and the details of a print are on the left" width="100%">

The example in Arabic. One button in its bar changes between English and Arabic, and everything is mirrored: the sidebar, the order of the tiles, the table, the badges and the place of the back button.

- **All widgets follow the direction of the text,** without a setting.
- **`ResponsiveFlex` mirrors its row** by default. With `flipOnRtl: false`, the first child stays on the left, for example for the buttons of a music player.
- **Left and right stay left and right.** `.pl`, `.pr`, `.brl`, `.brr`, `.insetsL` and `.insetsR` don't mirror. `.ps`, `.pe`, `.pd`, `.brs`, `.bre`, `.insetsS` and `.insetsE` do.
- **Text of the theme keeps the measures of its language.** Flutter has other sizes and heights for scripts like Arabic or Chinese, and `ScalifyTheme` scales those.
- **Two words are English unless you change them:** "ascending" and "descending", which only a screen reader says. `sortSemanticLabel` of `ResponsiveTable` changes them.

```dart
Container(
  padding: context.ps(16),
  decoration: BoxDecoration(borderRadius: context.brs(12)),
  child: const Text('Starts where the text starts'),
)
```

## Watches

Off by default, because Flutter doesn't say whether a screen is a watch. Without it, a window of 200×200 is a very small phone.

```dart
ScalifyProvider(
  config: const ScalifyConfig(watch: ScalifyWatchConfig(isRound: true)),
  child: child,
)
```

- A window counts as a watch if its shorter side is under 250 pixels and the longer one at most 1.35 times as long. So phones of 240×390 stay phones.
- Watches have a design of their own, 200×200, and all four scales are the same, from 0.9 to 1.2.
- `context.responsiveData.roundScreenInset` is what content has to keep free at the edges of a round screen: 29.3 pixels at 200×200. Put that padding into the content, and not around an `AppWidthLimiter`. What it leaves would be too long for a watch.
- `designSize`, `breakpoint`, `maxAspectRatio`, `minScale` and `maxScale` of [ScalifyWatchConfig](https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/ScalifyWatchConfig-class.html) change these numbers.
- `watch:` parameters, like those of `ResponsiveGrid` and `valueByScreen`, only count with this on.

This was tested in windows of the size of a watch, and not on a real one.

## Several windows

Every window needs a `ScalifyProvider` of its own. Use the methods of the context in such an app: number extensions have no context, so in all windows they follow the first provider, and the other windows get those values one frame later. Debug builds warn about that.

The same is true for a frame that only plays another size, like the preview of the example. Number extensions follow it only if it is above the provider.

## Name clashes

Other packages also put `.w`, `.h` or `.r` on numbers. If a file imports two of them, Dart can't decide. Hide the ones of this package there, and use the methods of the context, which stay:

```dart
import 'package:flutter_scalify/flutter_scalify.dart' hide ResponsiveExtension;

SizedBox(width: context.w(100), height: context.h(40))
```

A prefix doesn't help here, because Dart applies extensions also through a prefix. For the class `Spacing`, it does:

```dart
import 'package:flutter_scalify/flutter_scalify.dart' hide Spacing;
import 'package:flutter_scalify/flutter_scalify.dart' as scalify show Spacing;

scalify.Spacing.md.gap
```

## Known limits

**Tables**

- A table with 200 rows and 5 columns creates about 17,400 widgets at once. On a Redmi Note 8, turning the phone to that table takes 0.7 to 1 second, with and without this package. See [Performance](#performance).
- With `onRowTap`, Flutter's `DataTable` makes a button of every cell. So 200 rows have about 1,000 stops for the Tab key. A filter or pages help.

**Badges at very large text**

- The number on an icon is never made smaller than the user wants. With a text size of 2.0×, one digit covers 32% of its icon in the bar of a phone 393 pixels wide. Flutter's own badge covers 43% there. The label below stays readable.
- In right-to-left it is the mirror image. In an extended rail and in the sidebar, it stands behind the label.
- In a bar of 240 pixels with five places, "99+" at 2.0× reaches the next icon.

**Layout**

- `ScalifySection`, `AppWidthLimiter`, `ScalifyBox`, `ContainerQuery`, `AdaptiveContainer`, `ResponsiveNavigation`, `ResponsiveTable` as cards, and `ResponsiveText` with `autoResize` can't tell a parent how large they want to be, because they use a `LayoutBuilder`. So they don't work inside an `IntrinsicHeight` or `IntrinsicWidth`. In a dialog, put them into a `SizedBox` with a width.
- The insets of a section that has just appeared or moved can be right one frame late.
- For 200 ms after a change, text without a style of its own changes a little later than the rest. Flutter's `Material` animates it.

**Not checked**

These builds and devices weren't available, so nothing here was seen on them:

- iOS, macOS and Linux
- browsers other than Chrome and Edge
- a screen reader by ear. The tree that a screen reader gets was checked in tests, on Android and in a browser
- the text sizes of Android 14 on a device. They were tested with Android's own tables
- the back gesture of Android 14 on a device. It was tested with the messages that Android sends
- real windows larger than 1709×1047, a real watch, and a screen with round corners that Android reports (Android 12)
- Flutter 3.50.0 itself. Everything ran with 3.50.4

## Performance

Measured on a **Redmi Note 8** (2019, 60 Hz, Android 11) in profile mode with Flutter 3.50.4: the example app, once with this package, and once with a stand-in that has the same names, but fixed sizes and Flutter's plain widgets. Three runs each in turn, the phone in Arabic with its text size at 1.4×, airplane mode on, battery at 97% and about 25 °C, times from Flutter's own timeline. The numbers are those of the middle run, in milliseconds. A frame at 60 Hz has 16.7. A second round, three more runs each, measured the example in English, with its button for the language.

| | Build: average, 99th percentile | Raster: average | Without the package: build, raster |
|---|---|---|---|
| Scroll 200 orders | 4.5, 24.0 | 13.0 | 4.7, 24.2 and 12.7 |
| Open the keyboard three times | 5.3, 18.7 | 12.3 | 6.1, 16.6 and 11.2 |
| Open every tab for the first time | 4.8, 54.8 | 12.7 | 5.1, 53.9 and 12.9 |
| Switch every tab, twice around | 4.2, 14.0 | 12.2 | 3.9, 11.6 and 12.3 |

While scrolling and with the tabs, the package made the average frame between 0.2 ms shorter and 0.3 ms longer, to build and to draw, in both rounds. While the keyboard opens, a frame takes about 1.2 ms less to build, and 0.5 to 1.3 ms more to draw. **Turning the phone is where you see a cost.** Each turn takes one long frame. These are the middle ones:

| One turn | With the package | Without | Second round, with and without |
|---|---|---|---|
| The home page | 54 ms (47 to 97) | 30 ms (27 to 41) | 48 and 35 ms |
| 200 orders, from cards to the table | 895 ms | 864 ms | 771 and 744 ms |
| 200 orders, from the table back to cards | 449 ms | 454 ms | 502 and 377 ms |

- The home page has 29 parts that find out their own width, like text that shrinks to fit and sections. The stand-in has 3.
- Raster is the work of Flutter's renderer. A bare list of text takes 13.2 to 13.7 ms on this phone too. So some frames take longer than 16.7 ms to draw, with and without the package: 85 of 780 and 88 of 774 while scrolling.
- Memory at the start: 147 MB with the package and 140 without.

How many widgets are built again, counted on the same phone in a debug build, one sample each:

| | With the package | Without |
|---|---|---|
| The keyboard opens once | 733 to 933 | 1,134 to 1,346 |
| The phone is turned, home page | 453, and 318 new ones | 317, and 312 new ones |

In a laptop window between 1280 and 1360 pixels wide, no scale changes, and dragging it builds about 330 widgets for each step of 8 pixels. In a window between 400 and 480 pixels wide, most of these steps change all sizes, and each builds about 3,950 widgets on the home page. Most of those builds come from Flutter, which animates the text on a `Material` for 200 ms after the theme has changed. The `MaterialApp` is never built again.

To repeat the measurement, connect a phone and run this in the folder `example`:

```shell
flutter drive --profile --no-dds --endless-trace-buffer --driver=test_driver/integration_test.dart --target=integration_test/frame_times_test.dart
```

## Moving from 3.x to 4.0.0

1. Raise your app to Flutter 3.50, and move it to `material_ui`: [one command](#your-app-has-to-use-material_ui).
2. Put the provider into `MaterialApp.builder`, with a `ScalifyTheme` below it: [Setup](#setup). Remove `theme.scale(context)` from the `MaterialApp`: there is no provider above it any more, so it would throw an error. `ScalifyTheme` does that now.
3. Remove the settings that are gone. The analyzer names them.
4. Look at the app in a few sizes. Large windows look different now, on purpose.

### Sizes are different

The names in these two tables all stay. On an upright phone of up to 450 pixels that has about the proportions of the design, like 360×800 or 393×851, they give almost the same sizes as before. What differs there is the system's text size, and text that would get smaller than 11 pixels. On shorter phones, `.s`, `.r`, `.p`, `.br`, icons and text are larger now: at 375×667, `16.s` was 13.1 and is 16.0. In all other windows, the sizes have changed:

| Window | `16.fz` in 3.1 | `16.fz` now | `16.w` in 3.1 | `16.w` now |
|---|---|---|---|---|
| 240×427 | 8.4 | 12.8 | 10.2 | 10.2 |
| 375×812 | 16.0 | 16.0 | 16.0 | 16.0 |
| 812×375 | 8.0 | 16.0 | 34.6 | 20.0 |
| 1280×720 | 14.2 | 19.9 | 54.6 | 25.8 |
| 1920×1080 | 21.3 | 20.6 | 64.0 | 27.4 |
| 3840×2160 | 42.6 | 21.8 | 64.0 | 30.4 |

| Name | 3.x | 4.0.0 |
|---|---|---|
| `.fz`, `context.fz()` | Multiplied by the system's text size, which Flutter did too | Flutter does it, once. Never below 11 pixels because of the window |
| `context.sp()` | The scale of `.s`, without limits | The same as `context.fz()` |
| `.iz` | The same as `.s` | Grows like text |
| `.s` `.r` `.p` `.br` | The smaller one of width and height | The shorter side, so a turn changes nothing |
| `.w` `.h` and their paddings | Up to 4 times the design | Within 1.25 times of `.s` |
| `.pw` `.hp` | Up to 4 pixels out of date | Exact |
| Extensions on numbers in a section | Whatever provider wrote last | The window. Use the context there |
| `const` widgets with such numbers | Kept old sizes | Follow, and keep their state |
| `ThemeData.scale(context)` | Lost fonts, weights and some sizes | Changes sizes only. A `ThemeData()` of its own has no sizes to read before `Theme.of` |

### Gone, or with another name

| 3.x | 4.0.0 |
|---|---|
| `respectTextScaleFactor` | Nothing. Flutter does it |
| `memoryProtectionThreshold`, `highResScaleFactor` | `uiGrowth`, `fontGrowth`. With a design for a phone, the old ones never took effect |
| `autoSwapDimensions` | Nothing. Turning works without it |
| `debounceWindowMillis`, `observeMetrics` | Nothing. They had no effect |
| `rebuildScaleThreshold`, `rebuildWidthPxThreshold` | Nothing. They caused old sizes |
| `enableGranularNotifications` | `ScalifyAspect`, which always works now |
| `legacyContainerTierMapping`, `showDeprecationBanner` | Nothing |
| `ScalifyConfig.minWidth` | `AppWidthLimiter.minWidth` |
| `watchBreakpoint` | `ScalifyConfig.watch` |
| `ScalifyAspect.text`, `textScaleFactor` of the data and the helper | `MediaQuery.textScalerOf(context)` |
| `ResponsiveData.identity`, `fromMediaQuery`, `isOverMaxWidth`, the getters that end with `Id` | `ScalifyProvider.of(context)`, or `ResponsiveData.maybeFromSize` for a size of your own |
| `GlobalResponsive.update` | Nothing. `GlobalResponsive.data` can only be read |
| `ScalifySpacing.init` | `ScalifyConfig(spacing: ...)` |
| `ScalifyBuilder` | `ResponsiveBuilder` |
| `railBreakpoint: ScreenType.tablet` | `railFrom: ScreenType.smallDesktop`: the first class with a rail, and not the last one without. For never, null instead of `largeDesktop` |
| `sidebarBreakpoint` | `sidebarFrom`, in the same way |
| Imports of `package:flutter_scalify/responsive_scale/...` | `package:flutter_scalify/flutter_scalify.dart` |

### Widgets that behave differently

- **`ScalifyProvider`**: `of(context)` throws without a provider, where it returned defaults. `maybeOf` returns null. A `ScalifySection` needs a provider above it.
- **`ResponsiveGrid`**: `minItemWidth` is a real minimum, so there are fewer and wider tiles. A class without a number takes that of the next smaller one, so `mobile: 1` alone is one column everywhere.
- **`ResponsiveFlex`**: becomes a row from 600 pixels on, and not from 900. `flipOnRtl` is true by default. `spacing` is no box between the children any more, which shows with `spaceEvenly`.
- **`ResponsiveText`**: wraps without `maxLines`, where it was one line with dots.
- **`ResponsiveTable`**: takes the whole width, scrolls if its height is limited, and has chips to sort cards. Choosing the sorted column again turns the direction around. For the Tab key it is one group, so in an app with an `OrderedTraversalPolicy`, a number for the table needs a `FocusTraversalOrder` around it.
- **`ResponsiveNavigation`**: its page keeps its state. The keyboard covers it. The labels take the fonts of the theme and the colors of the widget, and the rail has the full height.
- **`elevation`** of `ResponsiveNavigation` and `ScalifySliverAppBar`: a real shadow, where Material 3 showed none.
- **`ScalifySliverAppBar`**: the title stands where Flutter puts it, beside the back button and not over it.
- **`ResponsiveImage`**: with a `placeholder`, the old picture stays until the new one is there, where the placeholder came back at every new class. `smallDesktop` and `largeDesktop` are new, and a desktop without a picture of its own takes `smallDesktop` before `tablet`.
- **`AnimatedResponsiveTransition`**: animates only if another widget is shown.
- **`ContainerQuery`**: has default breakpoints, where it was always `xs`. `onChanged` gets the last report and the new size, where both were the same.
- **`AdaptiveContainer`**: reports a widget that can never appear.
- **`AppWidthLimiter`**: reports the real width of the page, and keeps its state at both limits.
- **`ScalifySliverPersistentHeader`**: always shows the latest content, where `builder` was only used once.
- **Insets**: a section and a limiter only hear of what reaches into them.
- **Watch parameters**: count only with `ScalifyConfig.watch`.
- **`ScalifyBox`**: a fit other than `width` without a `referenceHeight` is an error in release builds too.
- **`ScalifyDebugOverlay`**: "Updates" instead of "Rebuilds", which counted the panel itself.

All changes are in the [changelog](https://github.com/alaa989/flutter_scalify/blob/main/CHANGELOG.md).

## Coming from flutter_screenutil

Compared with version 5.9.3.

| flutter_screenutil | flutter_scalify |
|---|---|
| `ScreenUtilInit` around the app | `ScalifyProvider` in `MaterialApp.builder`: [Setup](#setup) |
| `designSize: Size(375, 812)` | `designWidth: 375, designHeight: 812` |
| `16.sp` | `16.fz` or `context.sp(16)` |
| `16.w` `16.h` `16.r` | The same names. For most sizes, `16.s` |
| `1.sw` `0.5.sh` | `100.pw` `50.hp` |
| `20.verticalSpace` `20.horizontalSpace` | `20.sbh` `20.sbw` |
| `REdgeInsets.all(8)` | `8.p` |

What looks different: `.w` and `.h` there grow with the screen without a limit, so on a tablet and a desktop, things are smaller here. On phones, widths are the same.

Both packages put `.w`, `.h` and `.r` on numbers, so one file can't use these from both. Move file by file. Where both are imported, add [`hide ResponsiveExtension`](#name-clashes).

## Coming from sizer

**Take care: `.w` and `.h` have the same name and another meaning.** In sizer 3 they are percent of the screen, here they are sizes of the design. `50.w` compiles in both.

| sizer | flutter_scalify |
|---|---|
| `Sizer(builder: ...)` around the app | `ScalifyProvider` in `MaterialApp.builder`: [Setup](#setup) |
| `50.w` `20.h` | `50.pw` `20.hp` |
| `15.sp` `15.dp` | `15.fz`, with the number from your design |
| `Device.screenType` | `context.responsiveData.screenType` |
| `Device.orientation` | `MediaQuery.orientationOf(context)`, or `ResponsiveLayout` |

Replace `.w` and `.h` first, in the whole project, and then the import.

## Testing an app that uses it

Give the test window a size, and pump your real app. A `MediaQuery` that only claims a size isn't enough, because the layout still has that of the window:

```dart
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final size in const [Size(240, 390), Size(393, 851), Size(1280, 720)]) {
    testWidgets('the app fits into $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      // An overflow fails the test by itself.
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
    });
  }

  testWidgets('a widget of its own needs a provider', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => ScalifyProvider(child: child),
        home: const CompactCard(),
      ),
    );
    expect(find.byType(CompactCard), findsOneWidget);
  });
}
```

The package itself has 1,386 tests, and the example 188. In a clone of the repository, `flutter test` runs them, in the root and in `example`.

## Example

[`example/`](https://github.com/alaa989/flutter_scalify/tree/main/example) is a small shop with a catalog, 200 orders and settings, and a page for every feature of this package. An inspector in it changes the size of the window, the text size, the language, the direction and every setting, while you watch.

```shell
cd example
flutter run
```

It starts in English, and one button in the bar changes to Arabic. There is a [short guide](https://github.com/alaa989/flutter_scalify/blob/main/QUICK_START.md) as well.

Found a mistake? Please open an [issue](https://github.com/alaa989/flutter_scalify/issues).

## Author and license

Alaa Hassan Damad. [MIT license](https://github.com/alaa989/flutter_scalify/blob/main/LICENSE).
