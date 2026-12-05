import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:loadbook/services/updates.dart';

void main() {
  test('version compare', () {
    expect(compareVersions('1.0.1', '1.0.0'), 1);
    expect(compareVersions('1.0.0', '1.0.0'), 0);
    expect(compareVersions('1.2', '1.10.0'), -1);
    expect(compareVersions('2.0.0+5', '1.9.9'), 1);
  });
  test('reads the website version file', () async {
    final c = MockClient((r) async => http.Response('{"latest":"1.1.0","notes":"Grain forms","windows":"https://x/setup.exe"}', 200));
    final i = await fetchUpdateInfo(client: c);
    expect(i.latest, '1.1.0');
    expect(i.windowsUrl, 'https://x/setup.exe');
  });
  test('a bad answer is an error, not a false "latest"', () async {
    final c = MockClient((r) async => http.Response('not found', 404));
    expect(fetchUpdateInfo(client: c), throwsException);
  });
}
