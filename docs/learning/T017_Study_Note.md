---
title: T017 On-device OCR Baseline for the Text Lane — Study Note
task_id: T017
sprint: SP01
branch: 30-t017-on-device-ocr-baseline-for-the-text-lane
owner: Pawani
status: review
version: 0.1
last_updated: 2026-12-02
related_docs: [../design.md, ../ml.md, ../api.md, ../testing.md, ../changelog.md]
requirements: ["Text recognition support for printed text domain"]
interfaces: [I1–I7: none]
---

# T017 On-device OCR Baseline for the Text Lane

## 1. Purpose

- T017 establishes the baseline on-device OCR capability for the NexLens text recognition lane. It converts captured image input into structured text output that can be used by downstream translation, summarisation, explanation, and knowledge extraction components. [Doc]

- It provides an offline-first text extraction layer using Google ML Kit Text Recognition, reducing dependency on cloud OCR services for normal printed text cases. [Doc]

- The OCR service acts between image capture and higher-level text understanding modules. [Inferred]

---

## 2. Scope

- In scope:
  - On-device printed text recognition using Google ML Kit Text Recognition. [Doc]
  - Conversion of image file paths into ML Kit compatible input images. [Doc]
  - Extraction of:
    - Full recognised text.
    - Text blocks.
    - Individual text lines. [Test]
  - OCR result data model for structured output. [Doc]
  - Offline unit tests covering OCR behaviour and failure handling. [Test]

- Explicitly out of scope:
  - Handwritten text recognition. [Doc]
  - Translation and language conversion. [Doc]
  - Text summarisation and explanation. [Doc]
  - Document understanding/layout analysis beyond OCR output. [Inferred]
  - Cloud OCR fallback implementation. [Inferred]

---

## 3. Concepts and How It Works

### On-device OCR

- OCR (Optical Character Recognition) converts image pixels containing text into machine-readable characters. [Inferred]

- Google ML Kit Text Recognition performs text detection and recognition locally on the device. [Doc]

### OCR Processing Flow

1. Image path is received by `OnDeviceOCRService`. [Doc]

2. The service validates that:
   - Image path is not empty.
   - Image file exists. [Doc]

3. The image path is converted into an ML Kit `InputImage`. [Doc]

4. `TextRecognizer.processImage()` performs OCR inference. [Doc]

5. ML Kit returns `RecognizedText` containing:
   - Complete extracted text.
   - Text blocks.
   - Individual lines. [Doc]

6. The result is converted into the application-specific `OCRResult` model. [Doc]

### OCR Result Model

`OCRResult` stores:

- `text`
  - Complete extracted text from the image.

- `blocks`
  - Larger detected text regions.

- `lines`
  - Individual text lines for UI display and further processing.

[Doc] (`app/lib/features/text/ocr/models/ocr_result.dart`)

### Error Handling

- Invalid image paths throw `ArgumentError`. [Doc]

- OCR processing failures are wrapped as `OnDeviceOCRException`. [Doc]

- Images containing no detectable text return an empty `OCRResult`. [Doc]

---

## 4. Inputs and Outputs

| Direction | Name | Format / type | Size / range | Notes |
|---|---|---|---|---|
| In | Image path | String | Local image file path | Must point to an existing image file [Doc] |
| In | Image data | InputImage | Supported ML Kit image formats | Created internally from file path [Doc] |
| Out | OCR result | OCRResult | Text + blocks + lines | Structured output for downstream text processing [Doc] |
| Out | Error | ArgumentError / OnDeviceOCRException | N/A | Returned for invalid input or OCR failures [Doc] |

---

## 5. Options Considered

| Option | Pros | Cons | Cost / latency / licence | Verdict |
|---|---|---|---|---|
| Google ML Kit Text Recognition | Runs on-device, offline capability, easy Flutter integration | Mainly focused on OCR, not full document understanding | No additional cloud cost; mobile inference latency | ADD |
| Cloud OCR APIs | Higher accuracy for complex documents and languages | Requires internet, API cost, privacy concerns | Network latency and usage cost | DEFER |
| Custom OCR model | Full control and optimisation possibilities | Requires dataset, training, deployment effort | High development cost | REJECT for baseline |

---

## 6. Decision

- **Chosen approach:** ADD — Google ML Kit based on-device OCR baseline.

- **Reason:**
  - Supports offline text recognition.
  - Reduces cloud dependency.
  - Fits NexLens privacy and low-latency requirements.
  - Provides sufficient baseline capability for printed text recognition. [Inferred]

- **ADR:** No new ADR required.

---

## 7. Implementation Notes

- Dependencies:
  - `google_mlkit_text_recognition` package. [Doc]

- Key code paths:
