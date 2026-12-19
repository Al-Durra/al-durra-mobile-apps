import 'dart:io';

import 'package:dio/dio.dart';

import 'network_request.dart';

extension NetworkRequestExtension on NetworkRequest {
  bool get _canBeConvertedToFormData => hasBody() && body != null && body!.entries.isNotEmpty;

  bool hasBody() =>
      method == RequestMethod.post ||
      method == RequestMethod.put ||
      method == RequestMethod.patch ||
      method == RequestMethod.delete;

  String asString() => method.name.toUpperCase();

  /// Any `File` / `List<File>` in the body flips the request to multipart (technique §5.3).
  Future<void> prepareRequestData() async {
    if (!_canBeConvertedToFormData) return;
    final entries = body!.entries.toList();
    for (final entry in entries) {
      final value = entry.value;
      if (value is File) {
        isFormData = true;
        body![entry.key] = value.toMultiPart();
      } else if (value is List<File>) {
        isFormData = true;
        body![entry.key] = value.toMultiPart();
      }
    }
  }
}

extension MultiPartFileConverter on File {
  MultipartFile toMultiPart() => MultipartFile.fromFileSync(path, contentType: getTypeOfFile());
}

extension MultiPartFileListConverter on List<File> {
  List<MultipartFile> toMultiPart() => [for (final f in this) f.toMultiPart()];
}

extension MediaTypeHelper on File {
  DioMediaType getTypeOfFile() {
    switch (path.split('.').last.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return DioMediaType('image', 'jpeg');
      case 'png':
        return DioMediaType('image', 'png');
      case 'gif':
        return DioMediaType('image', 'gif');
      case 'webp':
        return DioMediaType('image', 'webp');
      case 'heic':
        return DioMediaType('image', 'heic');
      case 'pdf':
        return DioMediaType('application', 'pdf');
      default:
        return DioMediaType('application', 'octet-stream');
    }
  }
}
