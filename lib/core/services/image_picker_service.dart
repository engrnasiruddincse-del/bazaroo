import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
    // The plugin refuses a limit below two.
    if (limit < 2) {
      final one = await pickOne();
      return [?one];
    }
    try {
      final files = await _picker.pickMultiImage(
          imageQuality: 75, maxWidth: 1600, limit: limit);
      return [for (final f in files) await _keep(f.path)];
    } catch (e) {
      throw AppFailure('ছবি নির্বাচন করা যায়নি। গ্যালারির অনুমতি দিন।', cause: e);
    }
  }

  /// [front] opens the selfie camera.
  Future<String?> pickOne({bool camera = false, bool front = false}) async {
    try {
      final f = await _picker.pickImage(
        source: camera ? ImageSource.camera : ImageSource.gallery,
        preferredCameraDevice: front ? CameraDevice.front : CameraDevice.rear,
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

  /// Photos taken just before Android closed the app to free memory for the
  /// camera. Empty when nothing was lost.
  Future<List<String>> recoverLost() async {
    if (kIsWeb || !Platform.isAndroid) return const [];
    final lost = await _picker.retrieveLostData();
    return [for (final f in lost.files ?? const <XFile>[]) await _keep(f.path)];
  }

  /// Removes every photo this app has saved.
  static Future<void> deleteAll() async {
    try {
      final dir = Directory(
          '${(await getApplicationDocumentsDirectory()).path}/photos');
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {
      // Nothing saved, or no storage on this platform.
    }
  }
}

final imagePickerServiceProvider =
    Provider<ImagePickerService>((ref) => ImagePickerService());
