class UploadAuthorization {
  const UploadAuthorization({
    required this.uploadUrl,
    required this.publicId,
    required this.signature,
    required this.timestamp,
    required this.apiKey,
    required this.cloudName,
    required this.resourceType,
    required this.deliveryType,
    required this.folder,
    required this.maxFileSizeBytes,
  });

  final String uploadUrl;
  final String publicId;
  final String signature;
  final int timestamp;
  final String apiKey;
  final String cloudName;
  final String resourceType;
  final String deliveryType;
  final String folder;
  final int maxFileSizeBytes;

  factory UploadAuthorization.fromJson(Map<String, dynamic> json) =>
      UploadAuthorization(
        uploadUrl: json['upload_url'] as String,
        publicId: json['public_id'] as String,
        signature: json['signature'] as String,
        timestamp: (json['timestamp'] as num).toInt(),
        apiKey: json['api_key'] as String,
        cloudName: json['cloud_name'] as String,
        resourceType: json['resource_type'] as String,
        deliveryType: json['delivery_type'] as String,
        folder: json['folder'] as String,
        maxFileSizeBytes: (json['max_file_size_bytes'] as num).toInt(),
      );
}

class CompletedFile {
  const CompletedFile({
    required this.fileId,
    required this.purpose,
    required this.visibility,
  });

  final String fileId;
  final String purpose;
  final String visibility;

  factory CompletedFile.fromJson(Map<String, dynamic> json) => CompletedFile(
    fileId: json['file_id'].toString(),
    purpose: json['purpose'] as String,
    visibility: json['visibility'] as String,
  );
}
