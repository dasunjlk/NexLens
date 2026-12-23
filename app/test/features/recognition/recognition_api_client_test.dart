import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/recognition/data/recognition_api_client.dart';
import 'package:nexlens/features/router/uncertainty_policy.dart';

void main() {
  group('RecognitionApiClient', () {
    test('recognize parses auto_dispatch response successfully', () async {
      final mockClient = MockClient((request) async {
        expect(request.headers['authorization'], 'Bearer test-access-token');
        return http.Response('''{
          "action": "auto_dispatch",
          "router_output": {
            "strategy": "deterministic_prefilter",
            "candidates": [{"domain": "equation", "confidence": 0.95}],
            "selected_domains": ["equation"],
            "threshold": 0.5,
            "unresolved": false,
            "general_description_fallback": true
          },
          "results": {
            "equation": {
              "domain": "equation",
              "confidence": 0.95,
              "data_source": {"source_name": "SymPy", "source_type": "solver"},
              "payload": {"solution": "x = 5"}
            }
          }
        }''', 200);
      });

      final apiClient = RecognitionApiClient(httpClient: mockClient);
      final response = await apiClient.recognize(
        RecognizeRequest(input: PipelineInput(imageReference: 'test.jpg')),
        authToken: 'test-access-token',
      );

      expect(response.action.wireValue, equals('auto_dispatch'));
      expect(response.results.containsKey('equation'), isTrue);
      expect(response.results['equation']!.confidence, equals(0.95));
    });

    test('recognize parses ask_user and prompt candidates', () async {
      final mockClient = MockClient((request) async {
        return http.Response('''{
          "action": "ask_user",
          "router_output": {
            "strategy": "deterministic_prefilter",
            "candidates": [{"domain": "text", "confidence": 0.45}],
            "selected_domains": [],
            "threshold": 0.5,
            "unresolved": true,
            "general_description_fallback": true
          },
          "prompt_candidates": [
            {"domain": "text", "confidence": 0.45, "rationale": "text_signal"}
          ],
          "general_description_fallback": true,
          "results": {}
        }''', 200);
      });

      final apiClient = RecognitionApiClient(httpClient: mockClient);
      final response = await apiClient.recognize(
        RecognizeRequest(input: PipelineInput(imageReference: 'ambiguous.jpg')),
      );

      expect(response.action, RoutingAction.askUser);
      expect(response.promptCandidates, hasLength(1));
      expect(response.promptCandidates.first.domain, RecognitionDomain.text);
      expect(response.generalDescriptionFallback, isTrue);
    });

    test('recognize surfaces rate-limit failures', () async {
      final mockClient = MockClient(
        (request) async => http.Response('{"message":"Slow down"}', 429),
      );
      final apiClient = RecognitionApiClient(httpClient: mockClient);

      await expectLater(
        apiClient.recognize(
          RecognizeRequest(input: PipelineInput(imageReference: 'test.jpg')),
        ),
        throwsA(
          isA<RecognitionApiException>().having(
            (error) => error.statusCode,
            'statusCode',
            429,
          ),
        ),
      );
    });

    test('recognize rejects invalid JSON responses', () async {
      final mockClient = MockClient(
        (request) async => http.Response('not-json', 200),
      );
      final apiClient = RecognitionApiClient(httpClient: mockClient);

      await expectLater(
        apiClient.recognize(
          RecognizeRequest(input: PipelineInput(imageReference: 'test.jpg')),
        ),
        throwsA(isA<RecognitionApiException>()),
      );
    });

    test('recognize rejects unknown routing action', () async {
      final mockClient = MockClient(
        (request) async => http.Response('''{
          "action": "unknown_action",
          "router_output": {
            "candidates": [],
            "selected_domains": [],
            "threshold": 0.5,
            "unresolved": true
          }
        }''', 200),
      );
      final apiClient = RecognitionApiClient(httpClient: mockClient);

      await expectLater(
        apiClient.recognize(
          RecognizeRequest(input: PipelineInput(imageReference: 'test.jpg')),
        ),
        throwsA(isA<RecognitionApiException>()),
      );
    });

    test(
      'recognize throws 401 when accessTokenProvider returns null',
      () async {
        final mockClient = MockClient(
          (request) async => http.Response('{}', 200),
        );
        final apiClient = RecognitionApiClient(
          httpClient: mockClient,
          accessTokenProvider: () async => null,
        );

        await expectLater(
          apiClient.recognize(
            RecognizeRequest(input: PipelineInput(imageReference: 'test.jpg')),
          ),
          throwsA(
            isA<RecognitionApiException>().having(
              (error) => error.statusCode,
              'statusCode',
              401,
            ),
          ),
        );
      },
    );

    test('recognize refreshes token and retries once on HTTP 401', () async {
      var calls = 0;
      var refreshCalls = 0;
      final mockClient = MockClient((request) async {
        calls += 1;
        if (calls == 1) {
          expect(request.headers['authorization'], 'Bearer expired-token');
          return http.Response('{"detail":"Token expired"}', 401);
        }
        expect(request.headers['authorization'], 'Bearer fresh-token');
        return http.Response('''{
            "action": "auto_dispatch",
            "router_output": {
              "strategy": "deterministic_prefilter",
              "candidates": [{"domain": "text", "confidence": 0.9}],
              "selected_domains": ["text"],
              "threshold": 0.5,
              "unresolved": false,
              "general_description_fallback": true
            },
            "results": {}
          }''', 200);
      });

      final apiClient = RecognitionApiClient(
        httpClient: mockClient,
        accessTokenProvider: () async => 'expired-token',
        tokenRefresher: () async {
          refreshCalls += 1;
          return 'fresh-token';
        },
      );

      final response = await apiClient.recognize(
        RecognizeRequest(input: PipelineInput(imageReference: 'test.jpg')),
      );
      expect(calls, 2);
      expect(refreshCalls, 1);
      expect(response.action, RoutingAction.autoDispatch);
    });

    test(
      'recognize throws 401 if retry after refresh also returns 401',
      () async {
        var calls = 0;
        final mockClient = MockClient((request) async {
          calls += 1;
          return http.Response('{"detail":"Still unauthorized"}', 401);
        });

        final apiClient = RecognitionApiClient(
          httpClient: mockClient,
          accessTokenProvider: () async => 'expired-token',
          tokenRefresher: () async => 'fresh-token',
        );

        await expectLater(
          apiClient.recognize(
            RecognizeRequest(input: PipelineInput(imageReference: 'test.jpg')),
          ),
          throwsA(
            isA<RecognitionApiException>().having(
              (error) => error.statusCode,
              'statusCode',
              401,
            ),
          ),
        );
        expect(calls, 2);
      },
    );

    test('recognize refreshes token and retries once on HTTP 401', () async {
      var calls = 0;
      var refreshCalls = 0;
      final mockClient = MockClient((request) async {
        calls += 1;
        if (calls == 1) {
          expect(request.headers['authorization'], 'Bearer expired-token');
          return http.Response('{"detail":"Token expired"}', 401);
        }
        expect(request.headers['authorization'], 'Bearer fresh-token');
        return http.Response('''{
            "action": "auto_dispatch",
            "router_output": {
              "strategy": "deterministic_prefilter",
              "candidates": [{"domain": "text", "confidence": 0.9}],
              "selected_domains": ["text"],
              "threshold": 0.5,
              "unresolved": false,
              "general_description_fallback": true
            },
            "results": {}
          }''', 200);
      });

      final apiClient = RecognitionApiClient(
        httpClient: mockClient,
        accessTokenProvider: () async => 'expired-token',
        tokenRefresher: () async {
          refreshCalls += 1;
          return 'fresh-token';
        },
      );

      final response = await apiClient.recognize(
        RecognizeRequest(input: PipelineInput(imageReference: 'test.jpg')),
      );
      expect(calls, 2);
      expect(refreshCalls, 1);
      expect(response.action, RoutingAction.autoDispatch);
    });

    test(
      'recognize throws 401 if retry after refresh also returns 401',
      () async {
        var calls = 0;
        final mockClient = MockClient((request) async {
          calls += 1;
          return http.Response('{"detail":"Still unauthorized"}', 401);
        });

        final apiClient = RecognitionApiClient(
          httpClient: mockClient,
          accessTokenProvider: () async => 'expired-token',
          tokenRefresher: () async => 'fresh-token',
        );

        await expectLater(
          apiClient.recognize(
            RecognizeRequest(input: PipelineInput(imageReference: 'test.jpg')),
          ),
          throwsA(
            isA<RecognitionApiException>().having(
              (error) => error.statusCode,
              'statusCode',
              401,
            ),
          ),
        );
        expect(calls, 2);
      },
    );
  });
}
