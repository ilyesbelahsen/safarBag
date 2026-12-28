import 'package:material_ui/material_ui.dart';

class GuestActionNotice extends StatelessWidget {
  const GuestActionNotice({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
    color: const Color(0xFFF7F1EB),
    child: Padding(padding: const EdgeInsets.all(16), child: Text(message)),
  );
}
