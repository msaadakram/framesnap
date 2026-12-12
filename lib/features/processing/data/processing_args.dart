import '../../extractor/domain/frame_extractor.dart';

/// Everything the Processing screen needs to run one job. Carried via
/// go_router `extra` from the Editor (and stored nowhere else).
final class ProcessingArgs {
  const ProcessingArgs({
    required this.jobId,
    required this.request,
    required this.sourceName,
    required this.modeId,
    required this.destination,
    required this.probe,
    required this.totalTimestamps,
  });

  final String jobId;
  final ExtractRequest request;
  final String sourceName;
  final String modeId;
  final SaveDestination destination;
  final VideoProbe probe;
  final int totalTimestamps;
}
