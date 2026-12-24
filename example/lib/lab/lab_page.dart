import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../app/local_text.dart';
import '../app/strings.dart';
import '../shared/app_page.dart';
import '../shared/local_theme.dart';
import 'lab_feature.dart';
import 'pages/adaptive_page.dart';
import 'pages/box_page.dart';
import 'pages/constraints_page.dart';
import 'pages/container_page.dart';
import 'pages/corners_page.dart';
import 'pages/flex_page.dart';
import 'pages/gaps_page.dart';
import 'pages/grid_page.dart';
import 'pages/image_page.dart';
import 'pages/insets_page.dart';
import 'pages/limiter_page.dart';
import 'pages/navigation_page.dart';
import 'pages/orientation_page.dart';
import 'pages/overlay_page.dart';
import 'pages/padding_page.dart';
import 'pages/percent_page.dart';
import 'pages/section_page.dart';
import 'pages/sizes_page.dart';
import 'pages/slivers_page.dart';
import 'pages/spacing_page.dart';
import 'pages/table_page.dart';
import 'pages/text_page.dart';
import 'pages/theme_page.dart';
import 'pages/transition_page.dart';
import 'pages/values_page.dart';
import 'pages/visibility_page.dart';
import 'pages/watch_page.dart';
import 'pages/wrap_page.dart';

/// All features of the package, in four groups.
const labGroups = <(LocalText, List<LabFeature>)>[
  (
    LocalText(en: 'Sizes', ar: 'الأحجام'),
    [
      sizesFeature,
      percentFeature,
      paddingFeature,
      gapsFeature,
      cornersFeature,
      spacingFeature,
      themeFeature,
      watchFeature,
    ],
  ),
  (
    LocalText(en: 'Parts of a page', ar: 'أجزاء الصفحة'),
    [
      sectionFeature,
      limiterFeature,
      insetsFeature,
      containerFeature,
      adaptiveFeature,
      boxFeature,
    ],
  ),
  (
    LocalText(en: 'Layout by class', ar: 'التخطيط حسب الفئة'),
    [
      valuesFeature,
      gridFeature,
      flexFeature,
      wrapFeature,
      orientationFeature,
      visibilityFeature,
      constraintsFeature,
      navigationFeature,
      transitionFeature,
    ],
  ),
  (
    LocalText(en: 'Content and tools', ar: 'المحتوى والأدوات'),
    [textFeature, imageFeature, tableFeature, sliversFeature, overlayFeature],
  ),
];

/// The way to the pages about single features.
class LabPage extends StatelessWidget {
  const LabPage({super.key});

  @override
  Widget build(BuildContext context) => AppPage.filled(
    title: AppStrings.of(context).lab,
    child: Builder(
      builder: (context) {
        final strings = AppStrings.of(context);
        final styles = Theme.of(context).textTheme;
        final padding = AppPage.paddingOf(context);
        final besides = padding.copyWith(bottom: 0);
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: besides,
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [WatchTitle(strings.lab), Text(strings.labIntro)],
                ),
              ),
            ),
            for (final (name, features) in labGroups) ...[
              SliverPadding(
                padding: besides,
                sliver: SliverToBoxAdapter(child: Heading(name.of(context))),
              ),
              ResponsiveGrid(
                useSliver: true,
                minItemWidth: 230,
                mainAxisExtent:
                    context.s(20) +
                    heightOfLines(context, styles.titleSmall!) +
                    heightOfLines(context, styles.bodySmall!, 2),
                spacing: 12,
                runSpacing: 12,
                padding: padding.copyWith(top: context.spacing(Spacing.sm)),
                itemCount: features.length,
                itemBuilder: (context, index) => _Entry(features[index]),
              ),
            ],
          ],
        );
      },
    ),
  );
}

/// Leads to the page of a feature.
class _Entry extends StatelessWidget {
  const _Entry(this.feature);

  final LabFeature feature;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final styles = theme.textTheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Card.filled(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (context) => feature.page)),
            child: Padding(
              padding: context.p(10),
              child: Row(
                spacing: context.s(12),
                children: [
                  Icon(
                    feature.icon,
                    size: context.iz(24),
                    color: theme.colorScheme.primary,
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ResponsiveText(
                          feature.title.of(context),
                          style: styles.titleSmall,
                          autoResize: true,
                          maxLines: 1,
                        ),
                        Flexible(
                          child: ResponsiveText(
                            feature.allNames,
                            style: styles.bodySmall!.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
