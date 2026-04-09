import 'package:flutter/material.dart';
import '../../features/notifications/data/app_sound_service.dart';
import '../../core/theme/app_colors.dart';

/// زر معاينة صوت (أذان أو أذكار): يعرض أيقونة تشغيل أو إيقاف حسب الحالة، والضغط يبدّل بين التشغيل والإيقاف.
class PlayStopSoundButton extends StatelessWidget {
  const PlayStopSoundButton({
    super.key,
    required this.sourceId,
    required this.onPlay,
    this.size = 32,
    this.tooltip,
  });

  /// معرف المصدر (مثل adhanSourceId(m.id) أو adhkarSourceId(s.id)) لربط الأيقونة بالعنصر الحالي.
  final String sourceId;
  /// يُستدعى عند الضغط للتشغيل (عندما لا يكون هذا المصدر هو المشغّل حالياً).
  final VoidCallback onPlay;
  final double size;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final service = AppSoundService.instance;
    return ValueListenableBuilder<({bool isPlaying, String? sourceId})>(
      valueListenable: service.playState,
      builder: (context, state, _) {
        final isThisPlaying = state.isPlaying && state.sourceId == sourceId;
        return IconButton(
          onPressed: () {
            if (isThisPlaying) {
              service.stop();
            } else {
              onPlay();
            }
          },
          icon: Icon(
            isThisPlaying ? Icons.stop_circle_rounded : Icons.play_circle_outline_rounded,
            color: AppColors.primary,
            size: size,
          ),
          tooltip: tooltip,
        );
      },
    );
  }
}
