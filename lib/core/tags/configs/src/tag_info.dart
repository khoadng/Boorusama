class TagInfo {
  const TagInfo({
    required this.defaultBlacklistedTags,
    required this.r18Tags,
  });

  final Set<String> defaultBlacklistedTags;
  final Set<String> r18Tags;
}
