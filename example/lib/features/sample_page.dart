import 'dart:math' as math;

import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../shared/app_page.dart';
import '../shared/pictures.dart';

/// The tabs that a [SamplePage] stands in for.
enum SampleTab {
  dashboard,
  catalog,
  orders,
  settings;

  String nameIn(AppStrings strings) => switch (this) {
    dashboard => strings.dashboard,
    catalog => strings.catalog,
    orders => strings.orders,
    settings => strings.settings,
  };
}

/// A page with a form and a few cards. It shows that the shell keeps everything: what was
/// typed, the place in the page, and the pages on top of it.
class SamplePage extends StatelessWidget {
  const SamplePage({super.key, required this.tab});

  final SampleTab tab;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return AppPage(
      title: tab.nameIn(strings),
      children: [
        const _Picture(),
        Text(strings.sampleIntro),
        const _Form(),
        _Heading(strings.cardsTitle),
        const _Cards(),
      ],
    );
  }
}

class _Picture extends StatelessWidget {
  const _Picture();

  @override
  Widget build(BuildContext context) {
    if (context.responsiveData.screenType == ScreenType.watch) {
      return const SizedBox.shrink();
    }
    // Only for the eye, so a screen reader leaves it out.
    return ExcludeSemantics(
      child: ResponsiveImage(
        mobile: Pictures.dunes,
        tablet: Pictures.dunesWide,
        width: double.infinity,
        height: context.valueByScreen(
          mobile: context.s(150),
          tablet: context.s(180),
          desktop: context.s(220),
        ),
        fit: BoxFit.cover,
        autoOptimize: true,
        borderRadius: context.br(12),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(text, style: Theme.of(context).textTheme.titleLarge),
  );
}

class _Form extends StatefulWidget {
  const _Form();

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  bool _wantsNews = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return ResponsiveConstraints(
      mobile: const BoxConstraints(),
      desktop: const BoxConstraints(maxWidth: 480),
      alignment: AlignmentDirectional.topStart,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.spacing(Spacing.sm),
        children: [
          _Heading(strings.formTitle),
          TextField(
            decoration: InputDecoration(labelText: strings.nameLabel),
            textInputAction: TextInputAction.next,
          ),
          TextField(
            decoration: InputDecoration(labelText: strings.noteLabel),
            minLines: 2,
            maxLines: 4,
          ),
          SwitchListTile(
            title: Text(strings.newsletter),
            contentPadding: EdgeInsets.zero,
            value: _wantsNews,
            onChanged: (value) => setState(() => _wantsNews = value),
          ),
        ],
      ),
    );
  }
}

class _Cards extends StatelessWidget {
  const _Cards();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium!;
    final line = MediaQuery.textScalerOf(context).scale(style.fontSize!) * 1.5;
    return ResponsiveGrid(
      minItemWidth: 150,
      mainAxisExtent: math.max(56, line + context.s(24)),
      spacing: 12,
      runSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 8,
      itemBuilder: (context, index) => _Card(number: index + 1, style: style),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.number, required this.style});

  final int number;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Card.filled(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => _CardPage(number: number),
          ),
        ),
        child: Center(
          child: Padding(
            padding: context.insetsH(Spacing.sm),
            child: ResponsiveText(
              strings.card(number),
              style: style,
              autoResize: true,
              minFontSize: 8,
              maxLines: 1,
            ),
          ),
        ),
      ),
    );
  }
}

/// A page on top of the first one of its tab.
class _CardPage extends StatelessWidget {
  const _CardPage({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return AppPage(
      title: strings.card(number),
      children: [
        Text(strings.cardIntro),
        TextField(
          decoration: InputDecoration(labelText: strings.noteLabel),
          minLines: 3,
          maxLines: 6,
        ),
      ],
    );
  }
}
