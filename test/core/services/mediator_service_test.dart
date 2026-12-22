import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:afyamsafiri/core/services/mediator_service.dart';

void main() {
  group('MediatorService', () {
    const baseUrl = 'https://afyamsafiri.moh.go.tz/test';

    test('instantiates with baseUrl correctly', () {
      final service = MediatorService(baseUrl: baseUrl);
      expect(service.baseUrl, equals(baseUrl));
    });

    test('postArrivalBooking sends POST to /mediator/api/arrivalBooking with JSON payload', () async {
      late Uri capturedUri;
      late Map<String, String> capturedHeaders;
      late String capturedBody;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        capturedHeaders = request.headers;
        capturedBody = request.body;

        return http.Response(
          jsonEncode({'status': 'SUCCESS', 'id': 'FXfHRvPmNNS'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = MediatorService(baseUrl: baseUrl, httpClient: mockClient);
      final response = await service.postArrivalBooking({'firstName': 'agvgfd', 'id': 'FXfHRvPmNNS'});

      expect(capturedUri.toString(), equals('$baseUrl/mediator/api/arrivalBooking'));
      expect(capturedHeaders['content-type'], contains('application/json'));
      expect(jsonDecode(capturedBody), equals({'firstName': 'agvgfd', 'id': 'FXfHRvPmNNS'}));
      expect(response['status'], equals('SUCCESS'));
      expect(response['id'], equals('FXfHRvPmNNS'));
    });

    test('postArrivalBooking returns default map on 204 or empty response body', () async {
      final mockClient = MockClient((request) async {
        return http.Response('', 204);
      });

      final service = MediatorService(baseUrl: baseUrl, httpClient: mockClient);
      final response = await service.postArrivalBooking({'test': '123'});

      expect(response, equals({'status': 'ok'}));
    });

    test('postArrivalBooking throws exception on error status code', () async {
      final mockClient = MockClient((request) async {
        return http.Response('Internal Server Error', 500);
      });

      final service = MediatorService(baseUrl: baseUrl, httpClient: mockClient);

      expect(
        () => service.postArrivalBooking({'test': '123'}),
        throwsA(isA<Exception>()),
      );
    });
  });
}
