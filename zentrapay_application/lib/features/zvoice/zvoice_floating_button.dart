import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zentrapay_application/core/theme/app_theme.dart';

/// Floating, glowing AI launcher for ZVoice AI — sits bottom-right on the Home
/// tab, just above the curved bottom navigation bar, and pulses continuously
/// to invite a tap. Positioned by the caller (see [HomeWalletMain]); this
/// widget only owns the glow animation and the tap-to-navigate behavior.
class ZVoiceFloatingButton extends StatefulWidget {
  const ZVoiceFloatingButton({super.key});

  @override
  State<ZVoiceFloatingButton> createState() => _ZVoiceFloatingButtonState();
}

class _ZVoiceFloatingButtonState extends State<ZVoiceFloatingButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open() {
    HapticFeedback.lightImpact();
    Navigator.pushNamed(context, '/zvoice');
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open Voice AI',
      child: GestureDetector(
        onTap: _open,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = _controller.value;
            return Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                // secondary navy in light mode, primary pink in dark mode.
                color: AppTheme.buttonColor,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.buttonColor.withValues(
                      alpha: 0.40 + 0.3 * t,
                    ),
                    blurRadius: 8 * t,
                    spreadRadius: 0.5 * t,
                  ),
                ],
              ),
              child: child,
            );
          },
          child: Icon(Icons.mic, color: AppTheme.primaryWhite, size: 24),
        ),
      ),
    );
  }
}
