import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class PhotoService {
  PhotoService._();
  static final PhotoService instance = PhotoService._();
  final ImagePicker _picker = ImagePicker();

  Future<String?> captureAndSave() async {
    final image = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 82,
      maxWidth: 1600,
    );
    if (image == null) return null;

    final root = await getApplicationDocumentsDirectory();
    final directory = Directory(p.join(root.path, 'attendance_photos'));
    if (!await directory.exists()) await directory.create(recursive: true);
    final filename = 'punch_${DateTime.now().microsecondsSinceEpoch}.jpg';
    final saved = await File(image.path).copy(p.join(directory.path, filename));
    return saved.path;
  }
}
