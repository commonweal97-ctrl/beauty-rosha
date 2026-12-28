// lib/screens/main_shell_links.dart
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/services/deep_link_handler.dart';

const _logTag = 'MainShell';

/// Единая точка приёма ссылок — от push или от deep links.
void handleMainShellLink(String link, {bool isMounted = true}) {
  if (!isMounted || link.isEmpty) return;

  var resolved = link;
  if (resolved.startsWith('/')) {
    resolved = '${ApiConfig.baseUrl}$resolved';
  }
  if (resolved.startsWith('beautyrosha://')) {
    resolved = resolved.replaceFirst('beautyrosha://', '${ApiConfig.baseUrl}/');
  }

  final uri = Uri.tryParse(link);
  if (uri == null) {
    AppLogger.warning(_logTag, 'Failed to parse link: $link');
    return;
  }

  DeepLinkHandler.handleUri(uri);
}
