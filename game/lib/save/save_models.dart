class SaveFileSummary {
  const SaveFileSummary({
    required this.id,
    required this.createdAt,
    required this.fileSizeBytes,
  });

  final String id;
  final DateTime createdAt;
  final int fileSizeBytes;
}
