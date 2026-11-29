---
title: T011 Barcode Decoding and Checksum Validation — Study Note
task_id: T011
sprint: SP01
branch: Task/T011-barcode-decode
owner: Pawani
status: review
version: 1.0
last_updated: 2026-11-29
related_docs: [../task.md, ../design.md, ../ml.md, ../testing.md, ../product.md]
requirements: [SRS §2.2.2.2, SRS IR-31, SRS IR-32, HLD I7]
interfaces: [I7]
---

# T011 Barcode Decoding and Checksum Validation

## 1. Purpose
- T011 provides the on-device barcode decoding and checksum-validation foundation for the Packaged Product domain. [Doc] (docs/task.md; docs/product.md §Packaged Product)
- It enables a future product/publication lookup to receive a verified barcode value without coupling that logic to camera capture or UI code. [Inferred]
- Linked requirements include packaged-product barcode recognition, Open Food Facts lookup for products, and Open Library lookup for publications. [Doc] (docs/product.md; SRS IR-31/IR-32)

## 2. Scope
- In scope:
  - The `google_mlkit_barcode_scanning` Flutter dependency, pinned through pubspec resolution to `1.0.3`. [Doc]
  - A `BarcodeDecoderService` wrapper that accepts an ML Kit `InputImage`, processes it with `BarcodeScanner`, and returns `BarcodeResult` values. [Doc]
  - A `BarcodeResult` model containing the decoded value, detected format, and checksum validity. [Doc]
  - Checksum validation for EAN-13, UPC-A, ISBN-13, and ISBN-10. [Implementation]
  - An existing unit test covering valid and invalid EAN-13 values. [Test]
- Explicitly out of scope:
  - Camera capture or continuous video input. [Doc] (AGENTS.md; docs/task.md)
  - UI widgets, barcode action chips, and navigation. [Doc] (docs/design.md I7)
  - Product/publication API lookup. [Doc] (T012/T026)
  - Unknown-barcode fallback, caching, checksum-repair behavior, or database storage. [Doc] (docs/product.md §Out of Scope)

## 3. Concepts and How It Works
- **ML Kit barcode decoding**: `BarcodeScanner.processImage(InputImage)` sends an already-constructed image to Google ML Kit and returns detected `Barcode` objects. [Implementation]
- **EAN-13 and ISBN-13**: Twelve leading digits are weighted alternately `1` and `3`; the check digit makes the weighted sum a multiple of 10. [Implementation]
- **UPC-A**: Eleven leading digits are weighted alternately `3` and `1` from the first position; the twelfth digit is the check digit. [Implementation]
- **ISBN-10**: The first nine digits receive weights `10` through `2`, and the last position accepts a digit or `X`, representing 10. The total must be divisible by 11. [Implementation]
- **Generic validation**: `validate(String)` selects ISBN-13 when the value starts with `978` or `979`, EAN-13 for 13 digits, UPC-A for 12 digits, and ISBN-10 for 10 characters. [Implementation]
- **Result mapping**: The decoder wrapper maps each detected raw value, ML Kit format name, and checksum result into `BarcodeResult`. [Implementation]

## 4. Inputs and Outputs
| Direction | Name | Format / type | Size / range | Notes |
|---|---|---|---|---|
| In | `InputImage` | Google ML Kit `InputImage` | Single image provided by the caller | T011 accepts an image only; it creates no camera input. [Implementation] |
| In | Barcode value | `String` | 10–13 supported characters | Unsupported lengths return `false`. [Implementation] |
| Out | `BarcodeResult` | Dart model | One result per detected barcode | Contains value, format name, and `isValid`. [Implementation] |
| Out | Scan results | `Future<List<BarcodeResult>>` | Zero or more results | Returned by `BarcodeDecoderService.decode()`. [Implementation] |

## 5. Options Considered
| Option | Pros | Cons | Cost / licence | Verdict |
|---|---|---|---|---|
| A: ML Kit wrapper with local checksum checks | On-device decoding, no camera/UI coupling, easy future pipeline integration | Requires caller-provided `InputImage`; no image acquisition | Google ML Kit license; Flutter package dependency | **KEEP** [Inferred] |
| B: Custom barcode decoding in Dart | Avoids native plugin dependency | Complex, increases maintenance and format coverage risk | Development cost; no native model benefit | **REJECT** [Inferred] |
| C: Cloud barcode decoding | Centralized format support | Network dependency, privacy and latency cost | API/backend cost | **REJECT** [Inferred] |

## 6. Decision
- **Chosen approach:** Keep Google ML Kit for barcode decoding and keep checksum validation as a separate Dart validator.
- **Reason:** This separates native decoding from domain validation and preserves future integration flexibility while avoiding camera, UI, and API logic in T011. [Inferred]
- **Android compatibility:** - The current app Android configuration was compatible with the ML Kit package; no manual Gradle minSdk change was required during setup. [Test]

## 7. Implementation Notes
- Dependencies:
  - `google_mlkit_barcode_scanning: ^1.0.3` in `app/pubspec.yaml`.
  - `google_mlkit_commons` is a transitive dependency resolved by the package and was not added directly. [Doc]
- Key code paths:
  - `app/lib/features/product/barcode/models/barcode_results.dart`: Result model.
  - `app/lib/features/product/barcode/validators/checksum_validator.dart`: EAN-13/UPC-A/ISBN validators.
  - `app/lib/features/product/barcode/services/barcode_decoder_service.dart`: ML Kit scanner wrapper.
  - `app/test/barcode/checksum_validator_test.dart`: EAN-13 unit tests.
- `BarcodeDecoderService.dispose()` closes the ML Kit scanner and must be awaited by future callers. [Implementation]

## 8. Limits and Risks
- The wrapper does not acquire camera frames or manage ML Kit image lifecycle; callers must create and release `InputImage` instances appropriately. [Implementation]
- Format detection alone does not prove the barcode is associated with a real product or publication. API lookup remains a separate concern. [Inferred]
- The generic validator returns `false` for lengths and character patterns it does not support. [Implementation]
- ISBN-13 is checked as an EAN-13 value after verifying the `978` or `979` prefix. [Implementation]
- Real-device verification was not performed locally. Flutter tests were executed successfully after Flutter SDK setup. [Test]

## 9. Verification and Evidence
- Dart formatting passed for the barcode source and test files. [Test]
- `dart analyze lib/features/product/barcode test/barcode/checksum_validator_test.dart` returned no issues. [Test]
- A direct Dart smoke check confirmed `4006381333931` is valid and `4006381333932` is invalid. [Test]
- Ran `flutter pub get` successfully.
- Ran `flutter test`.
- Result: All tests passed (17 tests passed). [Test]
- Flutter package resolution completed successfully using `flutter pub get`. [Test]
- Ran `flutter analyze`.
- No errors were introduced by T011 changes. Existing deprecated Flutter Material warnings are unrelated to this task. [Test]

## 10. Interface and Doc Impact
| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| I7 Capture and Perception → UI | no direct contract change | T011 prepares decoded `BarcodeResult` data, but UI/action-chip behavior remains deferred. [Inferred] |
| Pubspec dependency | yes | Added barcode scanner package in `app/pubspec.yaml` and locked it in `app/pubspec.lock`. [Implementation] |
| This study note | yes | Records T011 implementation, scope, options, and verification. [Doc] |

## 11. Sources
1. Team Cyclops, `docs/task.md` (T011 barcode decoding and checksum validation).
2. Team Cyclops, `docs/product.md` (Packaged Product domain).
3. Team Cyclops, `docs/design.md` (I7 capture/perception interface).
4. Team Cyclops, `docs/ml.md` and `docs/testing.md` (barcode/ML Kit and unit-test strategy).
5. Google ML Kit barcode scanning package metadata and Android plugin metadata for version `1.0.3`. [Doc]
6. Local Dart formatting, analysis, and validator smoke-check results. [Test]

## 12. Open Questions
- Confirm expected EAN/UPC/ISBN format coverage and whether additional barcode formats require validation in later tasks. [Inferred]
- Confirm real-device test coverage and Android minimum-SDK behavior after Flutter SDK setup. [Doc] (docs/setup.md)