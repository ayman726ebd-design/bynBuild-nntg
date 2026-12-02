import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../models/sermon.dart';
import '../services/audio_controller.dart';
import '../services/audio_files.dart';

class BottomPlayerPanel extends StatefulWidget {
  const BottomPlayerPanel({
    super.key,
    required this.audioController,
    required this.audioFiles,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onSaveTap,
  });

  final AudioController audioController;
  final AudioFiles audioFiles;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback onSaveTap;

  @override
  State<BottomPlayerPanel> createState() => _BottomPlayerPanelState();
}

class _BottomPlayerPanelState extends State<BottomPlayerPanel> {
  double? _draggingMs;

  String _formatDuration(Duration d) {
    final totalSeconds = d.inSeconds < 0 ? 0 : d.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$mm:$ss';
    }
    return '$mm:$ss';
  }

  String _speedLabel(double speed) {
    if (speed == speed.roundToDouble()) {
      return '${speed.toInt()}x';
    }
    return '${speed}x';
  }

  @override
  Widget build(BuildContext context) {
    final audioController = widget.audioController;
    final audioFiles = widget.audioFiles;
    final Sermon? sermon = audioController.currentSermon;
    if (sermon == null) return const SizedBox.shrink();

    final Duration duration = audioController.duration;
    final Duration position = audioController.position;

    final double maxMs = duration.inMilliseconds > 0
        ? duration.inMilliseconds.toDouble()
        : 1.0;
    final double currentMs = (_draggingMs ?? position.inMilliseconds.toDouble())
        .clamp(0.0, maxMs);
    final Duration displayPos = Duration(milliseconds: currentMs.round());

    final bool isSaving = audioFiles.isSaving(sermon.n);
    final bool wasSaved = audioFiles.wasSaved(sermon.n);
    final Duration? sleepRemaining = audioController.sleepTimerRemaining;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 4, 10, 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppConstants.mintPlayerBg.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.92),
          width: 1.5,
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 14,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Directionality(
            textDirection: TextDirection.ltr,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Row(
                children: <Widget>[
                  _TimePill(text: _formatDuration(displayPos)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 4,
                        activeTrackColor: AppConstants.maroon,
                        inactiveTrackColor: const Color(0xFFD6E6D9),
                        thumbColor: AppConstants.maroon,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 7,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 14,
                        ),
                      ),
                      child: Slider(
                        min: 0.0,
                        max: maxMs,
                        value: currentMs,
                        onChanged: duration > Duration.zero
                            ? (v) => setState(() => _draggingMs = v)
                            : null,
                        onChangeEnd: duration > Duration.zero
                            ? (v) {
                                setState(() => _draggingMs = null);
                                audioController.seek(
                                  Duration(milliseconds: v.round()),
                                );
                              }
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _TimePill(text: _formatDuration(duration)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              SizedBox(
                width: 40,
                height: 40,
                child: Image.asset(
                  AppConstants.logoAsset,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: widget.onToggleFavorite,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                tooltip: widget.isFavorite
                    ? AppConstants.inFavorites
                    : AppConstants.addToFavorites,
                icon: AnimatedScale(
                  scale: widget.isFavorite ? 1.15 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    widget.isFavorite
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: AppConstants.maroon,
                    size: 26,
                  ),
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  transitionBuilder: (child, anim) =>
                      FadeTransition(opacity: anim, child: child),
                  child: Text(
                    sermon.title,
                    key: ValueKey<int>(sermon.n),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppConstants.maroon,
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: widget.onSaveTap,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                tooltip: AppConstants.saveTooltip,
                icon: isSaving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppConstants.maroon,
                        ),
                      )
                    : Icon(
                        wasSaved
                            ? Icons.check_circle_rounded
                            : Icons.download_rounded,
                        color: wasSaved
                            ? const Color(0xFF2E7D32)
                            : AppConstants.maroon,
                        size: 26,
                      ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFD2E8D6),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: <Widget>[
                  _SmallControlButton(
                    icon: _repeatIcon(audioController.repeatMode),
                    active: audioController.repeatMode != SermonRepeatMode.off,
                    tooltip: _repeatTooltip(audioController.repeatMode),
                    onTap: audioController.cycleRepeatMode,
                  ),
                  _SmallControlButton(
                    icon: Icons.replay_10_rounded,
                    tooltip: 'ترجيع 10 ثوانٍ',
                    onTap: () => audioController.seekBySeconds(-10),
                  ),
                  _SmallControlButton(
                    icon: Icons.skip_previous_rounded,
                    tooltip: 'السابق',
                    onTap: audioController.playPrevious,
                  ),
                  _PlayPauseButton(
                    isPlaying: audioController.isPlaying,
                    isBuffering: audioController.isBuffering,
                    onTap: audioController.togglePlayPause,
                  ),
                  _SmallControlButton(
                    icon: Icons.skip_next_rounded,
                    tooltip: 'التالي',
                    onTap: audioController.playNext,
                  ),
                  _SmallControlButton(
                    icon: Icons.forward_10_rounded,
                    tooltip: 'تقديم 10 ثوانٍ',
                    onTap: () => audioController.seekBySeconds(10),
                  ),
                  _TextControlButton(
                    label: _speedLabel(audioController.speed),
                    active: audioController.speed != 1.0,
                    tooltip: 'سرعة التشغيل',
                    onTap: audioController.cycleSpeed,
                  ),
                  _SleepTimerButton(
                    remaining: sleepRemaining,
                    onSelected: audioController.setSleepTimer,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _repeatIcon(SermonRepeatMode mode) {
    switch (mode) {
      case SermonRepeatMode.off:
        return Icons.repeat_rounded;
      case SermonRepeatMode.one:
        return Icons.repeat_one_rounded;
      case SermonRepeatMode.all:
        return Icons.repeat_on_rounded;
    }
  }

  String _repeatTooltip(SermonRepeatMode mode) {
    switch (mode) {
      case SermonRepeatMode.off:
        return 'انتقال تلقائي للتالي';
      case SermonRepeatMode.one:
        return 'تكرار الخطبة الحالية';
      case SermonRepeatMode.all:
        return 'تكرار القائمة كاملة';
    }
  }
}

class _TimePill extends StatelessWidget {
  const _TimePill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F6F6),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Colors.black87,
        ),
      ),
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({
    required this.isPlaying,
    required this.isBuffering,
    required this.onTap,
  });

  final bool isPlaying;
  final bool isBuffering;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: isPlaying ? 1.05 : 1.0,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      child: Material(
        color: AppConstants.gold,
        shape: const CircleBorder(
          side: BorderSide(color: Colors.white, width: 2.5),
        ),
        elevation: isPlaying ? 6 : 3,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 48,
            height: 48,
            child: isBuffering
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(
                      strokeWidth: 2.6,
                      color: Colors.white,
                    ),
                  )
                : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: Icon(
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      key: ValueKey<bool>(isPlaying),
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _SmallControlButton extends StatelessWidget {
  const _SmallControlButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: active ? AppConstants.maroon : Colors.white,
          shape: BoxShape.circle,
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x1E000000),
              blurRadius: 3,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 32,
              height: 32,
              child: Icon(
                icon,
                size: 18,
                color: active ? Colors.white : AppConstants.maroon,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TextControlButton extends StatelessWidget {
  const _TextControlButton({
    required this.label,
    required this.tooltip,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: active ? AppConstants.maroon : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x1E000000),
              blurRadius: 3,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Container(
              height: 32,
              constraints: const BoxConstraints(minWidth: 34),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              alignment: Alignment.center,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: active ? Colors.white : AppConstants.maroon,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SleepTimerButton extends StatelessWidget {
  const _SleepTimerButton({
    required this.remaining,
    required this.onSelected,
  });

  final Duration? remaining;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    final bool active = remaining != null;
    final int minsLeft =
        remaining == null ? 0 : (remaining!.inSeconds / 60).ceil();

    return PopupMenuButton<int>(
      tooltip: 'مؤقت النوم',
      onSelected: (value) => onSelected(value == 0 ? null : value),
      itemBuilder: (_) => <PopupMenuEntry<int>>[
        ...AudioController.sleepTimerOptionsMinutes.map(
          (m) => PopupMenuItem<int>(
            value: m,
            child: Text('إيقاف بعد $m دقيقة'),
          ),
        ),
        if (active)
          const PopupMenuItem<int>(
            value: 0,
            child: Text('إلغاء المؤقت'),
          ),
      ],
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: active ? AppConstants.maroon : Colors.white,
          shape: BoxShape.circle,
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x1E000000),
              blurRadius: 3,
              offset: Offset(0, 1),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: active
            ? Text(
                '${minsLeft}m',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              )
            : const Icon(
                Icons.bedtime_outlined,
                size: 18,
                color: AppConstants.maroon,
              ),
      ),
    );
  }
}
