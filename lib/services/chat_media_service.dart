import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import 'cloudinary_service.dart';

class ChatMediaService {
  final FirebaseAuth auth;
  final ImagePicker picker;
  final CloudinaryService cloudinary;

  ChatMediaService({FirebaseAuth? auth, ImagePicker? picker, CloudinaryService? cloudinary})
      : auth = auth ?? FirebaseAuth.instance,
        picker = picker ?? ImagePicker(),
        cloudinary = cloudinary ?? CloudinaryService();

  Future<String?> pickAndUploadImage(String chatId) async {
    final user = auth.currentUser;
    if (user == null) throw StateError('Sign in first.');
    final image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (image == null) return null;
    return cloudinary.uploadImage(image, folder: 'devhub/chats/$chatId/${user.uid}');
  }

  Future<String?> pickAndUploadGroupImage(String chatId) async {
    if (auth.currentUser == null) throw StateError('Sign in first.');
    final image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (image == null) return null;
    return cloudinary.uploadImage(image, folder: 'devhub/groups/$chatId');
  }
}
