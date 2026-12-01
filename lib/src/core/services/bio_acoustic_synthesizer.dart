import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/wildlife_catalog_v3.dart';
import '../../domain/models/wildlife_species_v3.dart';

/// Waveform synthesis family driving deterministic cross-platform wildlife soundscapes.
enum BioAcousticWaveform {
  pureSine,
  harmonicChime,
  warmTrill,
  crispWhistle,
}

/// Parametric acoustic call recipe characterizing a species' natural voice.
class BioAcousticCallPreset {
  final String profileId;
  final String displayLabel;
  final double baseFrequencyHz;
  final double peakFrequencyHz;
  final int syllables;
  final int syllableDurationMs;
  final BioAcousticWaveform waveform;

  const BioAcousticCallPreset({
    required this.profileId,
    required this.displayLabel,
    required this.baseFrequencyHz,
    required this.peakFrequencyHz,
    required this.syllables,
    required this.syllableDurationMs,
    required this.waveform,
  });

  int get totalDurationMs => syllables * syllableDurationMs;
}

/// Pure-Dart 6-platform bio-acoustic synthesis engine producing species-specific
/// ADSR harmonic PCM buffers and safe tactile/system feedback without native audio plugins.
class BioAcousticSynthesizer {
  bool isMuted;
  Duration cooldown;
  DateTime? _lastPlayedAt;

  BioAcousticSynthesizer({
    this.isMuted = false,
    this.cooldown = const Duration(milliseconds: 350),
  });

  static const Map<String, BioAcousticCallPreset> _presets = {
    'soft_trill_squeak': BioAcousticCallPreset(
      profileId: 'soft_trill_squeak',
      displayLabel: 'Highland Trill',
      baseFrequencyHz: 520,
      peakFrequencyHz: 780,
      syllables: 2,
      syllableDurationMs: 110,
      waveform: BioAcousticWaveform.warmTrill,
    ),
    'zen_purr_click': BioAcousticCallPreset(
      profileId: 'zen_purr_click',
      displayLabel: 'Onsen Zen Purr',
      baseFrequencyHz: 240,
      peakFrequencyHz: 320,
      syllables: 2,
      syllableDurationMs: 130,
      waveform: BioAcousticWaveform.pureSine,
    ),
    'bubble_chime': BioAcousticCallPreset(
      profileId: 'bubble_chime',
      displayLabel: 'Cenote Bubble Chime',
      baseFrequencyHz: 680,
      peakFrequencyHz: 1020,
      syllables: 3,
      syllableDurationMs: 85,
      waveform: BioAcousticWaveform.harmonicChime,
    ),
    'macaw_canopy_call': BioAcousticCallPreset(
      profileId: 'macaw_canopy_call',
      displayLabel: 'Scarlet Canopy Call',
      baseFrequencyHz: 760,
      peakFrequencyHz: 1140,
      syllables: 2,
      syllableDurationMs: 140,
      waveform: BioAcousticWaveform.crispWhistle,
    ),
    'toucan_croak_trill': BioAcousticCallPreset(
      profileId: 'toucan_croak_trill',
      displayLabel: 'Treetop Toucan Clack',
      baseFrequencyHz: 420,
      peakFrequencyHz: 620,
      syllables: 3,
      syllableDurationMs: 90,
      waveform: BioAcousticWaveform.warmTrill,
    ),
    'toco_rattling_call': BioAcousticCallPreset(
      profileId: 'toco_rattling_call',
      displayLabel: 'Toco Bill Rattle',
      baseFrequencyHz: 390,
      peakFrequencyHz: 590,
      syllables: 3,
      syllableDurationMs: 95,
      waveform: BioAcousticWaveform.warmTrill,
    ),
    'kingfisher_pip_whistle': BioAcousticCallPreset(
      profileId: 'kingfisher_pip_whistle',
      displayLabel: 'Creek Pip Whistle',
      baseFrequencyHz: 1180,
      peakFrequencyHz: 1620,
      syllables: 2,
      syllableDurationMs: 80,
      waveform: BioAcousticWaveform.crispWhistle,
    ),
    'peacock_fanfare': BioAcousticCallPreset(
      profileId: 'peacock_fanfare',
      displayLabel: 'Monsoon Plume Fanfare',
      baseFrequencyHz: 640,
      peakFrequencyHz: 940,
      syllables: 2,
      syllableDurationMs: 160,
      waveform: BioAcousticWaveform.harmonicChime,
    ),
    'hummingbird_wing_hum': BioAcousticCallPreset(
      profileId: 'hummingbird_wing_hum',
      displayLabel: 'Nectar Wing Hum',
      baseFrequencyHz: 920,
      peakFrequencyHz: 1360,
      syllables: 3,
      syllableDurationMs: 70,
      waveform: BioAcousticWaveform.crispWhistle,
    ),
    'snowy_owl_hoot': BioAcousticCallPreset(
      profileId: 'snowy_owl_hoot',
      displayLabel: 'Tundra Twilight Hoot',
      baseFrequencyHz: 340,
      peakFrequencyHz: 410,
      syllables: 2,
      syllableDurationMs: 180,
      waveform: BioAcousticWaveform.pureSine,
    ),
    'owl_soft_trill': BioAcousticCallPreset(
      profileId: 'owl_soft_trill',
      displayLabel: 'Moonlit Barn Trill',
      baseFrequencyHz: 410,
      peakFrequencyHz: 540,
      syllables: 2,
      syllableDurationMs: 150,
      waveform: BioAcousticWaveform.warmTrill,
    ),
    'kakapo_deep_boom': BioAcousticCallPreset(
      profileId: 'kakapo_deep_boom',
      displayLabel: 'Fern Island Boom',
      baseFrequencyHz: 180,
      peakFrequencyHz: 240,
      syllables: 2,
      syllableDurationMs: 190,
      waveform: BioAcousticWaveform.pureSine,
    ),
    'crane_wetland_bugle': BioAcousticCallPreset(
      profileId: 'crane_wetland_bugle',
      displayLabel: 'Wetland Crown Bugle',
      baseFrequencyHz: 560,
      peakFrequencyHz: 840,
      syllables: 2,
      syllableDurationMs: 145,
      waveform: BioAcousticWaveform.harmonicChime,
    ),
    'dolphin_sonar_whistle': BioAcousticCallPreset(
      profileId: 'dolphin_sonar_whistle',
      displayLabel: 'Crystal Sonar Whistle',
      baseFrequencyHz: 980,
      peakFrequencyHz: 1480,
      syllables: 3,
      syllableDurationMs: 90,
      waveform: BioAcousticWaveform.crispWhistle,
    ),
    'narwhal_fjord_echo': BioAcousticCallPreset(
      profileId: 'narwhal_fjord_echo',
      displayLabel: 'Glacial Fjord Echo',
      baseFrequencyHz: 510,
      peakFrequencyHz: 790,
      syllables: 2,
      syllableDurationMs: 170,
      waveform: BioAcousticWaveform.harmonicChime,
    ),
  };

  /// Resolves the exact [BioAcousticCallPreset] for any v3.0 or plugin species ID.
  BioAcousticCallPreset resolvePreset(String speciesId) {
    final traits = WildlifeCatalogV3.findTraitSpec(speciesId);
    final exact = _presets[traits.acousticCallProfile];
    if (exact != null) return exact;

    switch (traits.taxonomicClass) {
      case TaxonomicClass.exoticBird:
        return BioAcousticCallPreset(
          profileId: traits.acousticCallProfile,
          displayLabel: 'Sanctuary Songbird Chirp',
          baseFrequencyHz: 840,
          peakFrequencyHz: 1220,
          syllables: 2,
          syllableDurationMs: 95,
          waveform: BioAcousticWaveform.crispWhistle,
        );
      case TaxonomicClass.aquatic:
      case TaxonomicClass.amphibian:
        return BioAcousticCallPreset(
          profileId: traits.acousticCallProfile,
          displayLabel: 'Current Acoustic Chime',
          baseFrequencyHz: 540,
          peakFrequencyHz: 810,
          syllables: 2,
          syllableDurationMs: 130,
          waveform: BioAcousticWaveform.harmonicChime,
        );
      case TaxonomicClass.reptile:
      case TaxonomicClass.mammal:
        return BioAcousticCallPreset(
          profileId: traits.acousticCallProfile,
          displayLabel: 'Warm Meadow Call',
          baseFrequencyHz: 360,
          peakFrequencyHz: 520,
          syllables: 2,
          syllableDurationMs: 125,
          waveform: BioAcousticWaveform.warmTrill,
        );
    }
  }

  /// Generates normalized `[-1.0, 1.0]` ADSR-shaped harmonic PCM samples for [speciesId].
  Float64List synthesizeWaveformPcm({
    required String speciesId,
    int sampleRate = 22050,
  }) {
    final preset = resolvePreset(speciesId);
    final safeRate = sampleRate.clamp(8000, 48000);
    final totalSamples = ((preset.totalDurationMs / 1000.0) * safeRate).round();
    final samples = Float64List(totalSamples);
    final samplesPerSyllable = (totalSamples / preset.syllables).floor().clamp(1, totalSamples);

    double phase = 0.0;
    for (int i = 0; i < totalSamples; i++) {
      final sylIdx = i % samplesPerSyllable;
      final tSyl = sylIdx / samplesPerSyllable;

      // Smooth cosine ADSR envelope preventing digital clicks
      final env = math.sin(tSyl * math.pi).clamp(0.0, 1.0);
      final freq = preset.baseFrequencyHz +
          (preset.peakFrequencyHz - preset.baseFrequencyHz) * math.sin(tSyl * math.pi);

      phase += (2.0 * math.pi * freq) / safeRate;
      final double fundamental = math.sin(phase);
      final double harmonic = switch (preset.waveform) {
        BioAcousticWaveform.pureSine => 0.0,
        BioAcousticWaveform.harmonicChime => 0.30 * math.sin(phase * 2.0),
        BioAcousticWaveform.warmTrill =>
          0.22 * math.sin(phase * 1.5) * math.sin(tSyl * math.pi * 6.0),
        BioAcousticWaveform.crispWhistle => 0.25 * math.sin(phase * 2.0) + 0.10 * math.sin(phase * 3.0),
      };

      samples[i] = ((fundamental * 0.72 + harmonic) * env).clamp(-1.0, 1.0);
    }
    return samples;
  }

  /// Dispatches a safe cross-platform call preview & tactile signature for [speciesId].
  /// Returns `false` if muted or suppressed by debounce cooldown.
  Future<bool> playSpeciesCall(String speciesId) async {
    if (isMuted) return false;
    final now = DateTime.now();
    if (_lastPlayedAt != null && now.difference(_lastPlayedAt!) < cooldown) {
      return false;
    }
    _lastPlayedAt = now;

    final traits = WildlifeCatalogV3.findTraitSpec(speciesId);
    try {
      await SystemSound.play(SystemSoundType.click);
      if (traits.isBird) {
        await HapticFeedback.selectionClick();
      } else if (traits.taxonomicClass == TaxonomicClass.aquatic) {
        await HapticFeedback.lightImpact();
      } else {
        await HapticFeedback.mediumImpact();
      }
    } catch (_) {
      // Safe graceful fallback on headless/Web environments
    }
    return true;
  }
}

/// Shared Riverpod provider managing bio-acoustic wildlife synthesis across screens.
final bioAcousticSynthesizerProvider = Provider<BioAcousticSynthesizer>((ref) {
  return BioAcousticSynthesizer();
});
