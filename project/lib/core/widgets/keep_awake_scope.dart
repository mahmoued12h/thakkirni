// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/widgets.dart';

import '../native/native_bridge.dart';

/// Holds the screen awake while [active] is true and the widget is mounted.
class KeepAwakeScope extends StatefulWidget {
  const KeepAwakeScope({super.key, required this.active, required this.child});
  final bool active;
  final Widget child;

  @override
  State<KeepAwakeScope> createState() => _KeepAwakeScopeState();
}

class _KeepAwakeScopeState extends State<KeepAwakeScope> {
  bool _held = false;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant KeepAwakeScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.active && !_held) {
      _held = true;
      KeepAwake.acquire();
    } else if (!widget.active && _held) {
      _held = false;
      KeepAwake.release();
    }
  }

  @override
  void dispose() {
    if (_held) KeepAwake.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
