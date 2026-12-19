// Package imports:
import 'package:equatable/equatable.dart';

// Project imports:
import '../../../downloads/sidecar/types.dart';

enum DownloadRecordStatus {
  pending,
  downloading,
  paused,
  completed,
  failed,
  cancelled;

  static DownloadRecordStatus fromString(String value) {
    return DownloadRecordStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => DownloadRecordStatus.pending,
    );
  }
}

class DownloadRecord extends Equatable {
  const DownloadRecord({
    required this.url,
    required this.sessionId,
    required this.status,
    required this.page,
    required this.pageIndex,
    required this.createdAt,
    required this.fileName,
    this.fileSize,
    this.extension,
    this.isVideo,
    this.error,
    this.downloadId,
    this.headers,
    this.thumbnailImageUrl,
    this.sourceUrl,
    this.sidecar,
  });

  final String url;
  final String sessionId;
  final DownloadRecordStatus status;
  final int page;
  final int pageIndex;
  final DateTime createdAt;
  final int? fileSize;
  final String fileName;
  final String? extension;
  final bool? isVideo;
  final String? error;
  final String? downloadId;
  final Map<String, String>? headers;
  final String? thumbnailImageUrl;
  final String? sourceUrl;
  final SidecarSnapshot? sidecar;

  DownloadRecord copyWith({
    String? url,
    String? sessionId,
    DownloadRecordStatus? status,
    int? page,
    int? pageIndex,
    DateTime? createdAt,
    int? fileSize,
    String? fileName,
    String? extension,
    bool? isVideo,
    String? error,
    String? downloadId,
    Map<String, String>? headers,
    String? thumbnailImageUrl,
    String? sourceUrl,
  }) {
    return DownloadRecord(
      url: url ?? this.url,
      sessionId: sessionId ?? this.sessionId,
      status: status ?? this.status,
      page: page ?? this.page,
      pageIndex: pageIndex ?? this.pageIndex,
      createdAt: createdAt ?? this.createdAt,
      fileSize: fileSize ?? this.fileSize,
      fileName: fileName ?? this.fileName,
      extension: extension ?? this.extension,
      isVideo: isVideo ?? this.isVideo,
      error: error ?? this.error,
      downloadId: downloadId ?? this.downloadId,
      headers: headers ?? this.headers,
      thumbnailImageUrl: thumbnailImageUrl ?? this.thumbnailImageUrl,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      sidecar: sidecar,
    );
  }

  @override
  List<Object?> get props => [
    url,
    sessionId,
    status,
    page,
    pageIndex,
    createdAt,
    fileSize,
    fileName,
    extension,
    isVideo,
    error,
    downloadId,
    headers,
    thumbnailImageUrl,
    sourceUrl,
    sidecar,
  ];

  @override
  String toString() => 'url: $url, status: $status';
}
