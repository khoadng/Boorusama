// Package imports:
import 'package:equatable/equatable.dart';

// Project imports:
import '../boorus/booru/types.dart';
import '../posts/post/types.dart';

enum ContentHashAlgorithm {
  md5(32),
  sha256(64),
  sha512(128);

  const ContentHashAlgorithm(this.hexLength);

  final int hexLength;
}

/// A full digest reported by the source for the original media.
final class ContentHash extends Equatable {
  const ContentHash._(this.algorithm, this.value);

  final ContentHashAlgorithm algorithm;
  final String value;

  static final _hex = RegExp(r'^[0-9a-f]+$');

  static ContentHash? fromPost(Post post, BooruType type) {
    // The legacy md5 field also carries SHA digests and opaque media IDs.
    final value = post.md5.trim();
    final algorithm = switch (type) {
      BooruType.unknown || BooruType.nozomi => null,
      BooruType.philomena => ContentHashAlgorithm.sha512,
      BooruType.hydrus => ContentHashAlgorithm.sha256,
      BooruType.hybooru when value.length == 64 => ContentHashAlgorithm.sha256,
      _ => ContentHashAlgorithm.md5,
    };
    return algorithm == null ? null : tryParse(algorithm, value);
  }

  static ContentHash? tryParse(ContentHashAlgorithm algorithm, String value) {
    if (value.length != algorithm.hexLength) return null;
    final normalized = value.toLowerCase();
    if (!_hex.hasMatch(normalized)) return null;
    return ContentHash._(algorithm, normalized);
  }

  static ContentHash? fromJson(Object? json) {
    if (json case {
      'algorithm': final String name,
      'value': final String value,
    }) {
      for (final algorithm in ContentHashAlgorithm.values) {
        if (algorithm.name == name) return tryParse(algorithm, value);
      }
    }
    return null;
  }

  Map<String, String> toJson() => {'algorithm': algorithm.name, 'value': value};

  @override
  List<Object> get props => [algorithm, value];
}
