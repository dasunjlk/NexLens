import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../data/remote/gemini_api_client.dart';
import '../../features/recognition/data/recognition_api_client.dart';

/// Maps internal exceptions into user-friendly messages without leaking Dart
/// class names, stack traces, or raw technical details (SRS NFR-34, NFR-45).
class ErrorMessageMapper {
  const ErrorMessageMapper._();

  static String toRecognitionMessage(Object error) {
    if (error is RecognitionApiException) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        return 'Your session has expired. Please sign in again.';
      }
      if (error.statusCode == 429) {
        return 'Too many requests. Please wait a moment and try again.';
      }
      if (error.statusCode != null && error.statusCode! >= 500) {
        return 'The recognition service is temporarily unavailable. Please try again.';
      }
      if (error.statusCode == 404) {
        return 'The recognition service endpoint was not found. Please check app configuration.';
      }

      final message = error.message.trim();
      if (message.contains('invalid JSON') ||
          message.contains('FormatException')) {
        return 'The recognition service returned an unexpected response. Please try again.';
      }
      if (message.contains('Failed to connect to proxy server') ||
          message.contains('SocketException') ||
          message.contains('ClientException')) {
        return 'Unable to reach the recognition service. Please check your connection and try again.';
      }
      if (message.isNotEmpty) {
        return message;
      }
      return 'Unable to recognize this image right now. Please try again.';
    }

    if (error is TimeoutException) {
      return 'The recognition request timed out. Please try again.';
    }

    if (error is SocketException || error is http.ClientException) {
      return 'Unable to reach the recognition service. Please check your connection and try again.';
    }

    if (error is FileSystemException) {
      return 'Unable to read the captured image. Please try taking the photo again.';
    }

    if (error is FormatException) {
      if (error.message == 'Captured image is empty.') {
        return 'The captured image is empty. Please try taking the photo again.';
      }
      return 'Received an unexpected data format. Please try again.';
    }

    if (error is StateError) {
      return 'Recognition service is not configured. Please check app settings.';
    }

    return 'Something went wrong while recognizing this image. Please try again.';
  }

  static String toStorageMessage(
    Object error, {
    String fallback = 'A local storage error occurred. Please try again.',
  }) {
    if (error is FileSystemException) {
      return 'Unable to access local storage on this device. Please try again.';
    }
    if (error is TimeoutException) {
      return 'Local storage operation timed out. Please try again.';
    }
    return fallback;
  }

  static String toExplanationMessage(Object error) {
    if (error is GeminiApiException) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        return 'Your session has expired. Please sign in again.';
      }
      if (error.statusCode == 429) {
        return 'Too many requests. Please wait a moment and try again.';
      }
      if (error.statusCode != null && error.statusCode! >= 500) {
        return 'The explanation service is temporarily unavailable. Please try again.';
      }
      final message = error.message.trim();
      if (message.isNotEmpty) {
        return message;
      }
      return 'Unable to generate explanation right now. Please try again.';
    }

    if (error is TimeoutException) {
      return 'The explanation request timed out. Please try again.';
    }

    if (error is SocketException || error is http.ClientException) {
      return 'Unable to reach the explanation service. Please check your connection and try again.';
    }

    if (error is StateError) {
      return 'AI explanation service is not configured. Please check app settings.';
    }

    return 'Unable to generate explanation right now. Please try again.';
  }

  static String toSummaryMessage(Object error) {
    if (error is GeminiApiException) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        return 'Your session has expired. Please sign in again.';
      }
      if (error.statusCode == 429) {
        return 'Too many requests. Please wait a moment and try again.';
      }
      if (error.statusCode != null && error.statusCode! >= 500) {
        return 'The summary service is temporarily unavailable. Please try again.';
      }
      final message = error.message.trim();
      if (message.isNotEmpty) {
        return message;
      }
      return 'Unable to generate summary right now. Please try again.';
    }

    if (error is TimeoutException) {
      return 'The summary request timed out. Please try again.';
    }

    if (error is SocketException || error is http.ClientException) {
      return 'Unable to reach the summary service. Please check your connection and try again.';
    }

    if (error is StateError) {
      return 'AI summary service is not configured. Please check app settings.';
    }

    return 'Unable to generate summary right now. Please try again.';
  }
}
