import 'package:flutter/widgets.dart';

import 'responsive_data.dart';
import 'responsive_extensions.dart';
import 'scalify_provider.dart';
import 'slot_image.dart';

/// Shows a different picture for each class of windows, for example one with fewer pixels on
/// a phone than on a desktop.
///
/// ```dart
/// ResponsiveImage(
///   mobile: const AssetImage('assets/banner_small.webp'),
///   tablet: const AssetImage('assets/banner_medium.webp'),
///   desktop: const AssetImage('assets/banner_large.webp'),
///   height: context.s(200),
///   width: double.infinity,
/// )
/// ```
///
/// Only [mobile] is needed. A class without a picture of its own shows that of the next
/// smaller one that has one, like `context.valueByScreen()`. Only the picture that is shown is
/// loaded. When the window changes its class, the old picture stays until the new one is
/// there.
///
/// It needs a [ScalifyProvider] above it and follows the nearest one. So in a [ScalifySection]
/// the width of the section decides about the class.
class ResponsiveImage extends StatefulWidget {
  /// The picture on phones and watches, and on a larger class if neither that nor one in
  /// between has a picture.
  final ImageProvider mobile;

  /// The picture on a [ScreenType.tablet].
  final ImageProvider? tablet;

  /// The picture on a [ScreenType.smallDesktop].
  final ImageProvider? smallDesktop;

  /// The picture on a [ScreenType.desktop].
  final ImageProvider? desktop;

  /// The picture on a [ScreenType.largeDesktop].
  final ImageProvider? largeDesktop;

  /// How the picture is fitted into its space. The default is [BoxFit.cover]: it fills all of
  /// it, and what sticks out is cut off.
  final BoxFit fit;

  /// The width in logical pixels, like [Image.width]. It isn't scaled, so use for example
  /// `context.w(200)`. With [double.infinity], it is as wide as the parent allows.
  final double? width;

  /// The height in logical pixels, like [Image.height]. It isn't scaled, so use for example
  /// `context.s(200)`. With [double.infinity], it is as high as the parent allows.
  final double? height;

  /// Which part of the picture is shown, or where it lies in its space.
  ///
  /// An [AlignmentDirectional] follows the direction of the text, and an [Alignment] doesn't.
  final AlignmentGeometry alignment;

  /// What is shown until the first picture has arrived. It gets the same [width] and [height],
  /// so nothing on the page moves afterwards. If only one of them is known, it decides about
  /// the other one itself.
  final Widget? placeholder;

  /// What is shown if the picture can't be loaded. It has the size that it wants to have, and
  /// not [width] and [height].
  final Widget? errorWidget;

  /// Whether the picture is decoded with only as many pixels as the screen can show in its
  /// space. This saves memory if the file is larger than that.
  ///
  /// The pixel ratio of the screen counts: on a phone with 3×, a picture of 100×50 gets
  /// 300×150 pixels. The shape, the size and the visible part of the picture stay as they are
  /// without this option, apart from rounding to whole pixels. If the file has fewer pixels,
  /// all of them are used.
  ///
  /// When the space changes, the picture is only scaled at first. Once the space stands still,
  /// it is decoded again if it has too few pixels or many more than it needs. Then the file is
  /// read once more, and downloaded once more if it comes from a [NetworkImage]. After such a
  /// change it can have up to twice as many pixels in each direction as it needs.
  ///
  /// The pixels are those of a [ResizeImage] with the right size. Flutter makes a JPEG smaller
  /// cleanly. But thin lines and small text in a PNG suffer if it has more than about twice as
  /// many pixels in each direction as it needs.
  ///
  /// It has no effect on pictures that move, on a [ResizeImage], which already has a size, and
  /// on an [ImageProvider] that has no `loadImage`, only the older `loadBuffer`.
  /// A widget that scales everything in it, like [FittedBox], isn't taken into account.
  final bool autoOptimize;

  /// The radius of the round corners. If null, the corners stay square.
  ///
  /// A [BorderRadiusDirectional] follows the direction of the text.
  final BorderRadiusGeometry? borderRadius;

  /// A color that is mixed with each pixel of the picture, see [Image.color].
  final Color? color;

  /// How [color] is mixed with the picture. If null, it is [BlendMode.srcIn].
  final BlendMode? colorBlendMode;

  /// What a screen reader says for this picture.
  final String? semanticLabel;

  /// Creates a [ResponsiveImage].
  const ResponsiveImage({
    super.key,
    required this.mobile,
    this.tablet,
    this.smallDesktop,
    this.desktop,
    this.largeDesktop,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.alignment = Alignment.center,
    this.placeholder,
    this.errorWidget,
    this.autoOptimize = false,
    this.borderRadius,
    this.color,
    this.colorBlendMode,
    this.semanticLabel,
  });

  @override
  State<ResponsiveImage> createState() => _ResponsiveImageState();

  bool _hasSameSources(ResponsiveImage other) =>
      mobile == other.mobile &&
      tablet == other.tablet &&
      smallDesktop == other.smallDesktop &&
      desktop == other.desktop &&
      largeDesktop == other.largeDesktop;
}

class _ResponsiveImageState extends State<ResponsiveImage> {
  /// Whether one of the pictures has arrived. While the next one loads, Flutter says that there
  /// is none, but still has the old one.
  bool _hasPicture = false;

  @override
  void didUpdateWidget(ResponsiveImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // With other sources, the old picture probably shows something else.
    if (!widget._hasSameSources(oldWidget)) _hasPicture = false;
  }

  @override
  Widget build(BuildContext context) {
    final ResponsiveImage(:width, :height, :borderRadius) = widget;
    final source = context.valueByScreen(
      mobile: widget.mobile,
      tablet: widget.tablet,
      smallDesktop: widget.smallDesktop,
      desktop: widget.desktop,
      largeDesktop: widget.largeDesktop,
    );

    final image = widget.autoOptimize
        ? SlotImageBuilder(
            source: source,
            fit: widget.fit,
            width: width,
            height: height,
            builder: _buildImage,
          )
        : _buildImage(source, width: width, height: height);
    return borderRadius == null
        ? image
        : ClipRRect(borderRadius: borderRadius, child: image);
  }

  Widget _buildImage(ImageProvider image, {double? width, double? height}) {
    final ResponsiveImage(:placeholder, :errorWidget) = widget;
    return Image(
      image: image,
      width: width,
      height: height,
      fit: widget.fit,
      alignment: widget.alignment,
      color: widget.color,
      colorBlendMode: widget.colorBlendMode,
      semanticLabel: widget.semanticLabel,
      gaplessPlayback: true,
      frameBuilder: placeholder == null
          ? null
          : (context, child, frame, wasSynchronouslyLoaded) {
              if (frame != null) _hasPicture = true;
              if (_hasPicture) return child;
              return SizedBox(width: width, height: height, child: placeholder);
            },
      errorBuilder: errorWidget == null
          ? null
          : (context, error, stackTrace) => widget.autoOptimize
                ? InsteadOfPicture(child: errorWidget)
                : errorWidget,
    );
  }
}
