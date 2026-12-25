import 'package:flutter/widgets.dart' show runApp;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/app.dart';

void main() => runApp(const ProviderScope(child: SafarBagApp()));
