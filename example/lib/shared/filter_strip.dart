import 'package:material_ui/material_ui.dart';

/// Choices in one line, which can be moved sideways where they need more room. So they take the
/// same height from a list in every window and at every text size but the line itself.
class FilterStrip<T> extends StatelessWidget {
  const FilterStrip({
    super.key,
    required this.choices,
    required this.selected,
    required this.onSelected,
    this.padding = EdgeInsets.zero,
  });

  final Map<T, String> choices;
  final T selected;
  final ValueChanged<T> onSelected;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: padding,
    child: Row(
      spacing: 8,
      children: [
        for (final MapEntry(key: value, value: text) in choices.entries)
          ChoiceChip(
            label: Text(text),
            selected: value == selected,
            // It would make the chip wider and move all others.
            showCheckmark: false,
            onSelected: (_) => onSelected(value),
          ),
      ],
    ),
  );
}
