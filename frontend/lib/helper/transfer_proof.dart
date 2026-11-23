import 'dart:typed_data';
import '../auth/auth_repository.dart';

const maximumProofBytes = 5 * 1024 * 1024;

void validateTransferProof(String filename, Uint8List bytes) {
  if (bytes.length > maximumProofBytes) {
    throw const AuthFailure(
        'Ukuran bukti melebihi 5 MB. Pilih gambar yang lebih kecil.');
  }
  final extension = filename.split('.').last.toLowerCase();
  final png = bytes.length >= 8 &&
      List.generate(8, (i) => bytes[i]).join(',') == '137,80,78,71,13,10,26,10';
  final jpeg = bytes.length >= 3 &&
      bytes[0] == 255 &&
      bytes[1] == 216 &&
      bytes[2] == 255;
  if (!((extension == 'png' && png) ||
      (['jpg', 'jpeg'].contains(extension) && jpeg))) {
    throw const AuthFailure(
        'Tipe bukti harus JPG atau PNG. Pilih file gambar yang sesuai.');
  }
}
