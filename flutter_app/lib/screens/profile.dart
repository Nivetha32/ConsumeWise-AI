import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../providers.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HealthProfileProvider>();
    final profile = provider.profile;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Health Profile", style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
        backgroundColor: const Color(0xFF14B8A6),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Avatar Header ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF14B8A6), Color(0xFF0D9488)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(Icons.person, color: Colors.white, size: 36),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "Your Health Profile",
                    style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Personalize your AI risk analysis",
                    style: GoogleFonts.outfit(fontSize: 13, color: Colors.white70),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Basic Info ──
            _sectionCard(
              title: "Basic Information",
              icon: Icons.badge_outlined,
              child: Column(
                children: [
                  _dropdownRow(
                    label: "Age",
                    child: DropdownButton<int>(
                      isExpanded: true,
                      underline: const SizedBox.shrink(),
                      value: profile.age,
                      items: List.generate(100, (i) => i + 1)
                          .map((age) => DropdownMenuItem(value: age, child: Text("$age years")))
                          .toList(),
                      onChanged: (val) => context.read<HealthProfileProvider>().update((p) => p.age = val ?? p.age),
                    ),
                  ),
                  const Divider(height: 1),
                  _dropdownRow(
                    label: "Gender",
                    child: DropdownButton<Gender>(
                      isExpanded: true,
                      underline: const SizedBox.shrink(),
                      value: profile.gender,
                      items: Gender.values
                          .map((g) => DropdownMenuItem(
                              value: g,
                              child: Text(g.name[0].toUpperCase() + g.name.substring(1))))
                          .toList(),
                      onChanged: (val) => context.read<HealthProfileProvider>().update((p) => p.gender = val ?? p.gender),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Health Conditions ──
            _sectionCard(
              title: "Health Conditions",
              icon: Icons.favorite_border,
              child: Column(
                children: [
                  _switchTile(
                    title: "Diabetes",
                    subtitle: "Monitor sugar and carbohydrates",
                    icon: Icons.water_drop_outlined,
                    value: profile.hasDiabetes,
                    onChanged: (val) => context.read<HealthProfileProvider>().update((p) => p.hasDiabetes = val),
                  ),
                  const Divider(height: 1),
                  _switchTile(
                    title: "Hypertension",
                    subtitle: "Monitor sodium intake",
                    icon: Icons.monitor_heart_outlined,
                    value: profile.hasHypertension,
                    onChanged: (val) => context.read<HealthProfileProvider>().update((p) => p.hasHypertension = val),
                  ),
                  const Divider(height: 1),
                  _switchTile(
                    title: "Heart Disease",
                    subtitle: "Monitor fats and cholesterol",
                    icon: Icons.health_and_safety_outlined,
                    value: profile.hasHeartDisease,
                    onChanged: (val) => context.read<HealthProfileProvider>().update((p) => p.hasHeartDisease = val),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Allergies ──
            _sectionCard(
              title: "Allergies",
              icon: Icons.warning_amber_rounded,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ["Milk", "Eggs", "Wheat", "Soy", "Peanuts", "Tree Nuts", "Fish", "Shellfish"]
                    .map((allergen) {
                  final selected = profile.allergies.contains(allergen);
                  return FilterChip(
                    label: Text(allergen, style: GoogleFonts.outfit(fontSize: 13)),
                    selected: selected,
                    selectedColor: const Color(0xFFCCFBF1),
                    checkmarkColor: const Color(0xFF14B8A6),
                    backgroundColor: Colors.grey.shade100,
                    onSelected: (val) {
                      context.read<HealthProfileProvider>().update((p) {
                        if (val) {
                          p.allergies.add(allergen);
                        } else {
                          p.allergies.remove(allergen);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 16),

            // ── Dietary Goals ──
            _sectionCard(
              title: "Dietary Goals",
              icon: Icons.track_changes,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: DietaryGoal.values.map((goal) {
                  final selected = profile.dietaryGoals.contains(goal);
                  final label = goal.name.replaceAll("_", " ");
                  final formatted = "${label[0].toUpperCase()}${label.substring(1)}";
                  return FilterChip(
                    label: Text(formatted, style: GoogleFonts.outfit(fontSize: 13)),
                    selected: selected,
                    selectedColor: const Color(0xFFCCFBF1),
                    checkmarkColor: const Color(0xFF14B8A6),
                    backgroundColor: Colors.grey.shade100,
                    onSelected: (val) {
                      context.read<HealthProfileProvider>().update((p) {
                        if (val) {
                          p.dietaryGoals.add(goal);
                        } else {
                          p.dietaryGoals.remove(goal);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 24),

            // ── Save Button ──
            ElevatedButton.icon(
              icon: const Icon(Icons.save_outlined),
              label: Text("Save Profile", style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700)),
              onPressed: () async {
                await context.read<HealthProfileProvider>().save();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.white, size: 20),
                          const SizedBox(width: 10),
                          Text("Profile saved successfully!", style: GoogleFonts.outfit()),
                        ],
                      ),
                      backgroundColor: const Color(0xFF14B8A6),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF14B8A6),
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 2,
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({required String title, required IconData icon, required Widget child}) {
    return Card(
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: const Color(0xFF14B8A6), size: 20),
                const SizedBox(width: 8),
                Text(title, style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }

  Widget _dropdownRow({required String label, required Widget child}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(label, style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 16),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _switchTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      title: Row(
        children: [
          Icon(icon, color: const Color(0xFF14B8A6), size: 20),
          const SizedBox(width: 10),
          Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14)),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(left: 30),
        child: Text(subtitle, style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600)),
      ),
      value: value,
      activeColor: const Color(0xFF14B8A6),
      onChanged: onChanged,
    );
  }
}
