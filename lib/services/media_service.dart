
import 'package:image_picker/image_picker.dart';

import 'cloudinary_service.dart';
import 'firebase_service.dart';

class MediaService {
  final ImagePicker _picker;
  final CloudinaryService _cloudinary;

  MediaService({
    ImagePicker? picker,
    CloudinaryService? cloudinary,
  })  : _picker = picker ?? ImagePicker(),
        _cloudinary = cloudinary ?? CloudinaryService();

  Future<String?> pickAndUploadProfileImage() async {
    final user = FirebaseService().currentUser;

    if (user == null) {
      throw StateError('Sign in before uploading profile media.');
    }

    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
      maxWidth: 1200,
    );

    if (file == null) return null;

    return _cloudinary.uploadImage(
      file,
      folder: 'devhub/profiles/${user.uid}',
    );
  }
}
