// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:equatable/equatable.dart';
import 'package:foundation/foundation.dart';

class DownloaderMetadata extends Equatable {
  const DownloaderMetadata({
    required this.thumbnailUrl,
    required this.fileSize,
    required this.siteUrl,
    required this.group,
    this.profileIconUrl,
    this.isVideo = false,
    this.destinationExisted = false,
    this.sidecarId,
    this.mediaHostOverridden = false,
  });

  factory DownloaderMetadata.fromJson(Map<String, dynamic> json) {
    return DownloaderMetadata(
      thumbnailUrl: json['thumbnailUrl'],
      fileSize: json['fileSize'],
      siteUrl: json['siteUrl'],
      group: json['group'],
      profileIconUrl: json['profileIconUrl'],
      destinationExisted: json['destinationExisted'] == true,
      isVideo: json['isVideo'] ?? false,
      sidecarId: json['sidecarId'] as String?,
      mediaHostOverridden: json['mediaHostOverridden'] as bool? ?? false,
    );
  }

  factory DownloaderMetadata.fromJsonString(String jsonString) {
    return tryDecodeJson(jsonString).fold(
      (l) => DownloaderMetadata.empty,
      (r) => DownloaderMetadata.fromJson(r),
    );
  }

  final String? thumbnailUrl;
  final int? fileSize;
  final String? siteUrl;
  final String? group;
  final String? profileIconUrl;
  final bool isVideo;
  final bool destinationExisted;
  final String? sidecarId;
  final bool mediaHostOverridden;

  static const empty = DownloaderMetadata(
    thumbnailUrl: null,
    fileSize: null,
    siteUrl: null,
    group: null,
  );

  Map<String, dynamic> toJson() {
    return {
      'thumbnailUrl': thumbnailUrl,
      'fileSize': fileSize,
      'siteUrl': siteUrl,
      'group': group,
      'profileIconUrl': profileIconUrl,
      'isVideo': isVideo,
      if (destinationExisted) 'destinationExisted': true,
      if (sidecarId != null) 'sidecarId': sidecarId,
      if (mediaHostOverridden) 'mediaHostOverridden': true,
    };
  }

  String toJsonString() {
    return jsonEncode(toJson());
  }

  @override
  List<Object?> get props => [
    thumbnailUrl,
    fileSize,
    siteUrl,
    group,
    profileIconUrl,
    isVideo,
    destinationExisted,
    sidecarId,
    mediaHostOverridden,
  ];
}
