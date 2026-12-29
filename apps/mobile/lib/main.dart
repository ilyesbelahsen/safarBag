import 'package:flutter/widgets.dart' show runApp;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'src/app.dart';

void main() {
  LucideIcons.forceCompileTimeTreeShaking();
  runApp(const ProviderScope(child: SafarBagApp()));
}
