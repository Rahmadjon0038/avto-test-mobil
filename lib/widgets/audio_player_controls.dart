import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../l10n/app_strings.dart';

const _skip = Duration(seconds: 5);
const _bars = [38, 62, 84, 52, 96, 70, 44, 78, 100, 66, 48, 88, 58, 74, 40, 92, 64, 50, 80, 56, 34];

/// Musiqa pleyeriga o'xshash boshqaruv: to'lqin, vaqt chizig'i, katta play/pause
/// va 5 soniyaga orqaga/oldinga tugmalari.
class AudioPlayerControls extends StatefulWidget {
  const AudioPlayerControls({
    super.key,
    required this.playing,
    required this.loading,
    required this.position,
    required this.duration,
    required this.onToggle,
    required this.onSeek,
  });

  final bool playing;
  final bool loading;
  final Duration position;
  final Duration duration;
  final VoidCallback onToggle;
  final ValueChanged<Duration> onSeek;

  @override
  State<AudioPlayerControls> createState() => _AudioPlayerControlsState();
}

class _AudioPlayerControlsState extends State<AudioPlayerControls> with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncWave();
  }

  @override
  void didUpdateWidget(AudioPlayerControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncWave();
  }

  void _syncWave() {
    final animate = widget.playing && !MediaQuery.disableAnimationsOf(context);
    if (animate && !_wave.isAnimating) {
      _wave.repeat();
    } else if (!animate && _wave.isAnimating) {
      _wave.stop();
      _wave.value = 0;
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  String _clock(Duration value) =>
      '${value.inMinutes}:${(value.inSeconds % 60).toString().padLeft(2, '0')}';

  void _seekBy(Duration offset) {
    final target = widget.position + offset;
    widget.onSeek(
      target < Duration.zero
          ? Duration.zero
          : target > widget.duration
          ? widget.duration
          : target,
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Mavzu almashganda qayta chizilsin.
    final strings = AppStrings.of(context);
    final total = widget.duration.inMilliseconds;
    final progress = total == 0 ? 0.0 : (widget.position.inMilliseconds / total).clamp(0.0, 1.0).toDouble();
    final timeStyle = TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textMuted);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: SizedBox(
            height: 64,
            child: AnimatedBuilder(
              animation: _wave,
              builder: (context, _) => Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < _bars.length; i++)
                    Container(
                      width: 6,
                      height:
                          _bars[i] *
                          0.64 *
                          (_wave.isAnimating ? 1 - 0.45 * math.sin(math.pi * ((_wave.value + (i % 7) * 0.13) % 1)) : 1),
                      decoration: BoxDecoration(
                        color: (i + 0.5) / _bars.length <= progress ? AppColors.primary : AppColors.border,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 7,
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.border,
            thumbColor: AppColors.primary,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
          ),
          child: Slider(
            value: progress,
            onChanged: total == 0
                ? null
                : (value) => widget.onSeek(Duration(milliseconds: (total * value).round())),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_clock(widget.position), style: timeStyle),
              Text(_clock(widget.duration), style: timeStyle),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _round(
              size: 56,
              color: AppColors.surfaceSoft,
              label: strings.t('audio_back'),
              onTap: () => _seekBy(-_skip),
              child: Icon(Icons.replay_5_rounded, size: 32, color: AppColors.text),
            ),
            const SizedBox(width: 28),
            _round(
              size: 80,
              color: AppColors.primary,
              label: strings.t(widget.playing ? 'audio_pause' : 'audio_play'),
              onTap: widget.onToggle,
              child: widget.loading
                  ? const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                    )
                  : Icon(
                      widget.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 48,
                      color: Colors.white,
                    ),
            ),
            const SizedBox(width: 28),
            _round(
              size: 56,
              color: AppColors.surfaceSoft,
              label: strings.t('audio_forward'),
              onTap: () => _seekBy(_skip),
              child: Icon(Icons.forward_5_rounded, size: 32, color: AppColors.text),
            ),
          ],
        ),
      ],
    );
  }

  Widget _round({
    required double size,
    required Color color,
    required String label,
    required VoidCallback onTap,
    required Widget child,
  }) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: color,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(width: size, height: size, child: Center(child: child)),
        ),
      ),
    );
  }
}
