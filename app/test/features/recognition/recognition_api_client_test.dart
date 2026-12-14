import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/recognition/data/recognition_api_client.dart';

void main() {
  group('RecognitionApiClient', () {
    test('recognize parses auto_dispatch response successfully', () async {
      final mockClient = MockClient((request) async {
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
      );

      expect(response.action.wireValue, equals('auto_dispatch'));
      expect(response.results.containsKey('equation'), isTrue);
      expect(response.results['equation']!.confidence, equals(0.95));
    });
  });
}
