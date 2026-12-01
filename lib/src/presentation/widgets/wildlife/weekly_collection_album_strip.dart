import 'dart:async';
import 'dart:ui' show PathMetric;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/audio_haptics_service.dart';
import '../../../domain/models/wildlife_catalog_v3.dart';
import '../../../domain/models/wildlife_rotation_models.dart';
import '../../../domain/models/wildlife_species_v3.dart';
import '../../controllers/wildlife_rotation_controller.dart';
import '../biomes/companion_avatar_renderer.dart';
import 'rare_sighting_celebration_modal.dart';
import 'wildlife_almanac_sheet.dart';

/// Custom painter rendering crisp dotted-border silhouette placeholders for uncollected
/// future weekday slots matching the "You're collecting animals." editorial reference.
class _DashedSlotBorderPainter extends CustomPainter {
  final Color borderColor;

  const _DashedSlotBorderPainter({required this.borderColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
      const Radius.circular(10),
    );
    final path = Path()..addRRect(rrect);

    const double dashLength = 4.0;
    const double gapLength = 3.5;
    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final double next = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedSlotBorderPainter oldDelegate) =>
      oldDelegate.borderColor != borderColor;
}

/// Editorial Monday-to-Sunday illustrated wildlife album inspired directly by the
/// "You're collecting animals." benchmark strip with illustrated critters and dotted future slots.
class WeeklyCollectionAlbumStrip extends ConsumerWidget {
  final WeeklyCollectionAlbum? overrideAlbum;
  final bool useEditorialCreamSurface;

  const WeeklyCollectionAlbumStrip({
    super.key,
    this.overrideAlbum,
    this.useEditorialCreamSurface = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final album =
        overrideAlbum ?? ref.watch(wildlifeRotationProvider).weeklyAlbum;
    final theme = Theme.of(context);
    final bool lightSurface =
        useEditorialCreamSurface || theme.brightness == Brightness.light;

    final Color cardBg = lightSurface
        ? const Color(0xFFF7F2E7)
        : const Color(0xFF0E1F3A).withValues(alpha: 0.86);
    final Color primaryText =
        lightSurface ? const Color(0xFF1F1A17) : Colors.white;
    final Color italicAccent =
        lightSurface ? const Color(0xFF8C3B2B) : const Color(0xFF00E5FF);
    final Color subtleText =
        lightSurface ? const Color(0xFF5D534B) : Colors.white70;
    final Color baselineColor =
        lightSurface ? const Color(0xFFD5CCB8) : Colors.white12;
    final Color dashColor =
        lightSurface ? const Color(0xFF7B7065) : Colors.white38;

    return Semantics(
      label:
          "You're collecting animals weekly album: ${album.collectedCount} of ${album.slots.length} days collected",
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: lightSurface
                ? const Color(0xFFE0D7C5)
                : const Color(0xFF00E5FF).withValues(alpha: 0.25),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Editorial Title Row ("You're collecting animals.") + X / 7 Pill
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: TextStyle(
                        color: primaryText,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                      children: [
                        const TextSpan(text: "You're "),
                        TextSpan(
                          text: 'collecting',
                          style: TextStyle(
                            color: italicAccent,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const TextSpan(text: ' animals.'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: italicAccent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${album.collectedCount} / ${album.slots.length}',
                    style: TextStyle(
                      color: italicAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  constraints: const BoxConstraints.tightFor(width: 30, height: 30),
                  padding: EdgeInsets.zero,
                  tooltip: 'Open Wildlife Almanac',
                  icon: Icon(
                    Icons.menu_book_rounded,
                    size: 18,
                    color: italicAccent,
                  ),
                  onPressed: () {
                    unawaited(AudioHapticsService.playTap());
                    WildlifeAlmanacSheet.show(context);
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Monday–Sunday Illustrated Row with Baseline Rule
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(album.slots.length, (idx) {
                  final slot = album.slots[idx];
                  final WildlifeSpeciesEntry? entry = slot.isCollected
                      ? WildlifeCatalogV3.tryFindEntry(slot.speciesId!)
                      : null;

                  return Padding(
                    padding: EdgeInsets.only(
                      right: idx < album.slots.length - 1 ? 10.0 : 0.0,
                    ),
                    child: _buildDaySlot(
                      context,
                      slot: slot,
                      entry: entry,
                      subtleText: subtleText,
                      baselineColor: baselineColor,
                      dashColor: dashColor,
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDaySlot(
    BuildContext context, {
    required WeeklyCollectionStamp slot,
    required WildlifeSpeciesEntry? entry,
    required Color subtleText,
    required Color baselineColor,
    required Color dashColor,
  }) {
    final bool hasCritter = entry != null;

    return Semantics(
      label: hasCritter
          ? '${slot.weekdayLabel}: Collected ${entry.animal.name}'
          : '${slot.weekdayLabel}: Empty collector slot',
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          unawaited(AudioHapticsService.playTap());
          if (hasCritter) {
            RareSightingCelebrationModal.show(
              context,
              encounter: SanctuaryEncounterEvent(
                milestonePercent: 100,
                species: entry,
                discoverySource: slot.discoverySource,
                triggeredAt: slot.earnedAt ?? DateTime.now(),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                duration: const Duration(seconds: 2),
                content: Text(
                  'Hydrate on ${slot.weekdayLabel} to collect a new wildlife visitor!',
                ),
              ),
            );
          }
        },
        child: SizedBox(
          width: 58,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasCritter)
                CompanionAvatarRenderer(
                  animal: entry.animal,
                  size: 54,
                  showAura: false,
                  showBadge: false,
                  isUnlocked: true,
                  animate: false,
                )
              else
                SizedBox(
                  width: 48,
                  height: 54,
                  child: CustomPaint(
                    painter: _DashedSlotBorderPainter(borderColor: dashColor),
                    child: Center(
                      child: Icon(
                        Icons.pets_rounded,
                        size: 16,
                        color: dashColor.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              Container(
                width: 58,
                height: 1.2,
                color: baselineColor,
              ),
              const SizedBox(height: 4),
              Text(
                slot.weekdayLabel,
                style: TextStyle(
                  color: subtleText,
                  fontSize: 11,
                  fontWeight: hasCritter ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
