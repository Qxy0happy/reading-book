import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import 'markdown_view.dart';

class MethodDocumentScreen extends StatelessWidget {
  const MethodDocumentScreen({super.key, required this.document});

  final MethodDocument document;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(document.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: MethodMarkdown(data: document.markdown),
      ),
    );
  }
}
