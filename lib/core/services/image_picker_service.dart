import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../errors/app_failure.dart';

/// Gallery / camera access. Returns local file paths.
class ImagePickerService {
  ImagePickerService([ImagePicker? picker]) : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  /// Picked files land in the cache, which Android may clear at any time.
  /// Copy them to app storage so saved posts and messages keep their photos.
  Future<String> _keep(String path) async {
    final dir = Directory(
        '${(await getApplicationDocumentsDirectory()).path}/photos');
    await dir.create(recursive: true);
    final name = path.split('/').last;
    final copy = await File(path)
        .copy('${dir.path}/${DateTime.now().microsecondsSinceEpoch}_$name');
    return copy.path;
  }

  Future<List<String>> pickFromGallery({int limit = 6}) async {
    try {
      final files = await _picker.pickMultiImage(
          imageQuality: 75, maxWidth: 1600, limit: limit);
      return [for (final f in files) await _keep(f.path)];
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
      return f == null ? null : await _keep(f.path);
    } catch (e) {
      throw AppFailure(
          camera
              ? 'ক্যামেরা চালু করা যায়নি। ক্যামেরার অনুমতি দিন।'
              : 'ছবি নির্বাচন করা যায়নি।',
          cause: e);
    }
  }
}
