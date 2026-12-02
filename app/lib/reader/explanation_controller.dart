import 'package:flutter/foundation.dart';

import 'text_selection.dart';

/// Skeleton state holder for the explanation sheet.
///
/// Ticket #5 extends this into the full loading/streaming/completed state
/// machine and adds the AI configuration and gateway dependencies.
class ExplanationController extends ChangeNotifier {
  ExplanationController({required this.query});

  final TextSelectionInfo query;
}
