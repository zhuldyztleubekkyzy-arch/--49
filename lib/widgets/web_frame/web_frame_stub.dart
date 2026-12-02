import 'package:flutter/widgets.dart';

class WebFrame extends StatelessWidget {
  const WebFrame({super.key, required this.src, this.onLoaded});
  final Uri src;
  final VoidCallback? onLoaded;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
