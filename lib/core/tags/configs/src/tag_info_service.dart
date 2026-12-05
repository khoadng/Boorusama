// Dart imports:
import 'dart:convert';

// Flutter imports:
import 'package:flutter/services.dart';

// Project imports:
import 'tag_info.dart';

const _assetUrl = 'assets/tagdef.json';

class TagInfoService {
  const TagInfoService({
    required this.defaultBlacklistedTags,
    required this.r18Tags,
  });

  static Future<TagInfoService> create() async {
    try {
      final data = await rootBundle.loadString(_assetUrl);
      final Map<String, dynamic> json = jsonDecode(data);
      final defaultBlacklistedTags = json['default_blacklisted_tags'];
      final r18Tags = <String>{...json['r18_tags']};

      return TagInfoService(
        defaultBlacklistedTags: {...defaultBlacklistedTags},
        r18Tags: r18Tags,
      );
    } catch (e) {
      return const TagInfoService(
        defaultBlacklistedTags: {},
        r18Tags: {},
      );
    }
  }

  final Set<String> defaultBlacklistedTags;
  final Set<String> r18Tags;

  TagInfo getInfo() {
    return TagInfo(
      defaultBlacklistedTags: defaultBlacklistedTags,
      r18Tags: r18Tags,
    );
  }
}
