import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Makes a widget of unknown content a button: for a finger, a mouse, the keyboard and a
/// screen reader.
///
/// The content keeps its look. If it is lower than 48 pixels, the button is still that high,
/// with the content in the middle. Buttons in the content stay buttons of their own.
class CardButton extends StatefulWidget {
  const CardButton({
    super.key,
    required this.onTap,
    required this.label,
    required this.focusBorder,
    required this.child,
  });

  /// The smallest height that a finger hits well.
  static const double minHeight = 48;

  final VoidCallback onTap;

  /// What a screen reader says if the content has no text, or keeps it to itself, like a card of
  /// Material does. Otherwise the button is called like the texts of the content.
  final String label;

  /// Drawn on top of the content while the keyboard is on this button.
  final BoxBorder focusBorder;

  final Widget child;

  @override
  State<CardButton> createState() => _CardButtonState();
}

class _CardButtonState extends State<CardButton>
    with AutomaticKeepAliveClientMixin {
  final _focusNode = FocusNode();
  bool _showsFocus = false;

  /// Like an `InkWell` of Material, a list keeps it as long as it has the focus. Otherwise the
  /// keyboard would lose its place when somebody scrolls away with a mouse.
  @override
  bool get wantKeepAlive => _focusNode.hasFocus;

  // For Flutter's keys for buttons, like enter and space. The web has an intent of its own.
  late final Map<Type, Action<Intent>> _actions = {
    ActivateIntent: _ButtonAction<ActivateIntent>(_focusNode, _tap),
    ButtonActivateIntent: _ButtonAction<ButtonActivateIntent>(_focusNode, _tap),
  };

  void _tap() => widget.onTap();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return _ButtonSemantics(
      onTap: _tap,
      label: widget.label,
      textDirection: Directionality.of(context),
      child: FocusableActionDetector(
        focusNode: _focusNode,
        actions: _actions,
        mouseCursor: SystemMouseCursors.click,
        onFocusChange: (_) => updateKeepAlive(),
        onShowFocusHighlight: (isShown) =>
            setState(() => _showsFocus = isShown),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: _tap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: CardButton.minHeight),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    border: _showsFocus ? widget.focusBorder : null,
                  ),
                  child: widget.child,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Leaves a key alone that was meant for something inside the button, like a text field.
class _ButtonAction<T extends Intent> extends CallbackAction<T> {
  _ButtonAction(this._focusNode, VoidCallback onTap)
    : super(onInvoke: (_) => onTap());

  final FocusNode _focusNode;

  @override
  bool isEnabled(T intent) => _focusNode.hasPrimaryFocus;
}

/// A button for screen readers.
///
/// Texts in the child become its name. But a part of the child that is separate for screen
/// readers, like a card of Material, keeps its texts to itself. Then the button is called
/// [label].
class _ButtonSemantics extends SingleChildRenderObjectWidget {
  const _ButtonSemantics({
    required this.onTap,
    required this.label,
    required this.textDirection,
    required super.child,
  });

  final VoidCallback onTap;
  final String label;
  final TextDirection textDirection;

  @override
  _RenderButtonSemantics createRenderObject(BuildContext context) =>
      _RenderButtonSemantics(onTap, label, textDirection);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderButtonSemantics renderObject,
  ) => renderObject.update(onTap, label, textDirection);
}

class _RenderButtonSemantics extends RenderProxyBox {
  _RenderButtonSemantics(this._onTap, this._label, this._textDirection);

  VoidCallback _onTap;
  String _label;
  TextDirection _textDirection;

  void update(VoidCallback onTap, String label, TextDirection textDirection) {
    if (onTap == _onTap && label == _label && textDirection == _textDirection) {
      return;
    }
    _onTap = onTap;
    _label = label;
    _textDirection = textDirection;
    markNeedsSemanticsUpdate();
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..isSemanticBoundary = true
      ..isButton = true
      ..isEnabled = true
      ..textDirection = _textDirection
      ..onTap = _onTap;
  }

  @override
  void assembleSemanticsNode(
    SemanticsNode node,
    SemanticsConfiguration config,
    Iterable<SemanticsNode> children,
  ) {
    // By now it has the texts of the child. A copy, because Flutter keeps the original.
    super.assembleSemanticsNode(
      node,
      config.label.isEmpty ? (config.copy()..label = _label) : config,
      children,
    );
  }
}
