import 'dart:io';

import 'package:localsend_app/util/update_channel.dart';
import 'package:localsend_app/util/update_check.dart';
import 'package:test/test.dart';

void main() {
  test('trang tải về cố định trong ứng dụng', () {
    expect(updateDownloadUrl, 'https://lotus.tsumind.com/download/');
  });

  test('APK Android mang build * 10 + mã ABI ⇒ đọc ra số build phát hành', () {
    expect(releaseBuild(261119013), 26111901);
    expect(releaseBuild(261119010), 26111901);
    expect(releaseBuild(26111901), 26111901);
    expect(releaseBuild(null), isNull);
  });

  test('số build suy từ phiên bản, trùng pubspec.yaml', () {
    expect(buildOfVersion('26.12.2502'), 26122502);
    expect(buildOfVersion('27.1.0501'), 27010501);
    for (final bad in ['', '26.12', '26.12.25', '26.12.2502-beta.1', 'x26.12.2502']) {
      expect(buildOfVersion(bad), isNull, reason: bad);
    }
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version: '));
    final [version, build] = line.substring('version: '.length).trim().split('+');
    expect(buildOfVersion(version), int.parse(build));
  });

  test('kênh trong bản kê: Scoop và App Store có mục riêng', () {
    for (final c in UpdateChannel.values) {
      expect(c.manifestChannel, switch (c) {
        UpdateChannel.scoop => 'scoop',
        UpdateChannel.appStore => 'appstore',
        _ => 'github',
      });
    }
  });
}
