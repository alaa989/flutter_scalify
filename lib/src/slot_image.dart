import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Decodes [source] for the space that it gets on the page, and hands it to [builder].
///
/// The first decode has exactly the pixels that the screen can show there. When the space
/// changes, the picture is scaled at first. Once the space has stood still for a frame, the
/// picture is decoded anew, but only if it has too few pixels, or more than twice as many as
/// it needs in one direction. So dragging a window or opening a panel doesn't read it in
/// every frame.
class SlotImageBuilder extends StatefulWidget {
  const SlotImageBuilder({
    super.key,
    required this.source,
    required this.fit,
    required this.width,
    required this.height,
    required this.builder,
  });

  final ImageProvider source;
  final BoxFit fit;
  final double? width;
  final double? height;

  /// Builds the image. It has to follow the constraints without a size of its own.
  final Widget Function(ImageProvider image) builder;

  @override
  State<SlotImageBuilder> createState() => _SlotImageBuilderState();
}

class _SlotImageBuilderState extends State<SlotImageBuilder> {
  /// The space of the last layout, in the pixels of the screen.
  BoxConstraints? _slot;

  /// The space that the picture is decoded for. Null until there is any.
  BoxConstraints? _decodedFor;

  bool _isWaiting = false;

  @override
  void didUpdateWidget(SlotImageBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Another picture has to be read anyway, so it gets exactly what it needs.
    if (widget.source != oldWidget.source) _decodedFor = null;
  }

  Widget _buildImage(BuildContext context, _Space space) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final slot = space.constraints * pixelRatio;
    _slot = slot;
    if (_decodedFor == null) {
      final hasSpace = !slot.biggest.isEmpty;
      // Nothing can be seen here, so there is nothing to read yet.
      if (!hasSpace && !space.dependsOnPicture) return const SizedBox.shrink();
      // Or there is no space because nobody knows how large the picture is. Then its own size
      // comes first.
      _decodedFor = hasSpace ? slot : const BoxConstraints();
    } else if (_needsDecode && !_isWaiting) {
      _isWaiting = true;
      _decodeOnceStill();
    }
    return widget.builder(
      SlotImage(
        widget.source,
        slot: _decodedFor!,
        pixelRatio: pixelRatio,
        fit: widget.fit,
      ),
    );
  }

  /// Whether the picture has too few pixels for the space, or far too many.
  bool get _needsDecode {
    final slot = _slot!, decodedFor = _decodedFor;
    if (decodedFor == null) return false;
    // The numbers of both grow and shrink together. So if each is between one and two times
    // what it has to be, then the pixels are too.
    bool suits(double decoded, double needed) =>
        decoded >= needed && decoded <= needed * 2;
    return !slot.biggest.isEmpty &&
        !(suits(decodedFor.minWidth, slot.minWidth) &&
            suits(decodedFor.maxWidth, slot.maxWidth) &&
            suits(decodedFor.minHeight, slot.minHeight) &&
            suits(decodedFor.maxHeight, slot.maxHeight));
  }

  /// Waits for a frame that leaves the space as it is.
  void _decodeOnceStill() {
    final scheduler = SchedulerBinding.instance;
    final before = _slot;
    // From the start of the next frame to its end.
    scheduler.scheduleFrameCallback((_) {
      scheduler.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_slot != before) return _decodeOnceStill();
        _isWaiting = false;
        if (_needsDecode) setState(() => _decodedFor = _nextSlot());
      });
    });
  }

  /// The space to decode for from now on.
  BoxConstraints _nextSlot() {
    final slot = _slot!, decodedFor = _decodedFor!;
    var growth = 0.0;
    for (final (now, before) in [
      (slot.maxWidth, decodedFor.maxWidth),
      (slot.maxHeight, decodedFor.maxHeight),
    ]) {
      if (now.isFinite && before.isFinite) {
        growth = math.max(growth, now / before);
      }
    }
    // Somebody who drags a window slowly rests often. So a space that has grown a little gets
    // half as much again as before, and it takes a while until the next decode.
    return growth > 1 && growth < 1.5 ? slot * (1.5 / growth) : slot;
  }

  @override
  Widget build(BuildContext context) => _Slot(
        width: widget.width,
        height: widget.height,
        builder: _buildImage,
      );
}

/// Gives something below a [SlotImageBuilder] the size that it wants to have, and not that of the
/// picture. For what is shown instead of it.
class InsteadOfPicture extends SingleChildRenderObjectWidget {
  const InsteadOfPicture({super.key, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderInsteadOfPicture();
}

class _RenderInsteadOfPicture extends RenderProxyBox {}

/// The constraints for the picture, and whether a parent asks for its size to choose them.
typedef _Space = ({BoxConstraints constraints, bool dependsOnPicture});

/// A box of a certain width and height that builds its child during the layout, for the
/// space that is really there.
///
/// Unlike a [LayoutBuilder], it can tell how large it would like to be. So it also works in a
/// dialog, an [IntrinsicHeight] or a table.
class _Slot extends AbstractLayoutBuilder<_Space> {
  const _Slot({
    required this.width,
    required this.height,
    required this.builder,
  });

  final double? width;
  final double? height;

  @override
  final Widget Function(BuildContext context, _Space space) builder;

  BoxConstraints get _size =>
      BoxConstraints.tightFor(width: width, height: height);

  @override
  _RenderSlot createRenderObject(BuildContext context) => _RenderSlot(_size);

  @override
  void updateRenderObject(BuildContext context, _RenderSlot renderObject) =>
      renderObject.additionalConstraints = _size;
}

class _RenderSlot extends RenderConstrainedBox
    with
        RenderObjectWithLayoutCallbackMixin,
        RenderAbstractLayoutBuilderMixin<_Space, RenderBox> {
  _RenderSlot(BoxConstraints size) : super(additionalConstraints: size);

  @override
  _Space get layoutInfo => (
        constraints: _within(constraints),
        dependsOnPicture: _answeredFor != null
      );

  BoxConstraints _within(BoxConstraints constraints) {
    var BoxConstraints(:minWidth, :minHeight) = additionalConstraints;
    // Nobody can draw a picture without an end. Where the parent has none either, it is as
    // large as it is by itself.
    if (minWidth.isInfinite && !constraints.hasBoundedWidth) minWidth = 0;
    if (minHeight.isInfinite && !constraints.hasBoundedHeight) minHeight = 0;
    return additionalConstraints
        .copyWith(minWidth: minWidth, minHeight: minHeight)
        .enforce(constraints);
  }

  @override
  void performLayout() {
    runLayoutCallback();
    final limits = _showsPicture ? _within(constraints) : constraints;
    size = (child!..layout(limits, parentUsesSize: true)).size;
    final ownSize = _ownSize;
    if (_answeredFor != null && _answeredFor != ownSize) {
      // Only once for each size, because a parent may not want to know it any more.
      _answeredFor = ownSize;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (attached) markNeedsLayout();
      });
    }
  }

  bool get _showsPicture => child is! _RenderInsteadOfPicture;

  /// The size that the child had by itself when a parent last asked for it.
  ///
  /// A parent asks before it lays out this box, and the child is only built afterwards. So a
  /// picture that arrives in between makes the answer wrong, and the parent has to ask once
  /// more.
  Size? _answeredFor;

  Size get _ownSize {
    final child = this.child;
    return child == null
        ? Size.zero
        : Size(
            child.getMaxIntrinsicWidth(double.infinity),
            child.getMaxIntrinsicHeight(double.infinity),
          );
  }

  T _answer<T>(T answer) {
    _answeredFor = _ownSize;
    return answer;
  }

  // The answers of Flutter's own image, which also counts a width in what it says about the
  // height, and the other way round. But an answer has to have an end, so a side without one
  // counts as the size of the picture.

  @override
  double computeMaxIntrinsicWidth(double height) {
    if (!_showsPicture) return _answer(child!.getMaxIntrinsicWidth(height));
    final slot = _within(BoxConstraints.tightForFinite(height: height));
    return _answer(
      slot.constrainWidth(child?.getMaxIntrinsicWidth(slot.maxHeight) ?? 0),
    );
  }

  @override
  double computeMaxIntrinsicHeight(double width) {
    if (!_showsPicture) return _answer(child!.getMaxIntrinsicHeight(width));
    final slot = _within(BoxConstraints.tightForFinite(width: width));
    return _answer(
      slot.constrainHeight(child?.getMaxIntrinsicHeight(slot.maxWidth) ?? 0),
    );
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    if (!_showsPicture) return _answer(child!.getMinIntrinsicWidth(height));
    return _hasSize ? computeMaxIntrinsicWidth(height) : 0;
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    if (!_showsPicture) return _answer(child!.getMinIntrinsicHeight(width));
    return _hasSize ? computeMaxIntrinsicHeight(width) : 0;
  }

  bool get _hasSize =>
      additionalConstraints.hasTightWidth ||
      additionalConstraints.hasTightHeight;

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final limits = _showsPicture ? _within(constraints) : constraints;
    return _answer(child?.getDryLayout(limits) ?? limits.smallest);
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) =>
      _answer(
        child?.getDryBaseline(
          _showsPicture ? _within(constraints) : constraints,
          baseline,
        ),
      );
}

/// The picture of [source], decoded with as many pixels as it takes to show it in [slot].
///
/// Flutter's own [ResizeImage] doesn't know the shape of the picture and how it is fitted
/// into the space. With one side it can be too small for [BoxFit.cover], with both it is
/// distorted. It also makes the picture itself smaller, which counts wherever the picture
/// decides about the size.
///
/// This one keeps the shape and the size of the picture, and only the number of pixels
/// changes. It never decodes more pixels than there are.
@immutable
class SlotImage extends ImageProvider<SlotImageKey> {
  const SlotImage(
    this.source, {
    required this.slot,
    required this.pixelRatio,
    required this.fit,
  });

  final ImageProvider source;

  /// The space for the picture, in pixels of the screen.
  final BoxConstraints slot;

  /// The number of these pixels for one logical pixel.
  final double pixelRatio;

  final BoxFit fit;

  @override
  Future<SlotImageKey> obtainKey(ImageConfiguration configuration) => source
      .obtainKey(configuration)
      .then((key) => SlotImageKey(key, this, configuration));

  @override
  ImageStreamCompleter loadImage(
    SlotImageKey key,
    ImageDecoderCallback decode,
  ) {
    int? naturalWidth;
    Future<ui.Codec> decodeForSlot(
      ui.ImmutableBuffer buffer, {
      ui.TargetImageSizeCallback? getTargetSize,
    }) =>
        decode(
          buffer,
          // A source that chooses a size itself, like a ResizeImage, keeps it.
          getTargetSize: getTargetSize ??
              (width, height) {
                naturalWidth = width;
                return _targetSize(width, height);
              },
        );

    final decoded = source.loadImage(key.source, decodeForSlot);
    final completer = _NaturalSizeCompleter(
      decoded.runtimeType == _nothing
          // Flutter can still load such a source itself, with all its pixels.
          ? source.resolve(key.configuration)
          : (ImageStream()..setCompleter(decoded)),
      naturalWidth: () => naturalWidth,
      source: source,
    );
    // So that the next try reads it again. The cache may only get it after an error, so not
    // at once.
    return completer
      ..addEphemeralErrorListener(
        (error, stackTrace) => scheduleMicrotask(
          () => PaintingBinding.instance.imageCache.evict(key),
        ),
      );
  }

  /// What Flutter returns for a source that only knows how pictures were loaded before
  /// Flutter 3.7. It never gets a picture.
  static final Type _nothing = const _EmptySource()
      .loadImage(
        const _EmptySource(),
        PaintingBinding.instance.instantiateImageCodecWithSize,
      )
      .runtimeType;

  ui.TargetImageSize _targetSize(int width, int height) {
    // A picture may have a scale, but nobody knows it before it is decoded. With 1, the pixels
    // are always enough, and exact wherever the space decides about the size.
    final natural = Size(width.toDouble(), height.toDouble()) * pixelRatio;
    final shown = slot.constrainSizeAndAttemptToPreserveAspectRatio(natural);
    final FittedSizes(:source, :destination) = applyBoxFit(fit, natural, shown);
    if (source.isEmpty) return const ui.TargetImageSize(width: 1, height: 1);

    // How many pixels of the screen show one pixel of the picture, in the direction in which
    // these are more.
    final share = pixelRatio *
        math.max(
          destination.width / source.width,
          destination.height / source.height,
        );
    if (share >= 1) return const ui.TargetImageSize();
    int side(int natural) => math.max(1, (natural * share).round());
    return ui.TargetImageSize(width: side(width), height: side(height));
  }

  @override
  bool operator ==(Object other) =>
      other is SlotImage &&
      other.source == source &&
      other.slot == slot &&
      other.pixelRatio == pixelRatio &&
      other.fit == fit;

  @override
  int get hashCode => Object.hash(source, slot, pixelRatio, fit);

  @override
  String toString() => 'SlotImage($source, $slot, $fit)';
}

/// See [SlotImage._nothing].
class _EmptySource extends ImageProvider<_EmptySource> {
  const _EmptySource();

  @override
  Future<_EmptySource> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);
}

/// Tells pictures apart in the image cache.
@immutable
class SlotImageKey {
  const SlotImageKey(this.source, this._image, this.configuration);

  /// The key of the source.
  final Object source;

  /// Where the picture is shown. If it makes a difference, the key of the source says so.
  final ImageConfiguration configuration;

  final SlotImage _image;

  @override
  bool operator ==(Object other) =>
      other is SlotImageKey &&
      other.source == source &&
      other._image.slot == _image.slot &&
      other._image.pixelRatio == _image.pixelRatio &&
      other._image.fit == _image.fit;

  @override
  int get hashCode =>
      Object.hash(source, _image.slot, _image.pixelRatio, _image.fit);
}

/// Passes on the frames of a picture that was decoded with fewer pixels, with a scale that
/// gives them the size of the original.
class _NaturalSizeCompleter extends ImageStreamCompleter {
  _NaturalSizeCompleter(
    this._decoded, {
    required this.naturalWidth,
    required ImageProvider source,
  }) {
    debugLabel = _decoded.completer?.debugLabel;
    _listener = ImageStreamListener(
      _passOn,
      onChunk: reportImageChunkEvent,
      onError: (error, stackTrace) => reportError(
        context: ErrorDescription('loading an image'),
        exception: error,
        stack: stackTrace,
        informationCollector: () => [
          DiagnosticsProperty<ImageProvider>('Image provider', source),
        ],
        silent: true,
      ),
    );
  }

  final ImageStream _decoded;

  /// Null if it was not decoded for a certain size.
  final ValueGetter<int?> naturalWidth;

  /// Without this, [_decoded] would end as soon as nobody listens for a while. Until the first
  /// frame the image cache listens, and maybe there is no completer yet.
  ImageStreamCompleterHandle? _handle;

  late final ImageStreamListener _listener;

  void _passOn(ImageInfo info, bool wasSynchronous) {
    _handle ??= _decoded.completer!.keepAlive();
    final naturalWidth = this.naturalWidth();
    setImage(
      naturalWidth == null
          ? info
          : ImageInfo(
              image: info.image,
              // Flutter decodes a picture that moves with all its pixels, so look at the result.
              scale: info.scale * info.image.width / naturalWidth,
              debugLabel: info.debugLabel,
            ),
    );
  }

  // A picture that moves stands still while nobody listens. So this only listens while it has
  // listeners itself.
  @override
  void addListener(ImageStreamListener listener) {
    if (!hasListeners) _decoded.addListener(_listener);
    super.addListener(listener);
  }

  @override
  void removeListener(ImageStreamListener listener) {
    final hadListeners = hasListeners;
    super.removeListener(listener);
    if (hadListeners && !hasListeners) _decoded.removeListener(_listener);
  }

  @override
  void onDisposed() {
    _handle?.dispose();
    super.onDisposed();
  }
}
