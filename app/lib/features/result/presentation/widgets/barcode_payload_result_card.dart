import 'package:material_ui/material_ui.dart';

import '../../../../domain/pipeline/contracts.dart';

class BarcodePayloadResultCard extends StatelessWidget {
  const BarcodePayloadResultCard({required this.result, super.key});

  final UnifiedResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final payload = result.payload;
    final category = payload['barcode_category'] == 'qr'
        ? 'QR code'
        : 'Barcode';
    final format = payload['format']?.toString().toUpperCase() ?? 'UNKNOWN';
    final payloadType = _payloadTypeLabel(payload['payload_type']?.toString());
    final value = payload['decoded_value']?.toString() ?? result.entity ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(category, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text('$format · $payloadType', style: theme.textTheme.bodyMedium),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: SelectableText(value, style: theme.textTheme.bodyLarge),
        ),
        const SizedBox(height: 8),
        Text(
          'Decoded content is shown only. Links and actions are not opened automatically.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  String _payloadTypeLabel(String? value) => switch (value) {
    'url' => 'URL',
    'wifi' => 'Wi-Fi',
    'phone' => 'Phone',
    'sms' => 'SMS',
    'email' => 'Email',
    'geo' => 'Location',
    'contactInfo' => 'Contact',
    'calendarEvent' => 'Calendar event',
    _ => 'Text',
  };
}
