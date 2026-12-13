import 'package:image_picker/image_picker.dart';

import '../errors/app_failure.dart';

/// Gallery / camera access. Returns local file paths.
class ImagePickerService {
  ImagePickerService([ImagePicker? picker]) : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  Future<List<String>> pickFromGallery({int limit = 6}) async {
    try {
      final files = await _picker.pickMultiImage(
          imageQuality: 75, maxWidth: 1600, limit: limit);
      return files.map((f) => f.path).toList();
    } catch (e) {
      throw AppFailure('ছবি নির্বাচন করা যায়নি। গ্যালারির অনুমতি দিন।', cause: e);
    }
  }

  Future<String?> pickOne({bool camera = false}) async {
    try {
      final f = await _picker.pickImage(
        source: camera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 1600,
      );
      return f?.path;
    } catch (e) {
      throw AppFailure(
          camera
              ? 'ক্যামেরা চালু করা যায়নি। ক্যামেরার অনুমতি দিন।'
              : 'ছবি নির্বাচন করা যায়নি।',
          cause: e);
    }
  }
}
