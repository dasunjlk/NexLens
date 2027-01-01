import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/recognition/data/recognition_api_client.dart';
import 'package:nexlens/features/router/uncertainty_policy.dart';

void main() {
  group('RecognitionApiClient', () {
    test('requires HTTPS for base URLs in release mode', () {
      if (kReleaseMode) {
        expect(
          () => RecognitionApiClient(baseUrl: 'http://example.com'),
          throwsArgumentError,
        );
      } else {
        expect(
          () => RecognitionApiClient(baseUrl: 'http://example.com'),
          returnsNormally,
        );
      }
    });

    test('accepts HTTPS base URLs in release mode', () {
      expect(
        () => RecognitionApiClient(baseUrl: 'https://api.example.com'),
        returnsNormally,
      );
    });

    test('allows localhost HTTP base URLs only outside release mode', () {
      if (kReleaseMode) {
        expect(
          () => RecognitionApiClient(baseUrl: 'http://localhost:8000'),
          throwsArgumentError,
        );
      } else {
        expect(
          () => RecognitionApiClient(baseUrl: 'http://localhost:8000'),
          returnsNormally,
        );
      }
    });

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

    test('recognize logs status and body snippet on 200 HTML/non-JSON response without leaking body', () async {
      final logs = <String>[];
      const htmlBody =
          '<html><body><h1>502 Proxy Error</h1><p>Cold start</p></body></html>';
      final mockClient = MockClient(
        (request) async => http.Response(htmlBody, 200),
      );
      final apiClient = RecognitionApiClient(
        httpClient: mockClient,
        diagnosticLogger: logs.add,
      );

      await expectLater(
        apiClient.recognize(
          RecognizeRequest(input: PipelineInput(imageReference: 'test.jpg')),
        ),
        throwsA(
          isA<RecognitionApiException>()
              .having((e) => e.statusCode, 'statusCode', 200)
              .having((e) => e.message, 'message', contains('invalid JSON'))
              .having((e) => e.message, 'message', isNot(contains('<html>'))),
        ),
      );
      expect(logs, hasLength(1));
      expect(logs.single, contains('status=200'));
      expect(logs.single, contains('502 Proxy Error'));
    });

    test('recognize logs status and body snippet on 502 HTML response without leaking body', () async {
      final logs = <String>[];
      const htmlBody =
          '<html><head><title>502 Bad Gateway</title></head><body>nginx</body></html>';
      final mockClient = MockClient(
        (request) async => http.Response(htmlBody, 502),
      );
      final apiClient = RecognitionApiClient(
        httpClient: mockClient,
        diagnosticLogger: logs.add,
      );

      await expectLater(
        apiClient.recognize(
          RecognizeRequest(input: PipelineInput(imageReference: 'test.jpg')),
        ),
        throwsA(
          isA<RecognitionApiException>()
              .having((e) => e.statusCode, 'statusCode', 502)
              .having((e) => e.message, 'message', isNot(contains('<html>'))),
        ),
      );
      expect(logs, hasLength(1));
      expect(logs.single, contains('status=502'));
      expect(logs.single, contains('502 Bad Gateway'));
    });

    test('recognize logs status and body snippet on 200 schema mismatch (missing or invalid router_output)', () async {
      final logs = <String>[];
      final mockClient = MockClient(
        (request) async => http.Response('''{
            "action": "auto_dispatch",
            "router_output": "unexpected-string",
            "results": {}
          }''', 200),
      );
      final apiClient = RecognitionApiClient(
        httpClient: mockClient,
        diagnosticLogger: logs.add,
      );

      await expectLater(
        apiClient.recognize(
          RecognizeRequest(input: PipelineInput(imageReference: 'test.jpg')),
        ),
        throwsA(
          isA<RecognitionApiException>()
              .having((e) => e.statusCode, 'statusCode', 200)
              .having((e) => e.message, 'message', contains('invalid JSON')),
        ),
      );
      expect(logs, hasLength(1));
      expect(logs.single, contains('status=200'));
      expect(logs.single, contains('unexpected-string'));
    });

    test('recognize rejects non-object JSON array with status 200 and diagnostic log', () async {
      final logs = <String>[];
      final mockClient = MockClient(
        (request) async => http.Response('["unexpected"]', 200),
      );
      final apiClient = RecognitionApiClient(
        httpClient: mockClient,
        diagnosticLogger: logs.add,
      );

      await expectLater(
        apiClient.recognize(
          RecognizeRequest(input: PipelineInput(imageReference: 'test.jpg')),
        ),
        throwsA(
          isA<RecognitionApiException>()
              .having((e) => e.statusCode, 'statusCode', 200)
              .having((e) => e.message, 'message', contains('invalid JSON')),
        ),
      );
      expect(logs, hasLength(1));
      expect(logs.single, contains('status=200'));
      expect(logs.single, contains('["unexpected"]'));
    });

    test(
      'recognize parses backend packaged_product ISBN-13 prefilter response',
      () async {
        final mockClient = MockClient(
          (request) async => http.Response('''{
            "action": "auto_dispatch",
            "router_output": {
              "strategy": "deterministic_prefilter",
              "candidates": [
                {
                  "domain": "packaged_product",
                  "confidence": 0.95,
                  "label": "ean13",
                  "rationale": "valid_barcode:ean13"
                }
              ],
              "selected_domains": ["packaged_product"],
              "threshold": 0.5,
              "unresolved": false,
              "general_description_fallback": true,
              "model_version": "prefilter-v1",
              "latency_ms": 0.42
            },
            "prompt_candidates": [],
            "general_description_fallback": true,
            "results": {},
            "errors": {
              "packaged_product": "No pipeline registered for domain 'packaged_product'"
            },
            "router_warnings": [],
            "degraded_reason": null
          }''', 200),
        );
        final apiClient = RecognitionApiClient(httpClient: mockClient);

        final response = await apiClient.recognize(
          RecognizeRequest(
            input: PipelineInput(imageReference: 'isbn.jpg'),
            strategyId: 'deterministic_prefilter',
          ),
        );

        expect(response.action, RoutingAction.autoDispatch);
        expect(response.routerOutput.selectedDomains, [
          RecognitionDomain.packagedProduct,
        ]);
        expect(response.results, isEmpty);
        expect(
          response.errors['packaged_product'],
          "No pipeline registered for domain 'packaged_product'",
        );
      },
    );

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
