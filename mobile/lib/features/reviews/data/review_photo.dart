import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

enum PhotoProblem { unsupported, tooLarge }

class PhotoException implements Exception {
  const PhotoException(this.problem);

  final PhotoProblem problem;
}

/// Yüklenmeye hazır fotoğraf. Sunucu yalnızca 5 MB'a kadar JPG ve PNG alır.
class ReviewPhoto {
  const ReviewPhoto._(this.bytes, this.subtype);

  /// Türü dosya adından değil içerikten okur; uygun değilse [PhotoException] atar.
  factory ReviewPhoto(Uint8List bytes) {
    final subtype = switch (bytes) {
      [0xFF, 0xD8, 0xFF, ...] => 'jpeg',
      [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, ...] => 'png',
      _ => throw const PhotoException(PhotoProblem.unsupported),
    };
    if (bytes.length > maxBytes) throw const PhotoException(PhotoProblem.tooLarge);
    return ReviewPhoto._(bytes, subtype);
  }

  static const maxBytes = 5 * 1024 * 1024;

  final Uint8List bytes;

  /// `image/` türünün alt türü.
  final String subtype;
}

abstract interface class PhotoPicker {
  /// Seçimden vazgeçilirse `null`.
  Future<Uint8List?> pick();
}

class GalleryPhotoPicker implements PhotoPicker {
  const GalleryPhotoPicker();

  @override
  Future<Uint8List?> pick() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
      // Konum gibi ek bilgiler istenmez, iOS'ta tüm galeriye izin gerekmez.
      requestFullMetadata: false,
    );
    return file?.readAsBytes();
  }
}

final photoPickerProvider = Provider<PhotoPicker>((ref) => const GalleryPhotoPicker());
