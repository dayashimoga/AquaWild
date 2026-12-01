import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/audio_haptics_service.dart';
import '../../../core/services/bio_acoustic_synthesizer.dart';
import '../../../domain/models/hydration_biome.dart';
import '../../../domain/models/wildlife_catalog_v3.dart';
import '../../../domain/models/wildlife_species_v3.dart';
import '../../controllers/animal_habitat_controller.dart';
import '../../controllers/biome_controller.dart';
import '../../controllers/monetization_controller.dart';
import '../../controllers/wildlife_rotation_controller.dart';
import '../biomes/companion_avatar_renderer.dart';

enum _AlmanacFilter { all, discovered, birds, mammals, aquatic }

/// Virtualized, searchable 56-Species Wildlife Almanac & Conservation Field Guide.
/// Displays taxonomy filters, ecological facts, conservation status, audio calls,
/// supported gaits, and collection discovery stamps with RepaintBoundary isolation.
class WildlifeAlmanacSheet extends ConsumerStatefulWidget {
  const WildlifeAlmanacSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const WildlifeAlmanacSheet(),
    );
  }

  @override
  ConsumerState<WildlifeAlmanacSheet> createState() =>
      _WildlifeAlmanacSheetState();
}

class _WildlifeAlmanacSheetState extends ConsumerState<WildlifeAlmanacSheet> {
  final TextEditingController _searchController = TextEditingController();
  _AlmanacFilter _filter = _AlmanacFilter.all;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<WildlifeSpeciesEntry> _filterEntries(
    List<WildlifeSpeciesEntry> catalog,
    Set<String> discoveredIds,
  ) {
    final q = _query.trim().toLowerCase();
    return catalog.where((entry) {
      switch (_filter) {
        case _AlmanacFilter.all:
          break;
        case _AlmanacFilter.discovered:
          if (!discoveredIds.contains(entry.id)) return false;
          break;
        case _AlmanacFilter.birds:
          if (!entry.traits.isBird) return false;
          break;
        case _AlmanacFilter.mammals:
          if (entry.taxonomicClass != TaxonomicClass.mammal) return false;
          break;
        case _AlmanacFilter.aquatic:
          if (entry.taxonomicClass != TaxonomicClass.aquatic &&
              entry.taxonomicClass != TaxonomicClass.amphibian &&
              entry.taxonomicClass != TaxonomicClass.reptile) {
            return false;
          }
          break;
      }

      if (q.isEmpty) return true;
      return entry.animal.name.toLowerCase().contains(q) ||
          entry.animal.scientificName.toLowerCase().contains(q) ||
          entry.animal.nativeHabitat.toLowerCase().contains(q) ||
          entry.traits.conservationStatus.toLowerCase().contains(q);
    }).toList(growable: false);
  }

  Color _conservationColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('critically')) return const Color(0xFFFF5252);
    if (s.contains('endangered')) return const Color(0xFFFF8A65);
    if (s.contains('vulnerable')) return const Color(0xFFFFD54F);
    if (s.contains('near')) return const Color(0xFF4FC3F7);
    return const Color(0xFF69F0AE);
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(wildlifeCatalogProvider);
    final rotationState = ref.watch(wildlifeRotationProvider);
    final discoveredIds = rotationState.discoveredSpeciesIds;
    final filtered = _filterEntries(catalog, discoveredIds);
    final double completion =
        catalog.isEmpty ? 0.0 : (discoveredIds.length / catalog.length).clamp(0.0, 1.0);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1628).withValues(alpha: 0.98),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border.all(
          color: const Color(0xFF00E5FF).withValues(alpha: 0.35),
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Header + Close Button
            Row(
              children: [
                const Icon(Icons.menu_book_rounded, color: Color(0xFF00E5FF), size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Wildlife Almanac & Field Guide',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${discoveredIds.length} / ${catalog.length} Species Discovered',
                        style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close Almanac',
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Progress Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: completion,
                minHeight: 6,
                backgroundColor: Colors.white12,
                color: const Color(0xFF00E5FF),
              ),
            ),
            const SizedBox(height: 12),

            // Search Input
            TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search birds, animals, habitat, conservation...',
                hintStyle: const TextStyle(color: Colors.white54, fontSize: 12.5),
                prefixIcon: const Icon(Icons.search_rounded, color: Colors.white60, size: 19),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear Search',
                        icon: const Icon(Icons.clear_rounded, color: Colors.white54, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFF132642),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Colors.white12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Colors.white12),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Filter Pills
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All (${catalog.length})', _AlmanacFilter.all),
                  const SizedBox(width: 8),
                  _buildFilterChip('Discovered (${discoveredIds.length})', _AlmanacFilter.discovered),
                  const SizedBox(width: 8),
                  _buildFilterChip('Exotic Birds', _AlmanacFilter.birds),
                  const SizedBox(width: 8),
                  _buildFilterChip('Mammals', _AlmanacFilter.mammals),
                  const SizedBox(width: 8),
                  _buildFilterChip('Aquatic & Reptiles', _AlmanacFilter.aquatic),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Virtualized High-FPS Species List
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Text(
                        'No wildlife species match your current filter.',
                        style: TextStyle(color: Colors.white60, fontSize: 13),
                      ),
                    )
                  : ListView.builder(
                      cacheExtent: 320,
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final entry = filtered[index];
                        final isDiscovered = discoveredIds.contains(entry.id);
                        return _buildAlmanacCard(
                          context,
                          entry: entry,
                          isDiscovered: isDiscovered,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, _AlmanacFilter target) {
    final bool selected = _filter == target;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: selected ? Colors.black : Colors.white70,
          fontSize: 11,
          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
        ),
      ),
      selected: selected,
      selectedColor: const Color(0xFF00E5FF),
      backgroundColor: const Color(0xFF142744),
      side: BorderSide(
        color: selected ? const Color(0xFF00E5FF) : Colors.white12,
      ),
      onSelected: (_) {
        unawaited(AudioHapticsService.playTap());
        setState(() => _filter = target);
      },
    );
  }

  Widget _buildAlmanacCard(
    BuildContext context, {
    required WildlifeSpeciesEntry entry,
    required bool isDiscovered,
  }) {
    final statusColor = _conservationColor(entry.traits.conservationStatus);
    final biome = HydrationBiome.findById(entry.animal.habitatBiomeId);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF10213A).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDiscovered
              ? const Color(0xFF00E5FF).withValues(alpha: 0.35)
              : Colors.white12,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          unawaited(AudioHapticsService.playTap());
          _showSpeciesDetailDialog(context, entry, isDiscovered, biome);
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CompanionAvatarRenderer(
                animal: entry.animal,
                size: 54,
                showAura: isDiscovered,
                showBadge: false,
                animate: false,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.animal.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: isDiscovered
                                ? const Color(0xFF00E5FF).withValues(alpha: 0.16)
                                : Colors.white10,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isDiscovered ? 'DISCOVERED' : entry.rarity.name.toUpperCase(),
                            style: TextStyle(
                              color: isDiscovered
                                  ? const Color(0xFF00E5FF)
                                  : Colors.white60,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      entry.animal.scientificName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontStyle: FontStyle.italic,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            entry.traits.conservationStatus,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '• ${biome.name}',
                          style: const TextStyle(color: Colors.white54, fontSize: 10.5),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Play ${entry.animal.name} Call',
                icon: const Icon(
                  Icons.volume_up_rounded,
                  color: Color(0xFF00E5FF),
                  size: 19,
                ),
                onPressed: () {
                  unawaited(
                    ref.read(bioAcousticSynthesizerProvider).playSpeciesCall(entry.id),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSpeciesDetailDialog(
    BuildContext context,
    WildlifeSpeciesEntry entry,
    bool isDiscovered,
    HydrationBiome biome,
  ) {
    final monetization = ref.read(monetizationProvider);
    final userXp = ref.read(animalHabitatProvider).userXp;
    final bool canAdopt = monetization.isAnimalUnlocked(entry.id, userXp);
    final statusColor = _conservationColor(entry.traits.conservationStatus);

    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 420,
            maxHeight: MediaQuery.of(dialogContext).size.height * 0.85,
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF0C1A30).withValues(alpha: 0.98),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: const Color(0xFF00E5FF).withValues(alpha: 0.5)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CompanionAvatarRenderer(
                    animal: entry.animal,
                    size: 92,
                    showAura: true,
                    showBadge: true,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    entry.animal.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    entry.animal.scientificName,
                    style: const TextStyle(
                      color: Colors.white60,
                      fontStyle: FontStyle.italic,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      Chip(
                        backgroundColor: statusColor.withValues(alpha: 0.16),
                        label: Text(
                          entry.traits.conservationStatus,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Chip(
                        backgroundColor: const Color(0xFF162C4D),
                        label: Text(
                          'Habitat: ${entry.animal.nativeHabitat}',
                          style: const TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF132642),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ECOLOGICAL FACT & BEHAVIOR',
                          style: TextStyle(
                            color: Color(0xFF00E5FF),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          entry.traits.ecologicalFact,
                          style: const TextStyle(color: Colors.white, fontSize: 12.5, height: 1.4),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: entry.traits.supportedGaits
                              .map(
                                (g) => Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.white10,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    g.name.toUpperCase(),
                                    style: const TextStyle(color: Colors.white70, fontSize: 9.5),
                                  ),
                                ),
                              )
                              .toList(growable: false),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            unawaited(
                              ref.read(bioAcousticSynthesizerProvider).playSpeciesCall(entry.id),
                            );
                          },
                          icon: const Icon(Icons.volume_up_rounded, size: 17),
                          label: const Text('Hear Call', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00E5FF),
                            foregroundColor: Colors.black,
                          ),
                          onPressed: () {
                            if (canAdopt) {
                              ref.read(animalHabitatProvider.notifier).selectAnimal(entry.id);
                              ref.read(biomeProvider.notifier).selectBiome(biome.id);
                            } else {
                              ref.read(wildlifeRotationProvider.notifier).recordDiscovery(
                                    entry.id,
                                    source: EncounterDiscoverySource.manual,
                                  );
                            }
                            Navigator.of(dialogContext).pop();
                          },
                          icon: Icon(
                            canAdopt ? Icons.pets_rounded : Icons.verified_rounded,
                            size: 17,
                          ),
                          label: Text(
                            canAdopt
                                ? 'Adopt'
                                : (isDiscovered ? 'Discovered' : 'Stamp Note'),
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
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
}
