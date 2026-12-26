import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/core/errors/error_message_mapper.dart';
import 'package:nexlens/features/recognition/data/recognition_api_client.dart';

void main() {
  group('ErrorMessageMapper.toRecognitionMessage', () {
    test('maps 200 invalid JSON / schema mismatch to unexpected response', () {
      final error = RecognitionApiException(
        'Recognition backend returned invalid JSON schema.',
        statusCode: 200,
      );

      expect(
        ErrorMessageMapper.toRecognitionMessage(error),
        'The recognition service returned an unexpected response. Please try again.',
      );
    });

    test('maps 502 and other 5xx responses to service unavailable without leaking status', () {
      final error502 = RecognitionApiException(
        'HTTP error 502',
        statusCode: 502,
      );
      final error503 = RecognitionApiException(
        'HTTP error 503',
        statusCode: 503,
      );

      for (final error in [error502, error503]) {
        final message = ErrorMessageMapper.toRecognitionMessage(error);
        expect(
          message,
          'The recognition service is temporarily unavailable. Please try again.',
        );
        expect(message, isNot(contains('502')));
        expect(message, isNot(contains('503')));
      }
    });

    test('maps 404 to endpoint configuration guidance', () {
      final error = RecognitionApiException('HTTP error 404', statusCode: 404);

      expect(
        ErrorMessageMapper.toRecognitionMessage(error),
        'The recognition service endpoint was not found. Please check app configuration.',
      );
    });

    test('maps 401/403 and 429 appropriately', () {
      expect(
        ErrorMessageMapper.toRecognitionMessage(
          RecognitionApiException('Unauthorized', statusCode: 401),
        ),
        'Your session has expired. Please sign in again.',
      );
      expect(
        ErrorMessageMapper.toRecognitionMessage(
          RecognitionApiException('Rate limited', statusCode: 429),
        ),
        'Too many requests. Please wait a moment and try again.',
      );
    });

    test('maps network, timeout, format, and state errors cleanly', () {
      expect(
        ErrorMessageMapper.toRecognitionMessage(TimeoutException('timeout')),
        'The recognition request timed out. Please try again.',
      );
      expect(
        ErrorMessageMapper.toRecognitionMessage(
          const SocketException('Connection refused'),
        ),
        'Unable to reach the recognition service. Please check your connection and try again.',
      );
      expect(
        ErrorMessageMapper.toRecognitionMessage(
          const FormatException('Captured image is empty.'),
        ),
        'The captured image is empty. Please try taking the photo again.',
      );
      expect(
        ErrorMessageMapper.toRecognitionMessage(StateError('Missing config')),
        'Recognition service is not configured. Please check app settings.',
      );
    });
  });
}
