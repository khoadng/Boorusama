// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rich_text_controller/rich_text_controller.dart';

// Project imports:
import '../../../core/configs/config/types.dart';
import '../../../core/search/syntax/providers.dart';
import '../../../core/search/syntax/types.dart';
import '../../../core/tags/metatag/types.dart';
import '../tags/providers.dart';
import 'parser.dart';
import 'styler.dart';
import 'tokens.dart';

final gelbooruGrammarProvider = Provider<BooruGrammar<GelbooruTokenData>>((
  ref,
) {
  return BooruGrammar<GelbooruTokenData>(
    parser: GelbooruParser(),
    styler: GelbooruStyler(),
  );
});

final gelbooruQueryMatcherProvider =
    Provider.family<TextMatcher, BooruConfigAuth>(
      (ref, config) => BooruQueryMatcher(
        grammar: ref.watch(gelbooruGrammarProvider),
        style: ref.watch(defaultQueryHighlightStyleProvider),
        metatags: MetatagHighlighter(
          ref.watch(gelbooruMetatagRegexProvider(config)),
        ),
      ),
    );
