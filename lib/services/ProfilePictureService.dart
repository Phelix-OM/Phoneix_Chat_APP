import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';

class ProfilePictureService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ImagePicker _imagePicker = ImagePicker();

  Future<String> uploadProfilePicture(File imageFile) async {
    try {
      final userId = _auth.currentUser!.uid;
      final String fileName = 'profile_$userId.jpg';

      final Reference storageRef = _storage.ref().child(
        'profile_pictures/$fileName',
      );
      final UploadTask uploadTask = storageRef.putFile(
        imageFile,
        SettableMetadata(contentType: 'image/jpeg'),
      );

      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();

      // Update user profile in Firebase Auth
      await _auth.currentUser!.updatePhotoURL(downloadUrl);

      // Update user document in Firestore
      await _firestore.collection('users').doc(userId).update({
        'photoURL': downloadUrl,
        'updatedAt': Timestamp.now(),
      });

      return downloadUrl;
    } catch (e) {
      throw Exception('Failed to upload profile picture: $e');
    }
  }

  Future<File?> pickImageFromGallery() async {
    final XFile? image = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 800,
      maxHeight: 800,
    );

    return image != null ? File(image.path) : null;
  }

  Future<File?> takePhotoWithCamera() async {
    final XFile? image = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
      maxWidth: 800,
      maxHeight: 800,
    );

    return image != null ? File(image.path) : null;
  }

  Future<void> deleteProfilePicture() async {
    try {
      final userId = _auth.currentUser!.uid;
      final String fileName = 'profile_$userId.jpg';

      // Delete from storage
      await _storage.ref().child('profile_pictures/$fileName').delete();

      // Update user profile
      await _auth.currentUser!.updatePhotoURL(null);

      // Update Firestore
      await _firestore.collection('users').doc(userId).update({
        'photoURL': null,
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Failed to delete profile picture: $e');
    }
  }
}
