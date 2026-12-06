import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

import 'semantic_tokens.dart';

/// Named text roles for Kurumi components.
///
/// Roles without a color inherit it from the surrounding widget (a button's
/// foreground, a chip's label color), so they work on any surface. Font family
/// comes from the app's theme; only [code] picks its own.
@immutable
class KurumiTextStyles with Equatable {
  const KurumiTextStyles({
    required this.pageTitle,
    required this.title,
    required this.sectionTitle,
    required this.groupLabel,
    required this.body,
    required this.bodyReading,
    required this.bodySmall,
    required this.secondary,
    required this.label,
    required this.caption,
    required this.counter,
    required this.code,
  });

  factory KurumiTextStyles.fromColors(KurumiSemanticColors colors) =>
      KurumiTextStyles(
        pageTitle: _style(22, 28, FontWeight.w700),
        title: _style(20, 26, FontWeight.w700),
        sectionTitle: _style(18, 24, FontWeight.w600),
        groupLabel: _style(
          13,
          18,
          FontWeight.w600,
          color: colors.contentSecondary,
          letterSpacing: 0.6,
        ),
        body: _style(16, 22, FontWeight.w400),
        bodyReading: _style(16, 24, FontWeight.w400),
        bodySmall: _style(14, 20, FontWeight.w400),
        secondary: _style(
          14,
          20,
          FontWeight.w400,
          color: colors.contentSecondary,
        ),
        label: _style(14, 20, FontWeight.w500),
        caption: _style(
          12,
          16,
          FontWeight.w400,
          color: colors.contentSecondary,
        ),
        counter: _style(
          12,
          16,
          FontWeight.w500,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        code: _style(13, 18, FontWeight.w400, fontFamily: 'monospace'),
      );

  static TextStyle _style(
    double size,
    double lineHeight,
    FontWeight weight, {
    Color? color,
    double? letterSpacing,
    String? fontFamily,
    List<FontFeature>? fontFeatures,
  }) => TextStyle(
    fontSize: size,
    height: lineHeight / size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
    fontFamily: fontFamily,
    fontFeatures: fontFeatures,
  );

  /// App bar titles, always left-aligned.
  final TextStyle pageTitle;

  /// Dialog and sheet titles, post title.
  final TextStyle title;

  /// Section headers inside a page; pair a count with [secondary].
  final TextStyle sectionTitle;

  /// Labels above groups of rows. Uppercase the text at the call site.
  final TextStyle groupLabel;

  /// Row titles and primary text.
  final TextStyle body;

  /// Long-form text: wiki, forum posts, comments, descriptions.
  final TextStyle bodyReading;

  /// Comments, descriptions, dialog body.
  final TextStyle bodySmall;

  /// Subtitles.
  final TextStyle secondary;

  /// Buttons, chips, tabs, menu items and trailing row values.
  final TextStyle label;

  /// Timestamps and metadata.
  final TextStyle caption;

  /// Counts and badges.
  final TextStyle counter;

  /// Queries, metatag syntax, file names.
  final TextStyle code;

  @override
  List<Object?> get props => [
    pageTitle,
    title,
    sectionTitle,
    groupLabel,
    body,
    bodyReading,
    bodySmall,
    secondary,
    label,
    caption,
    counter,
    code,
  ];
}
