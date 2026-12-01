import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_motion.dart';

enum ButtonVariant { primary, secondary, outlined, text }

class CustomButton extends StatefulWidget {
  final VoidCallback onPressed;
  final Widget child;
  final bool isLoading;
  final ButtonVariant variant;
  final IconData? leadingIcon;
  final double? width;
  final EdgeInsetsGeometry? padding;

  const CustomButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.isLoading = false,
    this.variant = ButtonVariant.primary,
    this.leadingIcon,
    this.width,
    this.padding,
  });

  @override
  State<CustomButton> createState() => _CustomButtonState();
}

class _CustomButtonState extends State<CustomButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) {
    if (!MediaQuery.disableAnimationsOf(context)) _scaleController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _scaleController.reset();
  }

  @override
  void didUpdateWidget(CustomButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isLoading) _scaleController.reset();
  }

  void _onTapUp(TapUpDetails _) => _scaleController.reverse();
  void _onTapCancel() => _scaleController.reverse();

  @override
  Widget build(BuildContext context) {
    final isPrimary = widget.variant == ButtonVariant.primary;
    final isSecondary = widget.variant == ButtonVariant.secondary;
    final isOutlined = widget.variant == ButtonVariant.outlined;
    final isText = widget.variant == ButtonVariant.text;

    return ScaleTransition(
      scale: _scaleAnimation,
      child: Semantics(
        button: true,
        enabled: !widget.isLoading,
        liveRegion: true,
        value: widget.isLoading ? 'Memproses' : null,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTapDown: widget.isLoading ? null : _onTapDown,
            onTapUp: widget.isLoading ? null : _onTapUp,
            onTapCancel: widget.isLoading ? null : _onTapCancel,
            onTap: widget.isLoading ? null : widget.onPressed,
            child: AnimatedContainer(
              duration: AppMotion.duration(context),
              width: widget.width,
              decoration: BoxDecoration(
                gradient: isPrimary ? AppColors.primaryGradient : null,
                color: isSecondary
                    ? AppColors.primaryUltraLight
                    : isOutlined || isText
                    ? Colors.transparent
                    : null,
                borderRadius: BorderRadius.circular(16),
                border: isOutlined
                    ? Border.all(color: AppColors.primaryPurple, width: 1.5)
                    : null,
                boxShadow: null,
              ),
              padding:
                  widget.padding ??
                  (isText
                      ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
                      : const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        )),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 22),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (widget.isLoading)
                        SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isPrimary
                                  ? Colors.white
                                  : AppColors.primaryPurple,
                            ),
                          ),
                        ),
                      Opacity(
                        opacity: widget.isLoading ? 0 : 1,
                        alwaysIncludeSemantics: true,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.leadingIcon != null) ...[
                              Icon(
                                widget.leadingIcon,
                                size: 20,
                                color: isPrimary
                                    ? Colors.white
                                    : AppColors.primaryPurple,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: DefaultTextStyle(
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isPrimary
                                      ? Colors.white
                                      : isSecondary
                                      ? AppColors.primaryPurple
                                      : isOutlined || isText
                                      ? AppColors.primaryPurple
                                      : Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                  letterSpacing: 0.2,
                                ),
                                child: widget.child,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
