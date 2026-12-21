import 'package:flutter/foundation.dart';

/// Why a LinkedIn PDF could not be used (the web's `CvReadProblem`,
/// lib/onboarding-resume.ts).
enum CvReadProblem { tooLarge, notPdf, unreadable }

/// The web's CV_MAX_BYTES.
const int kCvMaxBytes = 5 * 1024 * 1024;

/// A file that could not be read, as its card shows it (LandingOnbPdfLevelCheck).
@immutable
class CvReadFailure {
  const CvReadFailure({
    required this.name,
    required this.size,
    required this.problem,
  });

  final String name;
  final int size;
  final CvReadProblem problem;

  /// The one sentence the card says — the web's `cvReadSentence`, verbatim.
  String get sentence => switch (problem) {
    CvReadProblem.tooLarge =>
      'This PDF is larger than 5 MB. Save it again from LinkedIn, or type '
          'your role instead.',
    CvReadProblem.notPdf =>
      'That file isn’t a PDF. Choose the PDF that LinkedIn saved for you, or '
          'type your role instead.',
    CvReadProblem.unreadable =>
      'I couldn’t read that PDF. Try saving it from LinkedIn again, or type '
          'your role instead.',
  };

  /// "7.2 MB", "840 KB" — the web's `fileSizeLabel`.
  String get sizeLabel => size >= 1024 * 1024
      ? '${(size / (1024 * 1024)).toStringAsFixed(1)} MB'
      : '${(size / 1024).round() < 1 ? 1 : (size / 1024).round()} KB';

  @override
  bool operator ==(Object other) =>
      other is CvReadFailure &&
      other.name == name &&
      other.size == size &&
      other.problem == problem;

  @override
  int get hashCode => Object.hash(name, size, problem);
}
