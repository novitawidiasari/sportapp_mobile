import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sportapp_mobile/api.dart';

void main() {
  const base = 'https://example.invalid/api';
  final court = {'id': 1, 'name': 'Futsal A', 'sportType': 'Futsal', 'location': 'Banyuwangi', 'pricePerHour': 100000, 'description': null, 'isActive': true};
  http.Response ok(Object? data, [int status = 200]) => http.Response(jsonEncode({'success': true, 'data': data}), status);
  test('register, login, profile, CRUD: URL, Bearer dan tipe JSON sesuai Express', () async {
    final calls = <String>[];
    final api = SportApi(baseUrl: base, client: MockClient((r) async {
      final key = '${r.method} ${r.url.path}'; calls.add(key);
      expect(r.headers['ngrok-skip-browser-warning'], 'true');
      if (key == 'POST /api/auth/register') {
        expect(jsonDecode(r.body), {'name':'Demo', 'email':'demo@example.invalid', 'password':'demo-pass'});
        expect(r.headers['authorization'], isNull); return ok({'id': 2}, 201);
      }
      if (key == 'POST /api/auth/login') {expect(r.headers['authorization'], isNull); return ok({'token':'mock-token', 'user':{'id':1,'role':'admin'}});}
      expect(r.headers['authorization'], 'Bearer mock-token');
      if (r.method == 'GET') expect(r.body, isEmpty);
      if (key == 'GET /api/auth/me') return ok({'id':1,'role':'admin'});
      if (key == 'GET /api/lapangan') return ok([court]);
      if (key == 'GET /api/lapangan/1') return ok(court);
      if (r.method == 'POST' || r.method == 'PUT') {final b = jsonDecode(r.body); expect(b['pricePerHour'], isA<int>()); expect(b['isActive'], isA<bool>()); return ok(court, r.method == 'POST' ? 201 : 200);}
      if (key == 'DELETE /api/lapangan/1') return http.Response('{"success":true}', 200);
      fail('Unexpected endpoint $key');
    }));
    addTearDown(api.close);
    await api.register('Demo','demo@example.invalid','demo-pass');
    expect((await api.login('demo@example.invalid','demo-pass'))['role'], 'admin');
    expect((await api.me())['id'], 1);
    expect((await api.courts()).single.pricePerHour, 100000);
    expect((await api.detail(1)).name, 'Futsal A');
    final data = Map<String,dynamic>.from(court)..remove('id');
    await api.saveCourt(data); await api.saveCourt(data,id:1); await api.deleteCourt(1);
    expect(calls, ['POST /api/auth/register','POST /api/auth/login','GET /api/auth/me','GET /api/lapangan','GET /api/lapangan/1','POST /api/lapangan','PUT /api/lapangan/1','DELETE /api/lapangan/1']);
    api.logout(); await expectLater(api.courts(), throwsA(isA<ApiException>()));
  });
  test('401 authenticated clears session, 403 preserves backend message', () async {
    var expired = false; var status = 403;
    final api = SportApi(baseUrl:base, client:MockClient((r) async => r.url.path.endsWith('/login') ? ok({'token':'test','user':{'role':'user'}}) : http.Response(jsonEncode({'success':false,'message':'Akses ditolak'}),status)));
    addTearDown(api.close); api.onUnauthorized = () => expired = true;
    await api.login('demo@example.invalid','demo-pass');
    await expectLater(api.courts(), throwsA(isA<ApiException>().having((e)=>e.status,'status',403)));
    expect(expired,false); status=401;
    await expectLater(api.courts(), throwsA(isA<ApiException>().having((e)=>e.status,'status',401)));
    expect(expired,true);
  });
  test('HTML gateway error is reported', () async {
    final api = SportApi(baseUrl:base, client:MockClient((r) async => http.Response('<html>Gateway error</html>',502)));
    addTearDown(api.close);
    await expectLater(api.login('demo@example.invalid','demo-pass'), throwsA(isA<ApiException>().having((e)=>e.status,'status',502)));
  });
}
