import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/widgets/app_svg_icon.dart';

class NavLottieIcon extends StatefulWidget {
  const NavLottieIcon({
    super.key,
    required this.iconAsset,
    required this.activeIconAsset,
    required this.lottieAsset,
    required this.isSelected,
    required this.color,
    this.size = 22,
  });

  final String iconAsset;
  final String activeIconAsset;
  final String lottieAsset;
  final bool isSelected;
  final Color color;
  final double size;

  @override
  State<NavLottieIcon> createState() => _NavLottieIconState();
}

class _NavLottieIconState extends State<NavLottieIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 833),
  );

  bool _reduceMotion = false;
  bool _pendingPlay = false;
  bool _compositionLoaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void didUpdateWidget(covariant NavLottieIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isSelected && widget.isSelected) {
      if (_reduceMotion) {
        _controller.value = 1;
      } else if (_compositionLoaded) {
        _controller.forward(from: 0);
      } else {
        _pendingPlay = true;
      }
    } else if (!widget.isSelected && _controller.isAnimating) {
      _pendingPlay = false;
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = widget.size / 24;
    final lottieDim = 48 * scale; // 44px when size == 22px
    final horizontalBleed = (lottieDim - widget.size) / 2; // 11px
    // Aligns each icon inside the 48×48 Lottie canvas with its 24×24 SVG.
    final bottomOffset = -2.5 * scale;
    final showLottie = widget.isSelected && _compositionLoaded;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (!showLottie)
            AppSvgIcon(
              widget.isSelected ? widget.activeIconAsset : widget.iconAsset,
              size: widget.size,
              color: widget.color,
            ),
          Positioned(
            left: -horizontalBleed,
            right: -horizontalBleed,
            bottom: bottomOffset,
            height: lottieDim,
            child: IgnorePointer(
              child: Opacity(
                opacity: showLottie ? 1 : 0,
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(widget.color, BlendMode.srcIn),
                  child: Lottie.asset(
                    widget.lottieAsset,
                    controller: _controller,
                    frameRate: FrameRate.max,
                    repeat: false,
                    fit: BoxFit.contain,
                    onLoaded: (composition) {
                      if (!mounted) return;
                      _controller.duration = composition.duration;
                      setState(() => _compositionLoaded = true);
                      if (_reduceMotion) {
                        _controller.value = 1;
                      } else if (_pendingPlay || widget.isSelected) {
                        _pendingPlay = false;
                        _controller.forward(from: 0);
                      }
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
