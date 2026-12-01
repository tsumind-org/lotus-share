// lotus-share: tên miền trong ứng dụng phải khớp nguồn duy nhất `ten-mien.json` ở gốc repo (phiếu 20261201-TMD1).
import 'dart:convert';
import 'dart:io';

import 'package:localsend_app/config/fork_config.dart';
import 'package:test/test.dart';

void main() {
  final tenMien = jsonDecode(File('../ten-mien.json').readAsStringSync()) as Map<String, dynamic>;

  test('hằng trong fork_config.dart khớp ten-mien.json', () {
    expect(forkHomepageUrl, tenMien['trangSanPham']);
    expect(forkHomepageHost, Uri.parse(tenMien['trangSanPham'] as String).host);
    expect(forkLegacyHomepageUrl, tenMien['trangSanPhamCu']);
    expect(forkEcosystemUrl, tenMien['heSinhThai']);
    expect(forkEcosystemHost, Uri.parse(tenMien['heSinhThai'] as String).host);
  });

  test('không URL nào trong lib/ ghi cứng host trang sản phẩm ngoài fork_config.dart', () {
    final hosts = [Uri.parse(forkHomepageUrl).host, Uri.parse(forkLegacyHomepageUrl).host];
    final viPham = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final path = f.path.replaceAll(r'\', '/');
      if (!path.endsWith('.dart') || path.endsWith('config/fork_config.dart') || path.contains('/gen/')) {
        continue;
      }
      final s = f.readAsStringSync();
      for (final h in hosts) {
        if (s.contains(h)) {
          viPham.add('$path: $h');
        }
      }
    }
    expect(viPham, isEmpty);
  });
}
