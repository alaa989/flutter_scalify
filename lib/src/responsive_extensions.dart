import 'package:flutter/widgets.dart';

import 'font_size.dart';
import 'responsive_data.dart';
import 'responsive_helper.dart';
import 'root_values.dart';
import 'scalify_config.dart';
import 'scalify_provider.dart';
import 'spacing_scale.dart';

/// The sizes of the design as methods of the context: `context.w(100)`,
/// `context.fz(16)`, `context.p(12)`.
///
/// They do the same as the number extensions of the same name, which
/// [ResponsiveExtension] describes, with two differences:
///
/// - They use the nearest [ScalifyProvider]. So inside a [ScalifySection] they give
///   the sizes of the section, while `100.w` always gives those of the window.
/// - Only the widget that uses them is built again when a size changes, and not
///   everything below the provider.
///
/// Two names differ, because one name can't stand for two things: `[16, 8].p` is
/// `context.pList([16, 8])`, and `Spacing.md.value` is `context.spacing(Spacing.md)`. For
/// `16.sc` and `16.ui`, which are other names for `16.s`, use `context.s(16)`. Only here,
/// [sp] is another name for [fz]: numbers have no `16.sp`.
///
/// They throw an error if there is no [ScalifyProvider] above.
extension ResponsiveContext on BuildContext {
  /// The data of the nearest [ScalifyProvider]. The widget is built again when
  /// anything in it changes.
  ResponsiveData get responsiveData => ScalifyProvider.of(this);

  /// Helpers for the same data as [responsiveData].
  ResponsiveHelper get responsiveHelper =>
      ResponsiveHelper.fromData(responsiveData);

  /// Returns the value for the class of the window, or the one for the next smaller
  /// class that has one. A watch without a value gets [mobile].
  ///
  /// Usage: `context.valueByScreen<double>(mobile: 10, tablet: 20)`
  T valueByScreen<T>({
    required T mobile,
    T? watch,
    T? tablet,
    T? smallDesktop,
    T? desktop,
    T? largeDesktop,
  }) {
    final data = ScalifyProvider.of(this, aspect: ScalifyAspect.type);
    return ResponsiveHelper.fromData(data).valueByScreen(
      mobile: mobile,
      watch: watch,
      tablet: tablet,
      smallDesktop: smallDesktop,
      desktop: desktop,
      largeDesktop: largeDesktop,
    );
  }

  /// The data for a size of the design. Every method below looks it up once.
  ResponsiveData get _sizes =>
      ScalifyProvider.of(this, aspect: ScalifyAspect.scale);

  /// The data for a share of the window.
  ResponsiveData get _window =>
      ScalifyProvider.of(this, aspect: ScalifyAspect.size);

  // --- Sizes ---

  /// Follows the width, like `100.w`.
  double w(num value) => value * _sizes.scaleWidth;

  /// Follows the height, like `100.h`.
  double h(num value) => value * _sizes.scaleHeight;

  /// Follows the shorter side of the window, like `100.s`.
  double s(num value) => value * _sizes.scaleFactor;

  /// A radius, like `12.r`. The same as [s].
  double r(num value) => value * _sizes.scaleFactor;

  /// A font size, like `16.fz`: before the system's text size setting, which Flutter
  /// applies when it draws the text.
  double fz(num value) => fontSizeIn(_sizes, value);

  /// The same as [fz].
  double sp(num value) => fontSizeIn(_sizes, value);

  /// The size of an icon, like `24.iz`. It follows the font scale like [fz], but
  /// without limits in pixels.
  double iz(num value) => value * _sizes.scaleFont;

  /// [s] as a whole number, like `10.si`.
  int si(num value) => wholeSize(value * _sizes.scaleFactor);

  /// A share of the width of the window or section, like `50.pw`: `context.pw(50)` is
  /// half of it.
  double pw(num percent) => (percent / 100) * _window.width;

  /// A share of the height of the window or section, like `25.hp`: `context.hp(25)` is
  /// a quarter of it.
  double hp(num percent) => (percent / 100) * _window.height;

  // --- Gaps ---

  /// A vertical gap of [h], like `20.sbh`.
  SizedBox sbh(num height) => SizedBox(height: h(height));

  /// A horizontal gap of [w], like `20.sbw`.
  SizedBox sbw(num width) => SizedBox(width: w(width));

  /// A box as high as [h] and as wide as [w], like `20.sbhw(width: 10)`.
  SizedBox sbhw(num height, {num? width}) => _box(width, height);

  /// A box as wide as [w] and as high as [h], like `10.sbwh(height: 20)`.
  SizedBox sbwh(num width, {num? height}) => _box(width, height);

  SizedBox _box(num? width, num? height) {
    final ResponsiveData(:scaleWidth, :scaleHeight) = _sizes;
    return SizedBox(
      width: width == null ? null : width * scaleWidth,
      height: height == null ? null : height * scaleHeight,
    );
  }

  // --- Padding ---

  /// Padding on all sides, like `16.p`. It follows [s].
  EdgeInsets p(num value) => EdgeInsets.all(s(value));

  /// Padding on the left and right, like `16.ph`. It follows [w].
  EdgeInsets ph(num value) => EdgeInsets.symmetric(horizontal: w(value));

  /// Padding at the top and bottom, like `16.pv`. It follows [h].
  EdgeInsets pv(num value) => EdgeInsets.symmetric(vertical: h(value));

  /// Padding at the top, like `16.pt`.
  EdgeInsets pt(num value) => EdgeInsets.only(top: h(value));

  /// Padding at the bottom, like `16.pb`.
  EdgeInsets pb(num value) => EdgeInsets.only(bottom: h(value));

  /// Padding on the left in every language, like `16.pl`. See [ps].
  EdgeInsets pl(num value) => EdgeInsets.only(left: w(value));

  /// Padding on the right in every language, like `16.pr`. See [pe].
  EdgeInsets pr(num value) => EdgeInsets.only(right: w(value));

  /// Padding where a line of text starts, like `16.ps`.
  EdgeInsetsDirectional ps(num value) =>
      EdgeInsetsDirectional.only(start: w(value));

  /// Padding where a line of text ends, like `16.pe`.
  EdgeInsetsDirectional pe(num value) =>
      EdgeInsetsDirectional.only(end: w(value));

  /// Padding from a list, like `[16, 8].p`: all sides, or horizontal and vertical, or
  /// left, top, right and bottom.
  EdgeInsets pList(List<num> sides) {
    final data = _sizes;
    double w(num value) => value * data.scaleWidth;
    double h(num value) => value * data.scaleHeight;
    return switch (sides) {
      [final all] => EdgeInsets.all(all * data.scaleFactor),
      [final horizontal, final vertical] => EdgeInsets.symmetric(
        horizontal: w(horizontal),
        vertical: h(vertical),
      ),
      [final left, final top, final right, final bottom] => EdgeInsets.fromLTRB(
        w(left),
        h(top),
        w(right),
        h(bottom),
      ),
      _ => throw _wrongLength(sides),
    };
  }

  /// Padding from a list, like `[16, 8].pd`: all sides, or horizontal and vertical, or
  /// start, top, end and bottom.
  EdgeInsetsDirectional pd(List<num> sides) {
    final data = _sizes;
    double w(num value) => value * data.scaleWidth;
    double h(num value) => value * data.scaleHeight;
    return switch (sides) {
      [final all] => EdgeInsetsDirectional.all(all * data.scaleFactor),
      [final horizontal, final vertical] => EdgeInsetsDirectional.symmetric(
        horizontal: w(horizontal),
        vertical: h(vertical),
      ),
      [final start, final top, final end, final bottom] =>
        EdgeInsetsDirectional.fromSTEB(w(start), h(top), w(end), h(bottom)),
      _ => throw _wrongLength(sides),
    };
  }

  // --- Rounded corners ---

  Radius _radius(num value) => Radius.circular(r(value));

  /// Four round corners, like `12.br`. They follow [r], and so do the others.
  BorderRadius br(num value) => BorderRadius.all(_radius(value));

  /// Round corners at the top, like `12.brt`.
  BorderRadius brt(num value) => BorderRadius.vertical(top: _radius(value));

  /// Round corners at the bottom, like `12.brb`.
  BorderRadius brb(num value) => BorderRadius.vertical(bottom: _radius(value));

  /// Round corners on the left in every language, like `12.brl`. See [brs].
  BorderRadius brl(num value) => BorderRadius.horizontal(left: _radius(value));

  /// Round corners on the right in every language, like `12.brr`. See [bre].
  BorderRadius brr(num value) => BorderRadius.horizontal(right: _radius(value));

  /// Round corners where a line of text starts, like `12.brs`.
  BorderRadiusDirectional brs(num value) =>
      BorderRadiusDirectional.horizontal(start: _radius(value));

  /// Round corners where a line of text ends, like `12.bre`.
  BorderRadiusDirectional bre(num value) =>
      BorderRadiusDirectional.horizontal(end: _radius(value));

  // --- Spacing tokens ---

  /// The size of a token, like `Spacing.md.value`. The tokens come from
  /// [ScalifyConfig.spacing] and follow [s].
  double spacing(Spacing token) {
    final data = _sizes;
    return data.config.spacing.valueOf(token) * data.scaleFactor;
  }

  /// A vertical gap, like `Spacing.md.gap`.
  SizedBox gap(Spacing token) => SizedBox(height: spacing(token));

  /// A horizontal gap, like `Spacing.md.gapW`.
  SizedBox gapW(Spacing token) => SizedBox(width: spacing(token));

  /// A gap in both directions, like `Spacing.md.gapAll`.
  SizedBox gapAll(Spacing token) => SizedBox.square(dimension: spacing(token));

  /// Padding on all sides, like `Spacing.md.insets`.
  EdgeInsets insets(Spacing token) => EdgeInsets.all(spacing(token));

  /// Padding on the left and right, like `Spacing.md.insetsH`.
  EdgeInsets insetsH(Spacing token) =>
      EdgeInsets.symmetric(horizontal: spacing(token));

  /// Padding at the top and bottom, like `Spacing.md.insetsV`.
  EdgeInsets insetsV(Spacing token) =>
      EdgeInsets.symmetric(vertical: spacing(token));

  /// Padding at the top, like `Spacing.md.insetsT`.
  EdgeInsets insetsT(Spacing token) => EdgeInsets.only(top: spacing(token));

  /// Padding at the bottom, like `Spacing.md.insetsB`.
  EdgeInsets insetsB(Spacing token) => EdgeInsets.only(bottom: spacing(token));

  /// Padding on the left in every language, like `Spacing.md.insetsL`. See [insetsS].
  EdgeInsets insetsL(Spacing token) => EdgeInsets.only(left: spacing(token));

  /// Padding on the right in every language, like `Spacing.md.insetsR`. See [insetsE].
  EdgeInsets insetsR(Spacing token) => EdgeInsets.only(right: spacing(token));

  /// Padding where a line of text starts, like `Spacing.md.insetsS`.
  EdgeInsetsDirectional insetsS(Spacing token) =>
      EdgeInsetsDirectional.only(start: spacing(token));

  /// Padding where a line of text ends, like `Spacing.md.insetsE`.
  EdgeInsetsDirectional insetsE(Spacing token) =>
      EdgeInsetsDirectional.only(end: spacing(token));
}

/// The sizes of the design on numbers: `100.w`, `16.fz`, `12.p`.
///
/// ```dart
/// Container(
///   padding: 16.p,
///   decoration: BoxDecoration(borderRadius: 12.br),
///   child: Text('Hello', style: TextStyle(fontSize: 16.fz)),
/// )
/// ```
///
/// ## Which one to use
///
/// - **[s]** follows the shorter side of the window, so rotating a device changes
///   nothing. It suits most sizes: buttons, cards, corners. [r], [sc] and [ui] are
///   other names for the same number. [p], [br] and [si] use it too.
/// - **[fz]** is for text and **[iz]** for icons. Both follow the font scale, which
///   grows more slowly on large screens and stops shrinking at 0.8, while [s] goes on
///   to 0.5. Only [fz] has limits in pixels, [ScalifyConfig.minFontSize] and
///   [ScalifyConfig.maxFontSize].
/// - **[w]** follows the width of the window. [ph], [pl], [pr], [ps], [pe] and [sbw]
///   use it.
/// - **[h]** follows the height of the window. [pv], [pt], [pb] and [sbh] use it.
/// - **[pw]** and **[hp]** are exact shares of the window.
///
/// [w] and [h] stay close to [s]: neither is ever more than
/// [ScalifyConfig.axisStretch] times larger or smaller, 1.25 times by default. Still,
/// they differ in most windows. At 1280×720, with the default design of 375×812,
/// `16.w` is 25.8, `16.s` is 20.6 and `16.h` is 16.5. So `16.p` is no short form of
/// `16.ph` and `16.pv` together.
///
/// ## In sections, and without a provider
///
/// Numbers have no context, so they use the values of the root [ScalifyProvider], also
/// inside a [ScalifySection]. Use the methods of [ResponsiveContext] there. Without a
/// provider, they give the sizes of the design.
///
/// ## Together with other packages
///
/// Other packages put names like `.w`, `.h` or `.r` on numbers as well, for example
/// flutter_screenutil and sizer. If one file imports both, Dart reports that it can't
/// decide between them. Then hide these extensions there and use the methods of the
/// context, which stay:
///
/// ```dart
/// import 'package:flutter_scalify/flutter_scalify.dart' hide ResponsiveExtension;
///
/// SizedBox(width: context.w(100))
/// ```
extension ResponsiveExtension on num {
  // --- Sizes ---
  // The pragmas ask the compiler to inline these. It may decide against it.

  /// Follows the width of the window: its width divided by that of the design,
  /// but not further away from [s] than [ScalifyConfig.axisStretch] allows, and
  /// never more than [ScalifyConfig.maxScale].
  @pragma('vm:prefer-inline')
  double get w => this * RootValues.use(RootValue.scaleWidth).scaleWidth;

  /// Follows the height of the window: its height divided by that of the design,
  /// but not further away from [s] than [ScalifyConfig.axisStretch] allows, and
  /// never more than [ScalifyConfig.maxScale].
  @pragma('vm:prefer-inline')
  double get h => this * RootValues.use(RootValue.scaleHeight).scaleHeight;

  /// Follows the shorter side of the window. Rotating a device doesn't change it.
  @pragma('vm:prefer-inline')
  double get s => this * RootValues.use(RootValue.scaleFactor).scaleFactor;

  /// The same number as [s], for a radius.
  @pragma('vm:prefer-inline')
  double get r => s;

  /// The same number as [s].
  @pragma('vm:prefer-inline')
  double get sc => s;

  /// The same number as [s].
  @pragma('vm:prefer-inline')
  double get ui => s;

  /// The size of text. It follows [ResponsiveData.scaleFont] within the limits
  /// [ScalifyConfig.minFontSize] and [ScalifyConfig.maxFontSize]. The first one never
  /// makes text larger than it was designed, so `0.fz` is 0.
  ///
  /// This is the size before the system's text size setting, which Flutter applies
  /// when it draws the text.
  ///
  /// Throws an [ArgumentError] for a number that is negative, infinite or NaN.
  @pragma('vm:prefer-inline')
  double get fz => fontSizeIn(RootValues.use(RootValue.fontSize), this);

  /// The size of an icon. It follows [ResponsiveData.scaleFont] like [fz], so an icon
  /// changes together with the text beside it. The limits of [fz] in pixels and the
  /// system's text size setting don't apply to it.
  @pragma('vm:prefer-inline')
  double get iz => this * RootValues.use(RootValue.scaleFont).scaleFont;

  /// [s] rounded to a whole number.
  ///
  /// Throws an [ArgumentError] for a number that is infinite or NaN.
  @pragma('vm:prefer-inline')
  int get si => wholeSize(s);

  /// A share of the width of the window: `50.pw` is half of it.
  @pragma('vm:prefer-inline')
  double get pw => (this / 100) * RootValues.use(RootValue.windowWidth).width;

  /// A share of the height of the window: `50.hp` is half of it. The name isn't `ph`,
  /// because that is horizontal padding.
  @pragma('vm:prefer-inline')
  double get hp => (this / 100) * RootValues.use(RootValue.windowHeight).height;

  // --- Gaps ---

  /// A vertical gap of [h].
  SizedBox get sbh => SizedBox(height: h);

  /// A horizontal gap of [w].
  SizedBox get sbw => SizedBox(width: w);

  /// A box as high as [h] and, with a [width], as wide as the `.w` of that.
  SizedBox sbhw({double? width}) => SizedBox(height: h, width: width?.w);

  /// A box as wide as [w] and, with a [height], as high as the `.h` of that.
  SizedBox sbwh({double? height}) => SizedBox(width: w, height: height?.h);

  // --- Padding ---

  /// Padding on all sides. It follows [s].
  EdgeInsets get p => EdgeInsets.all(s);

  /// Padding on the left and right. It follows [w].
  EdgeInsets get ph => EdgeInsets.symmetric(horizontal: w);

  /// Padding at the top and bottom. It follows [h].
  EdgeInsets get pv => EdgeInsets.symmetric(vertical: h);

  /// Padding at the top. It follows [h].
  EdgeInsets get pt => EdgeInsets.only(top: h);

  /// Padding at the bottom. It follows [h].
  EdgeInsets get pb => EdgeInsets.only(bottom: h);

  /// Padding on the left, also in right-to-left languages. [ps] follows the
  /// direction of the text.
  EdgeInsets get pl => EdgeInsets.only(left: w);

  /// Padding on the right, also in right-to-left languages. [pe] follows the
  /// direction of the text.
  EdgeInsets get pr => EdgeInsets.only(right: w);

  /// Padding where a line of text starts: on the left in English, on the right in
  /// Arabic. It follows [w].
  EdgeInsetsDirectional get ps => EdgeInsetsDirectional.only(start: w);

  /// Padding where a line of text ends: on the right in English, on the left in
  /// Arabic. It follows [w].
  EdgeInsetsDirectional get pe => EdgeInsetsDirectional.only(end: w);

  // --- Rounded corners ---

  Radius get _radius => Radius.circular(r);

  /// Four round corners. They follow [r], and so do the others.
  BorderRadius get br => BorderRadius.all(_radius);

  /// Round corners at the top.
  BorderRadius get brt => BorderRadius.vertical(top: _radius);

  /// Round corners at the bottom.
  BorderRadius get brb => BorderRadius.vertical(bottom: _radius);

  /// Round corners on the left, also in right-to-left languages. [brs] follows the
  /// direction of the text.
  BorderRadius get brl => BorderRadius.horizontal(left: _radius);

  /// Round corners on the right, also in right-to-left languages. [bre] follows the
  /// direction of the text.
  BorderRadius get brr => BorderRadius.horizontal(right: _radius);

  /// Round corners where a line of text starts: on the left in English, on the right
  /// in Arabic.
  BorderRadiusDirectional get brs =>
      BorderRadiusDirectional.horizontal(start: _radius);

  /// Round corners where a line of text ends: on the right in English, on the left in
  /// Arabic.
  BorderRadiusDirectional get bre =>
      BorderRadiusDirectional.horizontal(end: _radius);
}

/// Padding from a list of 1, 2 or 4 numbers.
///
/// ```dart
/// [16].p            // all sides, like 16.p
/// [16, 8].p         // horizontal, vertical
/// [16, 8, 24, 8].p  // left, top, right, bottom
/// [16, 8, 24, 8].pd // start, top, end, bottom
/// ```
///
/// Horizontal numbers follow `.w` and vertical ones `.h`. A single number follows `.s`,
/// so `[16].p` and `[16, 16].p` differ in most windows, see [ResponsiveExtension].
///
/// Any other length throws an [ArgumentError].
extension EdgeInsetsListExtension on List<num> {
  /// Padding with left and right in the same place in every language.
  EdgeInsets get p => switch (this) {
    [final all] => EdgeInsets.all(all.s),
    [final horizontal, final vertical] => EdgeInsets.symmetric(
      horizontal: horizontal.w,
      vertical: vertical.h,
    ),
    [final left, final top, final right, final bottom] => EdgeInsets.fromLTRB(
      left.w,
      top.h,
      right.w,
      bottom.h,
    ),
    _ => throw _wrongLength(this),
  };

  /// Padding with start and end, which follow the direction of the text.
  EdgeInsetsDirectional get pd => switch (this) {
    [final all] => EdgeInsetsDirectional.all(all.s),
    [final horizontal, final vertical] => EdgeInsetsDirectional.symmetric(
      horizontal: horizontal.w,
      vertical: vertical.h,
    ),
    [final start, final top, final end, final bottom] =>
      EdgeInsetsDirectional.fromSTEB(start.w, top.h, end.w, bottom.h),
    _ => throw _wrongLength(this),
  };
}

ArgumentError _wrongLength(List<num> sides) => ArgumentError(
  'flutter_scalify: A list for padding needs 1, 2 or 4 numbers, but $sides has '
  '${sides.length}.',
);
