import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/pipeline/contracts.dart';
import '../../../capture/presentation/widgets/capture_colors.dart';

/// Compact developer-mode manual domain selector for evaluation baselines
/// (SRS FR-34). Only rendered when [devModeEnabledProvider] is `true`.
class DevDomainSelector extends StatelessWidget {
  final RecognitionDomain? selectedDomain;
  final ValueChanged<RecognitionDomain?> onDomainChanged;

  const DevDomainSelector({
    super.key,
    required this.selectedDomain,
    required this.onDomainChanged,
  });

  static String labelFor(RecognitionDomain? domain) {
    return switch (domain) {
      null => 'Auto',
      RecognitionDomain.text => 'Text',
      RecognitionDomain.packagedProduct => 'Product',
      RecognitionDomain.preparedFood => 'Food',
      RecognitionDomain.floraFauna => 'Flora',
      RecognitionDomain.equation => 'Equation',
    };
  }

  @override
  Widget build(BuildContext context) {
    final options = <RecognitionDomain?>[null, ...RecognitionDomain.values];

    return DecoratedBox(
      key: const Key('dev-domain-selector'),
      decoration: BoxDecoration(
        color: CaptureColors.pillTrack,
        borderRadius: BorderRadius.circular(AppRadii.large),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xs,
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs + 2),
                child: Text(
                  'DEV',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: CaptureColors.onSurfaceMuted,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              ...options.map((domain) {
                final selected = domain == selectedDomain;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Material(
                    color: selected
                        ? CaptureColors.pillSelected
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadii.medium),
                    child: InkWell(
                      key: Key(
                        'dev-domain-chip-${domain?.wireValue ?? 'auto'}',
                      ),
                      onTap: () => onDomainChanged(domain),
                      borderRadius: BorderRadius.circular(AppRadii.medium),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm + 2,
                          vertical: AppSpacing.xs + 2,
                        ),
                        child: Text(
                          labelFor(domain),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? CaptureColors.pillSelectedLabel
                                : CaptureColors.onSurfaceMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
