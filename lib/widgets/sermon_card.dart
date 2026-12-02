import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../models/sermon.dart';

class SermonCard extends StatelessWidget {
  const SermonCard({
    super.key,
    required this.sermon,
    required this.isSelected,
    required this.isPlaying,
    required this.isFavorite,
    required this.isSaving,
    required this.wasSaved,
    required this.onTap,
    required this.onFavoriteTap,
    required this.onSaveTap,
  });

  final Sermon sermon;
  final bool isSelected;
  final bool isPlaying;
  final bool isFavorite;
  final bool isSaving;
  final bool wasSaved;
  final VoidCallback onTap;
  final VoidCallback onFavoriteTap;
  final VoidCallback onSaveTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: isSelected
              ? AppConstants.mintCardHighlight
              : Colors.white.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color:
                isSelected ? AppConstants.goldBorder : AppConstants.mintBorder,
            width: isSelected ? 1.6 : 1.0,
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: isSelected
                  ? const Color(0x308B1E2B)
                  : const Color(0x20000000),
              blurRadius: isSelected ? 10 : 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Column(
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          SizedBox(
                            width: 58,
                            height: 58,
                            child: Image.asset(
                              AppConstants.logoAsset,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                              errorBuilder: (_, __, ___) => Container(
                                decoration: const BoxDecoration(
                                  color: Color(0xFF3E6476),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.graphic_eq_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                            ),
                          ),
                          if (isSelected)
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.4),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: _MiniEqualizer(active: isPlaying),
                            ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          children: <Widget>[
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 220),
                              style: TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: isSelected
                                    ? AppConstants.maroon
                                    : Colors.black,
                                height: 1.35,
                              ),
                              child: Text(
                                sermon.title,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Divider(
                                height: 1.5,
                                thickness: 1.4,
                                color: isSelected
                                    ? AppConstants.maroon.withValues(alpha: 0.7)
                                    : AppConstants.cardDivider,
                              ),
                            ),
                            const Text(
                              AppConstants.cardSubtitle,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Tooltip(
                        message: AppConstants.saveTooltip,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: onSaveTap,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            child: _buildSaveBadge(),
                          ),
                        ),
                      ),
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: onFavoriteTap,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                isFavorite
                                    ? AppConstants.inFavorites
                                    : AppConstants.addToFavorites,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: isFavorite
                                      ? AppConstants.maroon
                                      : Colors.black87,
                                ),
                              ),
                              const SizedBox(width: 6),
                              AnimatedScale(
                                scale: isFavorite ? 1.15 : 1.0,
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOutBack,
                                child: Icon(
                                  Icons.bookmark_rounded,
                                  size: 20,
                                  color: isFavorite
                                      ? AppConstants.maroon
                                      : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSaveBadge() {
    if (isSaving) {
      return const Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: AppConstants.maroon,
            ),
          ),
          SizedBox(width: 6),
          Text(
            AppConstants.savingLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppConstants.maroon,
            ),
          ),
        ],
      );
    }
    if (wasSaved) {
      return const Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.check_circle_rounded,
            size: 18,
            color: Color(0xFF2E7D32),
          ),
          SizedBox(width: 5),
          Text(
            AppConstants.savedLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2E7D32),
            ),
          ),
        ],
      );
    }
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          Icons.download_rounded,
          size: 19,
          color: AppConstants.maroon,
        ),
        SizedBox(width: 4),
        Text(
          AppConstants.saveLabel,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppConstants.maroon,
          ),
        ),
      ],
    );
  }
}

class _MiniEqualizer extends StatefulWidget {
  const _MiniEqualizer({required this.active});

  final bool active;

  @override
  State<_MiniEqualizer> createState() => _MiniEqualizerState();
}

class _MiniEqualizerState extends State<_MiniEqualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    if (widget.active) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _MiniEqualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.active && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) {
      return const Icon(Icons.pause_rounded, color: Colors.white, size: 26);
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        final v = _controller.value;
        final h1 = 8 + (16 * v);
        final h2 = 22 - (12 * v);
        final h3 = 10 + (14 * (1 - v));
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            _bar(h1),
            const SizedBox(width: 3),
            _bar(h2),
            const SizedBox(width: 3),
            _bar(h3),
          ],
        );
      },
    );
  }

  Widget _bar(double height) {
    return Container(
      width: 4,
      height: height,
      decoration: BoxDecoration(
        color: AppConstants.gold,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
