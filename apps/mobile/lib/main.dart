import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'src/app.dart';
import 'src/notifications/push_notifications_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PushNotificationsService.instance.initialize();
  LucideIcons.forceCompileTimeTreeShaking();
  runApp(const ProviderScope(child: SafarBagApp()));
}
