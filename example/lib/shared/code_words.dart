import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';

/// A sentence with names from the code in it, which stand between two backticks, as in "a wide
/// `Row`". They are bold, and keep their direction in an Arabic sentence.
class CodeWords extends StatelessWidget {
  const CodeWords(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        for (final (index, part) in text.split('`').indexed)
          if (index.isEven)
            TextSpan(text: part)
          else
            TextSpan(
              text: AppStrings.leftToRight(part),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
      ],
    ),
  );
}
