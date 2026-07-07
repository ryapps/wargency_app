import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:wargency_app/core/utils/cloudinary_constants.dart';

/// Service for optimizing images before upload
///
/// Handles:
/// - Compressing images to target size (2MB)
/// - Maintaining image quality
/// - Format detection and optimization
/// - Progress tracking
class ImageCompressionService {
  static final ImageCompressionService _instance =
      ImageCompressionService._internal();

  ImageCompressionService._internal();

  /// Get singleton instance
  factory ImageCompressionService() {
    return _instance;
  }

  /// Compress a single image file
  ///
  /// Reduces file size to target 2MB while maintaining acceptable quality
  ///
  /// Process:
  /// 1. Get original file size
  /// 2. Estimate quality needed to reach target size
  /// 3. Compress with estimated quality
  /// 4. If still over target, reduce quality and retry (max 3 attempts)
  ///
  /// Returns: Compressed file. If already under 2MB, returns original
  Future<File> compressImage(
    File imageFile, {
    int targetSizeMB = 2,
    int maxAttempts = 3,
  }) async {
    try {
      final originalSizeBytes = imageFile.lengthSync();
      final originalSizeMB = originalSizeBytes / (1024 * 1024);

      // If already under target size, return original
      if (originalSizeMB <= targetSizeMB) {
        return imageFile;
      }

      // Calculate target bytes
      final targetBytes = targetSizeMB * 1024 * 1024;

      // Estimate initial quality (higher for larger target sizes)
      int estimatedQuality = ((targetBytes / originalSizeBytes) * 100).toInt();
      estimatedQuality = (estimatedQuality * 0.85)
          .toInt(); // Apply safety factor
      estimatedQuality = estimatedQuality.clamp(
        30,
        95,
      ); // Clamp between 30 and 95

      return await _compressWithQuality(
        imageFile,
        targetBytes,
        estimatedQuality,
        maxAttempts,
      );
    } catch (e) {
      // If compression fails, return original file
      return imageFile;
    }
  }

  /// Compress image with specific quality level
  ///
  /// Attempts to reduce file size through quality reduction
  /// Retries with lower quality if necessary
  Future<File> _compressWithQuality(
    File imageFile,
    int targetBytes,
    int initialQuality,
    int maxAttempts,
  ) async {
    int quality = initialQuality;
    int attempts = 0;

    while (attempts < maxAttempts && quality >= 30) {
      try {
        final compressedFile = await FlutterImageCompress.compressAndGetFile(
          imageFile.absolute.path,
          _generateCompressedPath(imageFile),
          quality: quality,
          minHeight: 1024,
          minWidth: 1024,
          format: CompressFormat.jpeg, // JPEG provides best compression
        );

        if (compressedFile != null) {
          final compressedSize = await compressedFile.length();

          if (compressedSize <= targetBytes) {
            return File(compressedFile.path);
          }

          quality = (quality * 0.8).toInt();
          attempts++;
          continue;
        }
      } catch (e) {
        // Continue with lower quality on error
        quality = (quality * 0.8).toInt();
        attempts++;
        continue;
      }
    }

    final XFile? compressedFile = await FlutterImageCompress.compressAndGetFile(
      imageFile.path,
      _generateCompressedPath(imageFile),
      quality: quality,
      minHeight: 1024,
      minWidth: 1024,
      format: CompressFormat.jpeg,
    );

    if (compressedFile != null) {
      return File(compressedFile.path);
    }

    // Jika kompresi gagal, kembalikan file asli
    return imageFile;
  }

  /// Compress multiple images in batch
  ///
  /// Processes images sequentially with progress tracking
  ///
  /// Returns: List of compressed files in same order as input
  Future<List<File>> compressImageBatch(
    List<File> imageFiles, {
    Function(int, int)? onProgress,
    int targetSizeMB = 2,
  }) async {
    final compressedFiles = <File>[];

    for (int i = 0; i < imageFiles.length; i++) {
      final compressed = await compressImage(
        imageFiles[i],
        targetSizeMB: targetSizeMB,
      );
      compressedFiles.add(compressed);

      // Call progress callback
      onProgress?.call(i + 1, imageFiles.length);
    }

    return compressedFiles;
  }

  /// Get image dimensions without loading full image
  ///
  /// Useful for aspect ratio calculations
  Future<ImageDimensions?> getImageDimensions(File imageFile) async {
    try {
      final bytes = imageFile.readAsBytesSync();

      // Read first few KB to get image info
      // This is a simplified approach; for production, consider using image_size_getter
      final data = bytes.sublist(0, bytes.length > 1000 ? 1000 : bytes.length);

      // JPEG SOF marker for size detection
      final jpegSizeInfo = _extractJpegDimensions(data);
      if (jpegSizeInfo != null) {
        return jpegSizeInfo;
      }

      // Fallback: use image package for more robust detection
      // For now, return null to let caller handle
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Extract dimensions from JPEG header
  ImageDimensions? _extractJpegDimensions(Uint8List data) {
    try {
      // Look for JPEG SOF (Start of Frame) marker
      // Format: FF C0 (or C1-C3, C5, etc.) XX XX HH WW
      int i = 2; // Skip JPEG SOI marker (FF D8)

      while (i < data.length - 8) {
        if (data[i] == 0xFF) {
          int marker = data[i + 1];

          // SOF markers are C0-C3, C5-C7, C9-CB, CD-CF
          if ((marker >= 0xC0 && marker <= 0xC3) ||
              (marker >= 0xC5 && marker <= 0xC7) ||
              (marker >= 0xC9 && marker <= 0xCB) ||
              (marker >= 0xCD && marker <= 0xCF)) {
            // Found SOF marker
            // Height is at offset +5, width at offset +7
            int height = (data[i + 5] << 8) | data[i + 6];
            int width = (data[i + 7] << 8) | data[i + 8];
            return ImageDimensions(width: width, height: height);
          }

          i += 2;
        } else {
          i++;
        }
      }
    } catch (e) {
      // Failed to extract dimensions
    }
    return null;
  }

  /// Generate path for compressed image
  ///
  /// Creates temporary file in app cache directory
  String _generateCompressedPath(File imageFile) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final dir = Directory.systemTemp;
    return '${dir.path}/compressed_${timestamp}_${imageFile.path.split('/').last}';
  }

  /// Clean up temporary compressed files
  ///
  /// Should be called after upload to free space
  Future<void> cleanupCompressedFiles(List<File> compressedFiles) async {
    for (final file in compressedFiles) {
      try {
        if (await file.exists()) {
          await file.delete();
        }
      } catch (e) {
        // Silently ignore cleanup errors
      }
    }
  }

  /// Calculate optimal quality based on file size ratio
  ///
  /// Used to estimate quality setting for first compression attempt
  static int calculateOptimalQuality(int currentSize, int targetSize) {
    if (targetSize >= currentSize) {
      return 95; // Don't need compression
    }

    // Linear estimation: if file is 2x target size, use 50% quality
    final ratio = targetSize / currentSize;
    final baseQuality = (ratio * 100).toInt();

    // Apply safety factor (85% of calculated quality)
    final adjustedQuality = (baseQuality * 0.85).toInt();

    // Clamp between minimum and maximum
    return adjustedQuality.clamp(30, 95);
  }

  /// Get file size in human-readable format
  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(2)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  /// Validate if image meets size requirements
  static Map<String, dynamic> validateImageSize(
    int sizeInBytes, {
    int maxSizeMB = CloudinaryConstants.maxPhotoSizeMB,
    int targetSizeMB = CloudinaryConstants.targetPhotoSizeMB,
  }) {
    final sizeMB = sizeInBytes / (1024 * 1024);

    return {
      'isValid': sizeMB <= maxSizeMB,
      'needsCompression': sizeMB > targetSizeMB,
      'sizeMB': sizeMB,
      'maxSizeMB': maxSizeMB,
      'targetSizeMB': targetSizeMB,
      'formattedSize': formatFileSize(sizeInBytes),
    };
  }
}

/// Image dimensions (width and height in pixels)
class ImageDimensions {
  final int width;
  final int height;

  ImageDimensions({required this.width, required this.height});

  /// Calculate aspect ratio (width / height)
  double get aspectRatio => width / height;

  /// Get human-readable dimensions string
  @override
  String toString() => '${width}x$height';
}
