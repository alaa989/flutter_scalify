import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../app/local_text.dart';
import '../app/strings.dart';
import '../shared/app_page.dart';
import '../shared/code_block.dart';
import '../shared/code_words.dart';
import '../shared/page_room.dart';
import 'lab_feature.dart';

/// The page of one feature: the thing itself with a value to change, what to look for, and the
/// code.
class LabFrame extends StatelessWidget {
  const LabFrame({
    super.key,
    required this.feature,
    required this.lookFor,
    required this.demo,
    this.controls = const [],
    required this.code,
  });

  final LabFeature feature;
  final LocalText lookFor;
  final Widget demo;

  /// What changes the [demo].
  final List<Widget> controls;

  /// The code that makes the [demo], with the values that it has now.
  final String code;

  @override
  Widget build(BuildContext context) => AppPage(
    title: feature.title.of(context),
    children: [
      Builder(
        builder: (context) {
          final space = context.spacing(Spacing.md);
          final isWide = PageRoom.of(context) == PageRoom.wide;
          Widget column(List<Widget> children) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: space,
            children: children,
          );
          final stage = Card.outlined(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Padding(padding: context.insets(Spacing.sm), child: demo),
          );
          final explanation = LookFor(feature: feature, text: lookFor);
          final codeBlock = CodeBlock(
            code,
            copyLabel: AppStrings.of(context).copyCode,
          );
          // The same row or column in every window, with the demo under the same key. So it keeps
          // its state when it gets something beside it.
          return Flex(
            direction: isWide ? Axis.horizontal : Axis.vertical,
            crossAxisAlignment: isWide
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.stretch,
            spacing: space,
            children: [
              if (!isWide) explanation,
              Flexible(
                key: const ValueKey('demo'),
                // In a column, 0 is as high as the content.
                flex: isWide ? 3 : 0,
                fit: isWide ? FlexFit.tight : FlexFit.loose,
                child: column([stage, ...controls]),
              ),
              if (isWide)
                Expanded(flex: 2, child: column([explanation, codeBlock]))
              else
                codeBlock,
            ],
          );
        },
      ),
    ],
  );
}

/// What a page of the lab is about, and what to look for.
class LookFor extends StatelessWidget {
  const LookFor({super.key, required this.feature, required this.text});

  final LabFeature feature;
  final LocalText text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.spacing(Spacing.xs),
      children: [
        Text(
          feature.allNames,
          style: theme.textTheme.labelLarge!.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        Semantics(
          header: true,
          child: Text(
            AppStrings.of(context).lookFor,
            style: theme.textTheme.titleMedium,
          ),
        ),
        CodeWords(text.of(context)),
      ],
    );
  }
}
