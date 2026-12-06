import 'package:flutter/widgets.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'icon.dart';

/// Third-party logos. Draw them with `KurumiIcon`. This is the only place
/// FontAwesome is used.
abstract final class KurumiBrandIcons {
  static const discord = _Brand(FontAwesomeIcons.discord);
  static const github = _Brand(FontAwesomeIcons.squareGithub);
  static const patreon = _Brand(FontAwesomeIcons.patreon);
}

/// Logos keep their own shape, so they ignore fill, weight and optical size.
final class _Brand extends KurumiIconGlyph {
  const _Brand(this.icon);

  final FaIconData icon;

  @override
  Widget build(BuildContext context, KurumiIconStyle style) => FaIcon(
    icon,
    size: style.size,
    color: style.color,
    semanticLabel: style.semanticLabel,
  );
}
