
import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  static const String _cloudName = 've3nnlyy';

  // Existing preset for profile and other images.
  static const String _imageUploadPreset = 'devhub_unsigned';

  // Separate unsigned preset for project ZIP files.
  static const String _projectUploadPreset =
      'devhub_projects_unsigned';

  static const int _maxImageBytes = 8 * 1024 * 1024;
  static const int _maxProjectZipBytes = 20 * 1024 * 1024;

  Future<String> uploadImage(
    XFile image, {
    String? folder,
  }) async {
    final bytes = await image.readAsBytes();

    if (bytes.length > _maxImageBytes) {
      throw Exception('Image must be smaller than 8 MB.');
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri);
    request.fields['upload_preset'] = _imageUploadPreset;

    if (folder != null && folder.isNotEmpty) {
      request.fields['folder'] = folder;
    }

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: image.name,
      ),
    );

    final data = await _sendUpload(request);

    final url = data['secure_url'];

    if (url is! String || url.isEmpty) {
      throw Exception('Cloudinary did not return an image URL.');
    }

    return url;
  }

  Future<String> uploadProjectZip(
    PlatformFile file,
  ) async {
    final extension = file.extension?.toLowerCase();

    if (extension != 'zip') {
      throw Exception('Only ZIP project files are allowed.');
    }

    if (file.size <= 0) {
      throw Exception('The selected ZIP file is empty.');
    }

    if (file.size > _maxProjectZipBytes) {
      throw Exception('ZIP files must be smaller than 20 MB.');
    }

    final bytes = file.bytes;

    if (bytes == null || bytes.isEmpty) {
      throw Exception(
        'Could not read the ZIP file. Please select it again.',
      );
    }

    // Basic ZIP signature validation.
    // Standard ZIP files normally start with PK.
    if (bytes.length < 4 ||
        bytes[0] != 0x50 ||
        bytes[1] != 0x4B) {
      throw Exception('The selected file is not a valid ZIP archive.');
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/raw/upload',
    );

    final request = http.MultipartRequest('POST', uri);

    request.fields['upload_preset'] = _projectUploadPreset;

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: file.name,
      ),
    );

    final data = await _sendUpload(request);

    final url = data['secure_url'];

    if (url is! String || url.isEmpty) {
      throw Exception('Cloudinary did not return a ZIP URL.');
    }

    return url;
  }

  Future<Map<String, dynamic>> _sendUpload(
    http.MultipartRequest request,
  ) async {
    final http.Response response;

    try {
      final streamed = await request.send().timeout(
        const Duration(seconds: 90),
      );

      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw Exception('Upload timed out. Check your connection.');
    }

    dynamic decoded;

    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception(
        'Unexpected Cloudinary response (${response.statusCode}).',
      );
    }

    final success =
        response.statusCode == 200 ||
        response.statusCode == 201;

    if (!success) {
      var message = 'Cloudinary upload failed.';

      if (decoded is Map) {
        final error = decoded['error'];

        if (error is Map && error['message'] is String) {
          message = error['message'] as String;
        }
      }

      throw Exception(message);
    }

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid Cloudinary response.');
    }

    return decoded;
  }
}
