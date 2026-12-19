// Package imports:
import 'package:equatable/equatable.dart';

// Project imports:
import '../../../../foundation/utils/number_utils.dart';
import '../../urls/types.dart';

class DownloadFilenameTokenOptions extends Equatable {
  const DownloadFilenameTokenOptions({
    required this.media,
    required this.fallbackFilename,
    required this.format,
    this.metadata,
  });

  final ResolvedDownloadMedia media;
  String get downloadUrl => media.url;
  final String fallbackFilename;
  final String format;
  final Map<String, String>? metadata;

  @override
  List<Object?> get props => [media, fallbackFilename, format, metadata];
}

extension DownloadFilenameTokenOptionsX on DownloadFilenameTokenOptions {
  int? get index => metadata?['index'].toIntOrNull();
}
