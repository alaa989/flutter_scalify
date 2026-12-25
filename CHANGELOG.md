# Changelog

What changed in each version. Notes in italics correct what older entries of this file claimed.

## [4.0.0] - 2026-12-25

A new way to compute sizes, one supported setup, and repairs in every widget. All extensions for sizes, methods of the context and widgets that 3.1.0 recommended keep their names. Some settings and a few classes are gone, see "Removed". The README has a [guide for moving from 3.x](https://github.com/alaa989/flutter_scalify/blob/main/README.md#moving-from-3x-to-400).

### You have to do something

- **Flutter 3.50 and Dart 3.14 are required.** 3.1.0 asked for Flutter 3.0, and really needed 3.22.
- **The app has to use `package:material_ui/material_ui.dart`** instead of `package:flutter/material.dart`, which Flutter has deprecated. `dart fix --apply --code=migrate_design_widgets` does it. `material_ui` is the one direct dependency of this package.
- **There is one supported setup:** `ScalifyProvider` inside `MaterialApp.builder`, with a `ScalifyTheme` directly below it. Earlier versions recommended the provider above the `MaterialApp`, which builds the whole app again for each new size.
- **Imports of `package:flutter_scalify/responsive_scale/...` are gone.** Everything public is in `package:flutter_scalify/flutter_scalify.dart`.
- **`ScalifyProvider.of(context)` throws without a provider,** and so do all methods of the context. It returned default values before, which hid mistakes. `ScalifyProvider.maybeOf` returns null.

### Sizes

- The shorter side of the window decides about `.s`, `.r`, `.p` and `.br`, so turning a device changes nothing. Up to 1.2 times the design they follow the window exactly, and beyond that they grow slowly.
- `.w` and `.h` stay within 1.25 times of `.s`. At 1280×720, `16.w` is 25.8, where it was 54.6.
- Text and icons have a curve of their own that grows more slowly. Text never gets smaller than 11 pixels because of the window.
- **Text is no longer enlarged twice.** `.fz` multiplied by the system's text size, and Flutter did it again. At 1.5×, text of 16 was 36 pixels large in a window of the size of the design. Now Flutter does it, once.
- `context.sp()` is the same as `context.fz()`, and `.iz` follows the curve of text.
- `.pw` and `.hp` are exact. They could be up to 4 pixels out of date.
- The strange sizes on very small phones are gone: `16.fz` was 8 at 240×390, and is 12.8.
- Negative, endless and NaN values for `.fz`, `.si`, `ls.fz()` and `ls.si()`, and lists of a wrong length for padding, are errors that name the value. So are such spacing tokens, in debug builds.

### Updates

- `ScalifyAspect` works. A widget that asks for one aspect is only built when that one changes.
- `const` widgets with number extensions follow the window now, and keep their state.
- A keyboard, or another text size of the system, no longer builds everything below the provider.
- A nested provider or section can't change the numbers of the rest of the page any more.
- A window without a size, like 0×0, keeps the last sizes.

### New

- `ScalifyTheme` scales the theme of the app below the provider, with the text styles that `material_ui` has added.
- Start and end: `.ps`, `.pe`, `[...].pd`, `.brs`, `.bre`, `Spacing.md.insetsS`, `Spacing.md.insetsE`.
- A method of the context for every number extension and spacing token, such as `context.p(16)`, `context.br(12)` and `context.gap(Spacing.md)`. For `.sc` and `.ui`, that is `context.s()`.
- `ScalifyAspect.size`, `ScalifyProvider.maybeOf`, `ResponsiveData.isShort`, `scaleFont`, `maybeFromSize`, `atDesignSize` and `roundScreenInset`.
- `ScalifyConfig`: `exactScaleLimit`, `uiGrowth`, `fontGrowth`, `axisStretch`, `minFontScale`, `maxFontScale`, `spacing` and `watch`.
- `ScalifyWatchConfig` turns on support for watches. Before, every window under 300 pixels counted as one, also small phones.
- `ResponsiveGrid`: `controller`, `mainAxisExtent` and `followParentWidth`.
- `maintainState` for `ResponsiveLayout` and `ResponsiveVisibility`.
- `ResponsiveImage`: `smallDesktop` and `largeDesktop`.
- `ScalifySliverAppBar` and `ScalifySliverPersistentHeader`: heights for these two classes, and `titlePadding`.
- `ResponsiveTable.sortSemanticLabel`, `ContainerQuery.defaultBreakpoints`, and limits for the font size in `ScalifyBox`.

### Changed

- `ThemeData.scale(context)` changes sizes and nothing else. In 3.0.0 and 3.1.0 it lost fonts, weights and some sizes.
- `ResponsiveGrid`: `minItemWidth` is a real minimum, where it was a maximum. A class without a number of columns has that of the next smaller one. Changes of the settings are no longer ignored.
- `ResponsiveFlex` becomes a row from 600 pixels on, where it was 900. `flipOnRtl` is true by default, and mirrors the row. `spacing` no longer counts as a child for the alignment.
- `ResponsiveText` without `maxLines` wraps. `autoResize` measures the text as it is drawn, also its height, and never breaks a word while it can shrink.
- `ResponsiveNavigation`: `railFrom` and `sidebarFrom` replace `railBreakpoint` and `sidebarBreakpoint`, and name the first class of a mode. Null means never. Labels have the fonts of the theme and the colors of the widget. The sidebar is a list of tabs for screen readers, like the bar and the rail.
- `ResponsiveTable` takes the whole width, scrolls if its height is limited, gets higher rows for large text, and can sort cards. A row with missing cells no longer crashes. One with too many is an error in debug builds.
- `ResponsiveImage.autoOptimize` decodes for the real pixels of the screen and the shape of the picture. It was blurry, could distort the picture and could throw.
- `AnimatedResponsiveTransition` only animates when another widget is shown, and turns around with its state.
- `ContainerQuery` has default breakpoints. `onChanged` gets the last report and the new size.
- `AdaptiveContainer` reports a widget that can never appear, in debug builds.
- `ScalifySection` and `AppWidthLimiter` hear only of the notches, bars and keyboards that reach into them.
- `ScalifySliverAppBar`: the title stands beside the back button, and not over it.
- `elevation` shows a shadow in `ResponsiveNavigation` and `ScalifySliverAppBar`, also with Material 3.
- `ScalifyDebugOverlay` works around the whole app, and turning it on or off no longer starts the app again. "Updates" replaces "Rebuilds", which counted the panel itself.
- `watch:` parameters only count with `ScalifyConfig.watch`.
- The context of `ScalifyProvider.builder` is below the provider now, so it sees your settings. The builder only runs again if something that it uses changes.
- `ResponsiveHelper.fromContext(context)` is the same as `context.responsiveHelper`. It used the default settings before.
- `ResponsiveWrap` takes its gaps from the nearest provider or section, and needs one unless `scaleSpacing` is false.
- `ResponsiveImage`: a `placeholder` has the width and height of the picture, and no longer comes back when the class of the window changes. A desktop without a picture of its own takes `smallDesktop` before `tablet`.
- `ResponsiveTable`: with a `mobileCardBuilder`, `onRowTap` also works with the keyboard and screen readers. A table without columns is empty, where it was an error.
- `ScalifySliverAppBar.foregroundColor` also colors the title.
- `NavDestination.badge` has the colors and the text style of the theme. In the sidebar, it is at the end of the line. A rail without labels has 48 pixels for each destination, and a `ListTile` in the footer of the sidebar shows its ink.
- `AnimatedResponsiveTransition`: `fadeSlide` comes from the left in right-to-left, and `fadeSlide` and `fadeScale` apply the curve once, where it counted twice.
- `AppWidthLimiter`: above `maxWidth`, the page has to fill its space, as it does below that limit.
- `ContainerQueryData` compares sizes exactly, where it ignored up to half a pixel. More than five breakpoints are an error in debug builds.
- `ResponsiveText.stepGranularity: double.infinity` means the size of the style or `minFontSize`, and nothing between.

### Fixed

- **`ResponsiveNavigation` lost what somebody had typed** whenever the window changed between bar, rail and sidebar. So did `AppWidthLimiter` at its limits.
- The keyboard moved the bar of `ResponsiveNavigation` up in a `Scaffold`, and insets counted twice. The keyboard covers it now.
- A section or a limiter in the page of a `ResponsiveNavigation` hears of exactly the part of the keyboard that covers it: the height of the bar counts once, and not twice.
- In right-to-left, the badge of a destination grew over its icon, and with large text it hid most of it. It is the mirror image now, moves away from the icon where there is room, and stands behind the label in an extended rail.
- The Tab key could lead to a row or a destination that was scrolled out of sight.
- `ScalifySliverPersistentHeader` showed the content of its first build for ever.
- The panel of `ScalifyDebugOverlay` let the page shine through, so that titles were hard to read on a light page. It is opaque now.
- `ScalifyBox` without the `referenceHeight` that its `fit` needs assumed a square. It is an error now.
- `ResponsiveTable` could hide rows, and cut off large text.
- The images on pub.dev are new. The old one showed an app of version 1.0.0.

### Removed

- From `ScalifyConfig`: `respectTextScaleFactor`, `memoryProtectionThreshold`, `highResScaleFactor`, `autoSwapDimensions`, `debounceWindowMillis`, `rebuildScaleThreshold`, `rebuildWidthPxThreshold`, `enableGranularNotifications`, `legacyContainerTierMapping`, `showDeprecationBanner`, `watchBreakpoint` and `minWidth`. The last one is a setting of `AppWidthLimiter`.
- `ScalifyProvider.observeMetrics`.
- `ScalifyAspect.text`, and `textScaleFactor` of `ResponsiveData` and `ResponsiveHelper`. Use `MediaQuery.textScalerOf(context)`.
- `ResponsiveData.identity`, `fromMediaQuery`, `isOverMaxWidth` and the four getters that end with `Id`.
- `GlobalResponsive.update`, `ScalifySpacing`, and `ScalifyBuilder`, which was deprecated since 3.0.0. Use `ScalifyConfig(spacing: ...)` and `ResponsiveBuilder`.

### Example

- A new app: a small shop with a catalog, 200 orders and settings, a page for each feature of the package, and an inspector that simulates windows, text sizes, languages and settings.
- It starts in English, whatever the language of the device is. A button in the bar changes to Arabic and back.
- It works without a network, except on the web, where Flutter loads its engine and fonts from Google. It has a benchmark in `example/integration_test/`.

## [3.1.0] - 2026-02-23

### Added

- `ResponsiveText`: text that shrinks to fit, and a `shortText` for small screens.
- Spacing tokens: `Spacing.md.gap`, `Spacing.lg.insets`, and `SpacingScale`.
- `ScalifyDebugOverlay`: a panel with the size and the scales, in debug builds only.
- `ResponsiveNavigation`: a `NavigationBar`, a `NavigationRail` or a sidebar, with `bottomNavBuilder`, `sidebarHeader`, `sidebarFooter`, `showInSidebar` and badges.
- `ResponsiveWrap`: a `Wrap` with scaled gaps.
- `ResponsiveImage`: another picture for each class, with `autoOptimize`, `placeholder`, `errorWidget` and `borderRadius`.
- `AnimatedResponsiveTransition`: `fade`, `fadeSlide`, `scale`, `fadeScale`, and transitions of your own.
- `ResponsiveTable`: a `DataTable`, or a list of cards on phones, with `hiddenColumnsOnMobile`, `mobileCardBuilder`, `onRowTap` and sorting. `cardShrinkWrap` and `cardPhysics` control how the cards scroll. *With the default settings, all cards were built at once.*
- `ResponsiveConstraints`: other limits for each class.
- `ScalifySliverAppBar`, `ScalifySliverHeader` and `ScalifySliverPersistentHeader`.
- 312 tests, 208 before.

## [3.0.0] - 2026-02-16

### Added

- `ScalifyAspect` with `type`, `scale` and `text`, and whole numbers to compare the scales. *Neither had an effect until 4.0.0: every widget heard of every change.*
- `ScalifyProvider.builder` and `observeMetrics`.
- `ScalifySection`, a part of the page with sizes of its own.
- `context.w()`, `context.h()`, `context.r()`, `context.s()`, `context.fz()`, `context.sp()`, `context.iz()`, `context.pw()` and `context.hp()`.
- `.pw` and `.hp`.
- `ScalifyConfig.autoSwapDimensions`, `enableGranularNotifications`, `legacyContainerTierMapping`, `showDeprecationBanner` and `minWidth`. *All five are gone in 4.0.0.*
- A banner in debug builds about `legacyContainerTierMapping`. *A tap on it crashed. It is gone in 4.0.0.*
- `ContainerQuery.onChanged`. *From this version until 4.0.0, a `ContainerQuery` was also built again with every change of the provider.*
- `AppWidthLimiter.minWidth`, which scrolls sideways in narrow windows.
- 208 tests.

### Changed

- `scaleFactor` is the smaller one of the scales for the width and the height.
- `textScaler` replaces `textScaleFactor` of older Flutter versions.
- `ResponsiveGrid` keeps its delegate. *So it ignored some later changes of its settings, until 4.0.0.*
- `valueByScreen` goes through all smaller classes until one has a value.
- `ScalifyBuilder` is deprecated. Use `ResponsiveBuilder`.

## [2.2.4] - 2025-12-31

- Added `ScalifyBuilder`, which is built again with every change of the window.

## [2.2.3] - 2025-12-21

- Removed platform folders that nobody used from the root of the project. No change in the code.

## [2.2.2] - 2025-12-20

- `ScalifyBox` has an `alignment`, and its scaler has new methods: `w`, `h`, `iz`, `si`, `sbh`, `sbw`, `ph` and `pv`.

## [2.2.1] - 2025-12-19

- The new widgets of 2.2.0 and the extension on `ThemeData` can be imported. They were missing in the exports.
- Comments for the documentation.

## [2.2.0] - 2025-12-19

### Breaking

- `ResponsiveProvider` is `ScalifyProvider` now, and `ResponsiveConfig` is `ScalifyConfig`.

### Added

- `ThemeData.scale(context)` for the text of a theme. *With a plain `ThemeData`, whose styles have no sizes, it failed in debug builds. In 3.0.0 and 3.1.0 it lost fonts, weights and some sizes. 4.0.0 repairs it.*
- `minFontSize` and `maxFontSize` in `ScalifyConfig`.
- `ResponsiveVisibility`, `ResponsiveLayout` and `ResponsiveBuilder`.

## [2.1.0] - 2025-12-16

### Added

- `ResponsiveGrid` with columns for six classes, or as many as fit.
- `ResponsiveFlex`, a row that becomes a column.
- `ContainerQuery` and `AdaptiveContainer`, which follow the width of their parent.

### Changed

- Inside an `AppWidthLimiter`, sizes follow the limited width.

## [2.0.2] - 2025-12-06

- `context.valueByScreen()` is back. 2.0.1 had removed it by accident.

## [2.0.1] - 2025-12-06

- Removed the cache of 2.0.0 for padding and corners.
- Scales are compared as whole numbers, so very small changes build nothing.
- *This entry also named assertions for `GlobalResponsive`. The code for them checked nothing.*

## [2.0.0] - 2025-12-04

### Added

- `designWidth` and `designHeight`. Sizes follow the window divided by the design, where every class had a fixed factor before.
- `ScalifyBox` and `ScalifyFit`.
- `memoryProtectionThreshold` and `highResScaleFactor`, for very wide screens. *With a design for a phone they had no effect in 3.x, because the limit `maxScale` came first. They are gone in 4.0.0.*
- A cache for padding and corners.
- `debounceWindowMillis`, `rebuildScaleThreshold` and `rebuildWidthPxThreshold`: the provider waits for a resize to end, and ignores small changes. *The debounce had no effect in 3.x, and the thresholds left sizes out of date. All three are gone in 4.0.0.*

## [1.0.1] - 2025-12-03

- No crash without a `MediaQuery`, and with a window without a size.
- `scaleWidth` and `scaleHeight`, beside one scale for both.
- `respectTextScaleFactor`, `minScale`, `maxScale` and `outerHorizontalPadding` in `ResponsiveConfig`.
- A list for padding has to have 1, 2 or 4 numbers.
- `AppWidthLimiter.horizontalPadding`.
- *This entry named a warning for `GlobalResponsive.data` without a provider. Later versions had none until 4.0.0, which has one in debug builds.*

## [1.0.0] - 2025-11-28

The first version.

- Extensions on numbers for text, icons, sizes, padding, gaps and corners.
- `ResponsiveProvider`, which is `ScalifyProvider` since 2.2.0.
- `ResponsiveHelper` with the class of the screen, and `AppWidthLimiter`.
