import 'dart:io';
import 'dart:isolate';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:localsend_app/util/native/platform_check.dart';
import 'package:localsend_isolates/util/file_path_helper.dart';
import 'package:localsend_isolates/util/logger.dart';
import 'package:logging/logging.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path_provider_foundation/path_provider_foundation.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:wechat_assets_picker/wechat_assets_picker.dart';

final _logger = Logger('ClearCacheAction');

/// Clears the cache.
/// It runs on a separate isolate to avoid blocking the UI.
class ClearCacheAction extends AsyncGlobalAction {
  @override
  Future<void> reduce() async {
    // The token statement must be outside the lambda because it must be executed on the root isolate.
    final token = ServicesBinding.rootIsolateToken!;
    await Isolate.run(() => _clear(token));
  }
}

Future<void> _clear(RootIsolateToken token) async {
  initLogger(Level.ALL);
  BackgroundIsolateBinaryMessenger.ensureInitialized(token);

  final futures = (
    FilePicker.clearTemporaryFiles(),
    PhotoManager.clearFileCache(),
    checkPlatform([TargetPlatform.iOS, TargetPlatform.android]) ? getTemporaryDirectory().then(clearTemporaryCacheFiles) : Future.value(),
    checkPlatform([TargetPlatform.iOS])
        ? PathProviderFoundation()
              .getContainerPath(
                appGroupIdentifier: 'group.com.tsudev.lotusshare', // lotus-share: = group.<bundle id> iOS
              )
              .then((directoryPath) async {
                if (directoryPath == null) {
                  _logger.warning('Failed to get app group directory');
                  return;
                }

                final directory = Directory(directoryPath);

                // delete contents of the directory (only files, not directories)
                await for (final entry in directory.list(recursive: false, followLinks: false)) {
                  if (entry is File && !entry.path.fileName.startsWith('.')) {
                    _logger.info('Deleting ${entry.path}');
                    entry.deleteSync();
                  }
                }

                // Phần mở rộng Chia sẻ chép mỗi lần vào `chia-se/<UUID>` (ShareViewController.swift).
                await clearSharedFolders(Directory('$directoryPath/chia-se'));
              })
        : Future.value(),
  ).wait;

  try {
    await futures;
  } catch (e) {
    _logger.warning('Failed to clear cache: $e');
  }
}

/// Chỉ xoá lượt chia sẻ cũ: lượt mới có thể đang được chép hoặc vừa tới, app chưa kịp đọc.
Future<void> clearSharedFolders(Directory shared, {Duration minAge = const Duration(minutes: 10)}) async {
  if (!await shared.exists()) {
    return;
  }
  final before = DateTime.now().subtract(minAge);
  await for (final entry in shared.list(followLinks: false)) {
    if ((await entry.stat()).modified.isBefore(before)) {
      await entry.delete(recursive: true);
    }
  }
}

Future<void> clearTemporaryCacheFiles(Directory cacheDir) async {
  await for (final event in cacheDir.list()) {
    if (event is File) {
      try {
        await event.delete();
      } catch (error) {
        _logger.warning('Failed to delete cache file: $error');
      }
    }
  }
}
