import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/audio_haptics_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/family_profile_models.dart';
import '../../controllers/family_profiles_controller.dart';

/// Multi-Profile Household Sanctuary Switcher, Age-Adaptive Goal Creator
/// (Kid/Teen/Adult/Senior scientific formulas), and SHA-256 Guardian PIN Lock UI.
class FamilyProfileSwitcherSheet extends ConsumerStatefulWidget {
  const FamilyProfileSwitcherSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const FamilyProfileSwitcherSheet(),
    );
  }

  @override
  ConsumerState<FamilyProfileSwitcherSheet> createState() =>
      _FamilyProfileSwitcherSheetState();
}

class _FamilyProfileSwitcherSheetState
    extends ConsumerState<FamilyProfileSwitcherSheet> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _verifyPinController = TextEditingController();

  FamilyAgeGroup _selectedAgeGroup = FamilyAgeGroup.kid;
  double _weightKg = FamilyAgeGroup.kid.defaultWeightKg;
  bool _showAddMemberForm = false;
  bool _showPinManager = false;
  String? _pendingSwitchTargetId;

  @override
  void dispose() {
    _nameController.dispose();
    _pinController.dispose();
    _verifyPinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final familyState = ref.watch(familyProfilesProvider);
    final notifier = ref.read(familyProfilesProvider.notifier);
    final active = familyState.activeProfile;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1E36).withValues(alpha: 0.97),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(
          color: AppColors.cyanPrimary.withValues(alpha: 0.35),
          width: 1.5,
        ),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Header
            Row(
              children: [
                const Expanded(
                  child: Text(
                    '👨‍👩‍👧‍👦 Family Sanctuary Profiles',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close Profiles',
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),

            // Active profile & COPPA kid safeguard banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF162D4C),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Color(active.avatarAccentHex).withValues(alpha: 0.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${active.ageGroup.iconEmoji} ${active.displayName} (${active.ageGroup.label})',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.cyanPrimary.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${active.dailyTargetMl} ml/day',
                          style: const TextStyle(
                            color: AppColors.cyanPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (active.enforcesKidPrivacyLock) ...[
                    const SizedBox(height: 6),
                    const Text(
                      '🛡️ Kid Privacy Guard: Zero caffeine & local-only AI heuristics active.',
                      style: TextStyle(
                        color: Color(0xFF80CBC4),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            if (familyState.errorMessage != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF5252).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFFF5252).withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  familyState.errorMessage!,
                  style: const TextStyle(
                    color: Color(0xFFFF8A80),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],

            // Pending PIN challenge when leaving protected Kid Sanctuary
            if (_pendingSwitchTargetId != null) ...[
              const SizedBox(height: 12),
              _buildPinPromptCard(notifier),
            ],

            const SizedBox(height: 14),
            const Text(
              'Household Members',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            // Profiles List
            ...familyState.members.map(
              (member) => _buildMemberTile(context, familyState, notifier, member),
            ),

            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  icon: Icon(
                    _showAddMemberForm ? Icons.remove : Icons.person_add_alt_1,
                    size: 16,
                  ),
                  label: Text(
                    _showAddMemberForm ? 'Hide Creator' : 'Add Member',
                  ),
                  onPressed: () {
                    setState(() => _showAddMemberForm = !_showAddMemberForm);
                  },
                ),
                OutlinedButton.icon(
                  icon: Icon(
                    familyState.hasGuardianPin
                        ? Icons.lock_rounded
                        : Icons.lock_open_rounded,
                    size: 16,
                    color: const Color(0xFFFFB703),
                  ),
                  label: Text(
                    familyState.hasGuardianPin
                        ? 'Guardian PIN Active'
                        : 'Set Guardian PIN',
                  ),
                  onPressed: () {
                    setState(() => _showPinManager = !_showPinManager);
                  },
                ),
              ],
            ),

            if (_showAddMemberForm) ...[
              const SizedBox(height: 12),
              _buildAddMemberCard(notifier),
            ],

            if (_showPinManager) ...[
              const SizedBox(height: 12),
              _buildPinManagerCard(familyState, notifier),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMemberTile(
    BuildContext context,
    FamilyProfilesState familyState,
    FamilyProfilesNotifier notifier,
    FamilyMemberProfile member,
  ) {
    final isSelected = member.id == familyState.activeProfileId;
    return Semantics(
      button: true,
      selected: isSelected,
      label:
          'Switch to ${member.displayName}, ${member.ageGroup.label} profile, ${member.dailyTargetMl} milliliters daily goal',
      child: InkWell(
        onTap: () {
          AudioHapticsService.playTap();
          if (isSelected) return;
          if (familyState.isPinRequiredToSwitchOut) {
            setState(() => _pendingSwitchTargetId = member.id);
          } else {
            unawaited(notifier.switchProfile(member.id));
          }
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.cyanPrimary.withValues(alpha: 0.14)
                : const Color(0xFF132440),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? AppColors.cyanPrimary : Colors.white12,
            ),
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${member.ageGroup.iconEmoji} ${member.displayName}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    '${member.ageGroup.label} (${member.ageGroup.ageRangeLabel}) • ${member.dailyTargetMl} ml/day',
                    style: const TextStyle(color: Colors.white60, fontSize: 11),
                  ),
                ],
              ),
              if (isSelected)
                const Text(
                  '✓ Active',
                  style: TextStyle(
                    color: AppColors.cyanPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                )
              else if (member.enforcesKidPrivacyLock)
                const Text(
                  '🛡️ Kid Safe',
                  style: TextStyle(
                    color: Color(0xFF80CBC4),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPinPromptCard(FamilyProfilesNotifier notifier) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2B4A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFB703).withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '🔐 Enter Guardian PIN to switch profile',
            style: TextStyle(
              color: Color(0xFFFFB703),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _verifyPinController,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 6,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: '4–6 Digit Guardian PIN',
              counterText: '',
              isDense: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.end,
            children: [
              TextButton(
                onPressed: () {
                  setState(() {
                    _pendingSwitchTargetId = null;
                    _verifyPinController.clear();
                  });
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final target = _pendingSwitchTargetId;
                  if (target == null) return;
                  final ok = await notifier.switchProfile(
                    target,
                    guardianPin: _verifyPinController.text.trim(),
                  );
                  if (ok && mounted) {
                    setState(() {
                      _pendingSwitchTargetId = null;
                      _verifyPinController.clear();
                    });
                  }
                },
                child: const Text('Unlock & Switch'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAddMemberCard(FamilyProfilesNotifier notifier) {
    final previewMl =
        _selectedAgeGroup.calculateDailyTargetMl(weightKg: _weightKg);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF132746),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'New Household Profile',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _nameController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Profile Name',
              hintText: 'e.g. Maya or Grandpa Sam',
              isDense: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: FamilyAgeGroup.values.map((group) {
              final selected = group == _selectedAgeGroup;
              return ChoiceChip(
                label: Text('${group.iconEmoji} ${group.label}'),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    _selectedAgeGroup = group;
                    _weightKg = group.defaultWeightKg;
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Text(
            'Body Weight: ${_weightKg.round()} kg → Formula Target: $previewMl ml/day',
            style: const TextStyle(
              color: AppColors.cyanPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          Slider(
            value: _weightKg,
            min: 14,
            max: 130,
            divisions: 58,
            label: '${_weightKg.round()} kg',
            onChanged: (v) => setState(() => _weightKg = v),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.cyanPrimary,
              foregroundColor: Colors.black,
            ),
            onPressed: () async {
              final created = await notifier.addFamilyMember(
                displayName: _nameController.text.trim(),
                ageGroup: _selectedAgeGroup,
                weightKg: _weightKg,
              );
              if (created != null && mounted) {
                _nameController.clear();
                setState(() => _showAddMemberForm = false);
              }
            },
            child: const Text(
              'Create Profile',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPinManagerCard(
    FamilyProfilesState familyState,
    FamilyProfilesNotifier notifier,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF132746),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            familyState.hasGuardianPin
                ? 'Update or Remove Guardian PIN'
                : 'Protect Kid Profiles with Guardian PIN',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _pinController,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 6,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: '4–6 Digit Guardian PIN',
              counterText: '',
              isDense: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.end,
            children: [
              if (familyState.hasGuardianPin)
                TextButton(
                  onPressed: () async {
                    final ok =
                        await notifier.clearGuardianPin(_pinController.text);
                    if (ok && mounted) {
                      _pinController.clear();
                      setState(() => _showPinManager = false);
                    }
                  },
                  child: const Text('Remove PIN'),
                ),
              ElevatedButton(
                onPressed: () async {
                  final ok = await notifier.setGuardianPin(_pinController.text);
                  if (ok && mounted) {
                    _pinController.clear();
                    setState(() => _showPinManager = false);
                  }
                },
                child: const Text('Save PIN'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
