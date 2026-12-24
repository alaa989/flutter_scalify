import 'package:flutter/widgets.dart';

/// Stays in a list or a [PageView] while it can't be seen.
class KeptAlive extends StatefulWidget {
  const KeptAlive({super.key, required this.child});

  final Widget child;

  @override
  State<KeptAlive> createState() => _KeptAliveState();
}

class _KeptAliveState extends State<KeptAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
