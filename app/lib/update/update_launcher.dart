import 'package:url_launcher/url_launcher.dart';

import 'update_errors.dart';

abstract class UpdateLauncher {
  Future<void> open(Uri url);
}

class UrlUpdateLauncher implements UpdateLauncher {
  @override
  Future<void> open(Uri url) async {
    try {
      final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!opened) {
        throw const UpdateException('无法打开浏览器');
      }
    } on UpdateException {
      rethrow;
    } catch (error) {
      throw UpdateException('无法打开浏览器', cause: error);
    }
  }
}
