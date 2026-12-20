import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

class AppUpdateInfo {
  final String currentVersion;
  final String latestVersion;
  final String releaseNotes;
  final String apkDownloadUrl;
  final String apkFileName;

  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.releaseNotes,
    required this.apkDownloadUrl,
    required this.apkFileName,
  });
}

class AppUpdateService {
  AppUpdateService._();
  static final AppUpdateService instance = AppUpdateService._();

  static const String _latestReleaseUrl =
      'https://api.github.com/repos/Umam07/InfoLansia/releases/latest';

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(minutes: 3),
      headers: {
        'Accept': 'application/vnd.github+json',
      },
    ),
  );

  /// Mengecek apakah ada versi lebih baru di GitHub Releases yang memiliki aset .apk.
  Future<AppUpdateInfo?> checkForUpdate() async {
    final packageInfo = await PackageInfo.fromPlatform();
    final currentVersion = _normalizeVersion(packageInfo.version);

    final response = await _dio.get<Map<String, dynamic>>(_latestReleaseUrl);
    final data = response.data;
    if (data == null) return null;

    final rawTag = (data['tag_name'] ?? '').toString().trim();
    final latestVersion = _normalizeVersion(rawTag);
    if (latestVersion.isEmpty || !_isNewerVersion(latestVersion, currentVersion)) {
      return null;
    }

    final assets = data['assets'];
    if (assets is! List) return null;

    Map<String, dynamic>? apkAsset;
    for (final item in assets) {
      if (item is Map<String, dynamic>) {
        final name = (item['name'] ?? '').toString().toLowerCase();
        if (name.endsWith('.apk')) {
          apkAsset = item;
          break;
        }
      }
    }

    if (apkAsset == null) {
      debugPrint('[AppUpdateService] Rilis $latestVersion ditemukan, tetapi belum ada file .apk');
      return null;
    }

    final downloadUrl = (apkAsset['browser_download_url'] ?? '').toString();
    if (downloadUrl.isEmpty) return null;

    final fileName = (apkAsset['name'] ?? 'InfoLansia-v$latestVersion.apk').toString();
    final releaseNotes = (data['body'] ?? '').toString().trim();

    return AppUpdateInfo(
      currentVersion: currentVersion,
      latestVersion: latestVersion,
      releaseNotes: releaseNotes.isEmpty
          ? 'Pembaruan performa dan perbaikan bug.'
          : releaseNotes,
      apkDownloadUrl: downloadUrl,
      apkFileName: fileName,
    );
  }

  /// Mengunduh file APK ke direktori sementara dan mengembalikan path lokalnya.
  Future<String> downloadApk({
    required String url,
    required String fileName,
    required void Function(double progress) onProgress,
    CancelToken? cancelToken,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final savePath = '${tempDir.path}${Platform.pathSeparator}$fileName';

    final existingFile = File(savePath);
    if (await existingFile.exists()) {
      await existingFile.delete();
    }

    await _dio.download(
      url,
      savePath,
      cancelToken: cancelToken,
      onReceiveProgress: (received, total) {
        if (total > 0) {
          onProgress((received / total).clamp(0.0, 1.0));
        }
      },
    );

    return savePath;
  }

  /// Membuka installer Android untuk memasang APK yang sudah diunduh.
  Future<OpenResult> installApk(String filePath) {
    return OpenFilex.open(
      filePath,
      type: 'application/vnd.android.package-archive',
    );
  }

  String _normalizeVersion(String raw) {
    final withoutPrefix = raw.trim().replaceFirst(RegExp(r'^[vV]'), '');
    return withoutPrefix.split('+').first.split('-').first.trim();
  }

  bool _isNewerVersion(String latest, String current) {
    final latestParts = _parseVersionParts(latest);
    final currentParts = _parseVersionParts(current);
    final maxLen = latestParts.length > currentParts.length
        ? latestParts.length
        : currentParts.length;

    for (int i = 0; i < maxLen; i++) {
      final l = i < latestParts.length ? latestParts[i] : 0;
      final c = i < currentParts.length ? currentParts[i] : 0;
      if (l > c) return true;
      if (l < c) return false;
    }
    return false;
  }

  List<int> _parseVersionParts(String version) {
    return version
        .split('.')
        .map((part) => int.tryParse(part.trim()) ?? 0)
        .toList();
  }
}
