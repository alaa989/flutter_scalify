import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../playground_layout.dart';

/// A part of the inspector that can be folded away.
class InspectorSection extends StatelessWidget {
  const InspectorSection({
    super.key,
    required this.title,
    this.isOpenAtFirst = true,
    this.isOpenOnPhones = false,
    required this.children,
  });

  final String title;

  /// Whether it is open when the inspector is opened.
  final bool isOpenAtFirst;

  /// The same where the inspector has little room. With everything open, the list would be long
  /// there, and slow to open.
  final bool isOpenOnPhones;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    shape: const Border(),
    collapsedShape: const Border(),
    title: Text(title, style: Theme.of(context).textTheme.titleMedium),
    initiallyExpanded: PlaygroundLayout.isRoomy(MediaQuery.sizeOf(context))
        ? isOpenAtFirst
        : isOpenOnPhones,
    tilePadding: const EdgeInsets.symmetric(horizontal: 16),
    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
    children: children,
  );
}

/// A name with its value. The value goes to the next line if there is no room for both.
class ValueLine extends StatelessWidget {
  const ValueLine({super.key, required this.name, required this.value});

  final String name;

  /// Numbers and names from the code, which are read from left to right in every language.
  final String value;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Text(name, style: styles.bodyMedium),
            Text(
              value,
              style: styles.bodyMedium!.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A slider with a name, its value, and buttons for one step in each direction.
class ValueSlider extends StatelessWidget {
  const ValueSlider({
    super.key,
    required this.name,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    this.unit = '',
    required this.onChanged,
  });

  final String name;
  final double value;
  final double min;
  final double max;
  final double step;

  /// Comes directly after the number.
  final String unit;

  final ValueChanged<double> onChanged;

  /// Without the tiny rests that adding up steps leaves, and without zeros at the end.
  static double _rounded(double value) => (value * 1000).round() / 1000;

  String _text(double value) {
    final number = _rounded(value);
    final digits = number == number.roundToDouble()
        ? number.round().toString()
        : number.toString();
    return AppStrings.leftToRight('$digits$unit');
  }

  /// The next value on the grid of steps, in the [direction] 1 or −1.
  double _next(int direction) {
    final steps = (value - min) / step;
    final next = direction > 0
        ? (steps + 1e-6).floor() + 1
        : (steps - 1e-6).ceil() - 1;
    return _rounded((min + next * step).clamp(min, max));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    Widget button(IconData icon, String hint, int direction, bool isEnabled) =>
        IconButton(
          icon: Icon(icon),
          tooltip: hint,
          onPressed: isEnabled ? () => onChanged(_next(direction)) : null,
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: ValueLine(name: name, value: _text(value)),
        ),
        Row(
          children: [
            button(Icons.remove, strings.less(name), -1, value > min),
            Expanded(
              child: MergeSemantics(
                child: Semantics(
                  label: name,
                  child: Slider(
                    value: value.clamp(min, max),
                    min: min,
                    max: max,
                    divisions: ((max - min) / step).round(),
                    semanticFormatterCallback: _text,
                    onChanged: (value) => onChanged(_rounded(value)),
                  ),
                ),
              ),
            ),
            button(Icons.add, strings.more(name), 1, value < max),
          ],
        ),
      ],
    );
  }
}

/// A few choices side by side, one of which is selected.
class Choices<T> extends StatelessWidget {
  const Choices({
    super.key,
    this.name,
    required this.choices,
    required this.selected,
    required this.onSelected,
  });

  /// What is chosen here. Null if the title of the section says it already.
  final String? name;

  final Map<T, String> choices;
  final T? selected;
  final ValueChanged<T> onSelected;

  /// What a chip has at most beside its label: its padding, that of the label, and its border.
  static const double _chipPadding = 36;

  @override
  Widget build(BuildContext context) {
    final name = this.name;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (name != null)
            Text(name, style: Theme.of(context).textTheme.bodyMedium),
          LayoutBuilder(
            builder: (context, space) => Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final MapEntry(key: value, value: text) in choices.entries)
                  ChoiceChip(
                    // By itself, a chip cuts off what doesn't fit into one line. It also measures
                    // the lines before it takes off its padding, so the label has to know that.
                    label: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: math.max(0, space.maxWidth - _chipPadding),
                      ),
                      child: Text(text, softWrap: true, maxLines: 9),
                    ),
                    selected: value == selected,
                    // It would make the chip wider and move all others.
                    showCheckmark: false,
                    onSelected: (_) => onSelected(value),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A switch with a name and a hint.
class SwitchLine extends StatelessWidget {
  const SwitchLine({
    super.key,
    required this.name,
    this.hint,
    required this.value,
    required this.onChanged,
  });

  final String name;
  final String? hint;
  final bool value;

  /// Null while the switch has no effect.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    title: Text(name, style: Theme.of(context).textTheme.bodyMedium),
    subtitle: hint == null
        ? null
        : Text(hint!, style: Theme.of(context).textTheme.bodySmall),
    contentPadding: EdgeInsets.zero,
    value: value,
    onChanged: onChanged,
  );
}
