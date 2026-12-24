import 'dart:io';

import 'package:localsend_app/util/update_check.dart';
import 'package:test/test.dart';

void main() {
  group('UpdateManifest.tryParse', () {
    test('đọc tệp hợp lệ', () {
      final m = UpdateManifest.tryParse('{"schema":1,"phienBan":"2.0.0","moiNhat":66,"toiThieu":65}')!;
      expect(m.latestVersion, '2.0.0');
      expect(m.latestBuild, 66);
      expect(m.minimumBuild, 65);
    });

    test('từ chối tệp sai định dạng (không chặn ai)', () {
      for (final body in [
        '',
        'not json',
        '[]',
        '{"schema":2,"phienBan":"2.0.0","moiNhat":65,"toiThieu":65}',
        '{"schema":1,"phienBan":"2.0","moiNhat":65,"toiThieu":65}',
        '{"schema":1,"phienBan":"2.0.0","moiNhat":"65","toiThieu":65}',
        '{"schema":1,"phienBan":"2.0.0","moiNhat":64,"toiThieu":65}',
        '{"schema":1,"phienBan":"2.0.0","moiNhat":65,"toiThieu":0}',
      ]) {
        expect(UpdateManifest.tryParse(body), isNull, reason: body);
      }
    });
  });

  group('decideUpdate', () {
    test('thấp hơn tối thiểu thì bắt buộc', () {
      expect(decideUpdate(currentBuild: 64, minimumBuild: 65, latestBuild: 66), UpdateDecision.required);
    });
    test('đủ tối thiểu nhưng có bản mới thì không bắt buộc', () {
      expect(decideUpdate(currentBuild: 65, minimumBuild: 65, latestBuild: 66), UpdateDecision.optional);
    });
    test('mới nhất', () {
      expect(decideUpdate(currentBuild: 66, minimumBuild: 65, latestBuild: 66), UpdateDecision.upToDate);
      expect(decideUpdate(currentBuild: 70, minimumBuild: 65, latestBuild: 66), UpdateDecision.upToDate);
    });
    test('không biết số build hoặc không có thông tin thì không chặn', () {
      expect(decideUpdate(currentBuild: null, minimumBuild: 65, latestBuild: 66), UpdateDecision.upToDate);
      expect(decideUpdate(currentBuild: 1, minimumBuild: null, latestBuild: null), UpdateDecision.upToDate);
    });
  });

  group('fetchUpdateManifest', () {
    late HttpServer server;
    late String body;
    late int status;

    setUp(() async {
      body = '{"schema":1,"phienBan":"2.0.0","moiNhat":65,"toiThieu":65}';
      status = 200;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        request.response.statusCode = status;
        request.response.write(body);
        await request.response.close();
      });
    });

    tearDown(() => server.close(force: true));

    Uri uri() => Uri.parse('http://127.0.0.1:${server.port}/phien-ban-v2.json');

    test('tải được tệp', () async {
      final m = await fetchUpdateManifest(uris: [uri()]);
      expect(m?.minimumBuild, 65);
    });

    test('lỗi HTTP hoặc nội dung lạ trả null', () async {
      status = 404;
      expect(await fetchUpdateManifest(uris: [uri()]), isNull);
      status = 200;
      body = 'x' * 20000;
      expect(await fetchUpdateManifest(uris: [uri()]), isNull);
    });

    test('host mới lỗi thì đọc host cũ (dự phòng tới TM11)', () async {
      final dead = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final deadUri = Uri.parse('http://127.0.0.1:${dead.port}/phien-ban-v2.json');
      await dead.close(force: true);
      final m = await fetchUpdateManifest(uris: [deadUri, uri()], timeout: const Duration(seconds: 2));
      expect(m?.minimumBuild, 65);
    });

    test('đọc host mới trước, đọc được thì không gọi host cũ', () async {
      var fallbackHits = 0;
      final fallback = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      fallback.listen((request) async {
        fallbackHits++;
        await request.response.close();
      });
      addTearDown(() => fallback.close(force: true));
      final m = await fetchUpdateManifest(uris: [uri(), Uri.parse('http://127.0.0.1:${fallback.port}/phien-ban-v2.json')]);
      expect(m?.minimumBuild, 65);
      expect(fallbackHits, 0);
    });

    test('địa chỉ mặc định: host mới trước, host cũ sau, cùng đường /phien-ban-v2.json', () {
      expect(updateManifestUrls, ['https://lotus.tsumind.com/phien-ban-v2.json', 'https://lotus.tsudev.com/phien-ban-v2.json']); // TMNC-EXCEPTION
      expect(updateDownloadUrl, 'https://lotus.tsumind.com/tai-ve/');
    });

    test('không kết nối được trả null', () async {
      final closed = uri();
      await server.close(force: true);
      expect(await fetchUpdateManifest(uris: [closed], timeout: const Duration(seconds: 2)), isNull);
    });
  });

  test('APK Android mang build * 10 + mã ABI: vẫn so được với phien-ban-v2.json', () {
    expect(releaseBuild(261119013), 26111901);
    expect(releaseBuild(261119010), 26111901);
    expect(releaseBuild(26111901), 26111901);
    expect(releaseBuild(null), isNull);
    expect(decideUpdate(currentBuild: releaseBuild(261119013), minimumBuild: 26111902, latestBuild: 26111902), UpdateDecision.required);
  });

  test('có bản mới là khoá, kể cả khi chưa dưới mức tối thiểu (APP_INTEGRITY I2)', () {
    UpdateDecision at(int build) => decideUpdate(currentBuild: build, minimumBuild: 65, latestBuild: 26122501);
    expect(locksApp(at(26111901)), isTrue);
    expect(locksApp(at(26122501)), isFalse);
    expect(locksApp(at(26122502)), isFalse);
    expect(locksApp(decideUpdate(currentBuild: 26111901, minimumBuild: null, latestBuild: null)), isFalse);
  });

  test('mức tối thiểu nhân 10 do bản cũ lưu không khoá bản mới, vẫn khoá bản thấp hơn', () {
    final stored = releaseBuild(261225010);
    expect(stored, 26122501);
    expect(decideUpdate(currentBuild: 26122501, minimumBuild: stored, latestBuild: null), UpdateDecision.upToDate);
    expect(decideUpdate(currentBuild: 26111901, minimumBuild: stored, latestBuild: null), UpdateDecision.required);
  });

  test('số nhân 10 ở tệp cho bản cũ: mọi versionCode 26.11.1901 đều thấy bản mới', () {
    // Bản cũ so thẳng số của nền tảng, không qua releaseBuild.
    for (final installed in [65, 26111801, 26111901, 261119011, 261119012, 261119013]) {
      expect(decideUpdate(currentBuild: installed, minimumBuild: 65, latestBuild: 261225010), UpdateDecision.optional, reason: '$installed');
    }
  });
}
