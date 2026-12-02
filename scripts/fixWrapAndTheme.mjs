import fs from 'fs';

// ─── 1. THEME TOGGLE BUTTON ───
const themeToggleContent = `import 'package:flutter/material.dart';
import '/main.dart';

/// Bouton compact permettant de basculer entre le mode Sombre et le mode Clair.
/// Uniquement une icône (soleil / lune) sans texte pour une intégration discrète.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({
    super.key,
    this.color,
    this.size = 20.0,
    this.onTap,
  });

  final Color? color;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultColor = isDark ? const Color(0xFFFFC107) : const Color(0xFF0F7A63);
    final iconColor = color ?? defaultColor;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          final targetMode = isDark ? ThemeMode.light : ThemeMode.dark;
          MyApp.of(context).setThemeMode(targetMode);
          if (onTap != null) onTap!();
        },
        child: Padding(
          padding: const EdgeInsets.all(4.0),
          child: Icon(
            isDark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
            key: ValueKey<bool>(isDark),
            size: size,
            color: iconColor,
          ),
        ),
      ),
    );
  }
}
`;
fs.writeFileSync('c:/Users/PC/Documents/allo_doctor (1)/lib/components/theme_toggle_button.dart', themeToggleContent, 'utf8');
console.log('✅ theme_toggle_button.dart mis à jour');

// ─── 2. HOME HUB WIDGET ───
const hubPath = 'c:/Users/PC/Documents/allo_doctor (1)/lib/patient/home_hub/home_hub_widget.dart';
let hub = fs.readFileSync(hubPath, 'utf8');

// Replace circle buttons row
const hubButtonsRegex = /Row\(\s*children:\s*\[\s*_buildCircleBtn\([^\]]+size:\s*19\.0\),\s*onTap:\s*\(\)\s*\{\},\s*\),\s*const\s*SizedBox\(width:\s*8\.0\),\s*_buildCircleBtn\(\s*child:\s*const NotificationBellWidget\(iconColor:\s*Color\(0xFF1A382C\),\s*size:\s*19\.0\),/m;

const hubButtonsReplacement = `Row(
                      children: [
                        _buildCircleBtn(
                          child: Icon(
                            Theme.of(context).brightness == Brightness.dark
                                ? Icons.wb_sunny_rounded
                                : Icons.nightlight_round,
                            color: Theme.of(context).brightness == Brightness.dark
                                ? const Color(0xFFFFC107)
                                : const Color(0xFF1A382C),
                            size: 19.0,
                          ),
                          onTap: () {
                            final isDark = Theme.of(context).brightness == Brightness.dark;
                            MyApp.of(context).setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
                          },
                        ),
                        const SizedBox(width: 8.0),
                        _buildCircleBtn(
                          child: const NotificationBellWidget(iconColor: Color(0xFF1A382C), size: 19.0),`;

if (hubButtonsRegex.test(hub)) {
  hub = hub.replace(hubButtonsRegex, hubButtonsReplacement);
  console.log('✅ Bouton thème interactif et coloré dans home_hub_widget.dart');
} else {
  // Try simpler replacement
  const simpleTarget = `_buildCircleBtn(child: const ThemeToggleButton(size: 19.0), onTap: () {}),`;
  if (hub.includes(simpleTarget)) {
    hub = hub.replace(simpleTarget, `_buildCircleBtn(
                          child: Icon(
                            Theme.of(context).brightness == Brightness.dark
                                ? Icons.wb_sunny_rounded
                                : Icons.nightlight_round,
                            color: Theme.of(context).brightness == Brightness.dark
                                ? const Color(0xFFFFC107)
                                : const Color(0xFF1A382C),
                            size: 19.0,
                          ),
                          onTap: () {
                            final isDark = Theme.of(context).brightness == Brightness.dark;
                            MyApp.of(context).setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
                          },
                        ),`);
    console.log('✅ Simple replacement réussi pour home_hub_widget.dart');
  } else {
    console.log('⚠️ hub buttons target non trouvé');
  }
}

// Update _buildCircleBtn helper
const circleBtnRegex = /static Widget _buildCircleBtn\(\{required Widget child, required VoidCallback onTap\}\)\s*\{\s*return GestureDetector\(\s*onTap:\s*onTap,\s*child:\s*Container\(\s*width:\s*36\.0,\s*height:\s*36\.0,\s*decoration:\s*const BoxDecoration\(\s*color:\s*Colors\.white,[\s\S]*?\),\s*alignment:\s*Alignment\.center,\s*child:\s*child,\s*\),\s*\);\s*\}/m;

const circleBtnReplacement = `static Widget _buildCircleBtn({required Widget child, required VoidCallback onTap}) {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return GestureDetector(
          onTap: onTap,
          child: Container(
            width: 36.0,
            height: 36.0,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E2D27) : Colors.white,
              shape: BoxShape.circle,
              boxShadow: const [BoxShadow(color: Color(0x18000000), blurRadius: 4.0, offset: Offset(0, 2))],
            ),
            alignment: Alignment.center,
            child: child,
          ),
        );
      },
    );
  }`;

if (circleBtnRegex.test(hub)) {
  hub = hub.replace(circleBtnRegex, circleBtnReplacement);
  console.log('✅ _buildCircleBtn adapté au mode sombre');
} else {
  console.log('⚠️ circleBtnRegex non trouvé');
}

fs.writeFileSync(hubPath, hub, 'utf8');

// ─── 3. DOCTOR LIST WIDGET ───
const docListPath = 'c:/Users/PC/Documents/allo_doctor (1)/lib/patient/doctor_list/doctor_list_widget.dart';
let docList = fs.readFileSync(docListPath, 'utf8');

// A. Remplacer les deux SingleChildScrollView horizontaux par des Wrap
const filtersRegex = /\/\/\s*───\s*1\.\s*FILTRES PRINCIPAUX[\s\S]*?\/\/\s*───\s*2\.\s*FILTRE HORIZONTAL PAR SPÉCIALITÉ MÉDICALE[\s\S]*?SingleChildScrollView\(\s*scrollDirection:\s*Axis\.horizontal,\s*child:\s*Row\(\s*children:\s*\[\s*'Toutes',[\s\S]*?\}\)\.toList\(\),\s*\),\s*\),/m;

const wrapReplacement = `// ─── 1. FILTRES PRINCIPAUX : WRAP MULTI-LIGNES SANS COUPURE ───
                                  Wrap(
                                    spacing: 8.0,
                                    runSpacing: 8.0,
                                    children: [
                                      _buildModeChip('Tous', Icons.person_outline, _selectedFilter == 'Tous'),
                                      _buildModeChip('Disponible', Icons.event_available_rounded, _selectedFilter == 'Disponible'),
                                      _buildModeChip('Domicile', Icons.home_outlined, _selectedFilter == 'Domicile'),
                                      _buildModeChip('Téléconsultation', Icons.videocam_outlined, _selectedFilter == 'Téléconsultation'),
                                    ],
                                  ),
                                  const SizedBox(height: 12.0),

                                  // ─── 2. FILTRE PAR SPÉCIALITÉ : WRAP MULTI-LIGNES PROFESSIONNEL ───
                                  Wrap(
                                    spacing: 6.0,
                                    runSpacing: 6.0,
                                    children: [
                                      'Toutes',
                                      'Généraliste',
                                      'Pédiatrie',
                                      'Cardiologie',
                                      'Ophtalmologie',
                                      'Gynécologie',
                                      'Dermatologie',
                                      'Dentiste',
                                    ].map((spec) {
                                      final isSelected = _selectedSpecialty == spec;
                                      return GestureDetector(
                                        onTap: () => safeSetState(() => _selectedSpecialty = spec),
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 150),
                                          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? const Color(0xFF0F7A63).withValues(alpha: 0.15)
                                                : FlutterFlowTheme.of(context).secondaryBackground,
                                            borderRadius: BorderRadius.circular(16.0),
                                            border: Border.all(
                                              color: isSelected
                                                  ? const Color(0xFF0F7A63)
                                                  : FlutterFlowTheme.of(context).alternate,
                                              width: isSelected ? 1.4 : 1.0,
                                            ),
                                          ),
                                          child: Text(
                                            spec,
                                            style: GoogleFonts.outfit(
                                              fontSize: 12.0,
                                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                              color: isSelected
                                                  ? const Color(0xFF0F7A63)
                                                  : FlutterFlowTheme.of(context).primaryText,
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),`;

if (filtersRegex.test(docList)) {
  docList = docList.replace(filtersRegex, wrapReplacement);
  console.log('✅ Filtres horizontaux convertis en Wrap adaptatif');
} else {
  console.log('⚠️ filtersRegex non trouvé, tentative avec regex plus souple...');
  const flexibleRegex = /SingleChildScrollView\(\s*scrollDirection:\s*Axis\.horizontal,\s*child:\s*Row\(\s*children:\s*\[\s*_buildModeChip\('Tous'[\s\S]*?\}\)\.toList\(\),\s*\),\s*\),/m;
  if (flexibleRegex.test(docList)) {
    docList = docList.replace(flexibleRegex, wrapReplacement);
    console.log('✅ flexibleRegex réussi pour doctor_list_widget.dart');
  } else {
    console.log('❌ flexibleRegex non trouvé non plus');
  }
}

// B. Mettre à jour _buildModeChip pour supporter le mode sombre et des dimensions parfaites
const modeChipRegex = /Widget _buildModeChip\(String label, IconData icon, bool isSelected\)\s*\{[\s\S]*?return GestureDetector\([\s\S]*?child:\s*AnimatedContainer\([\s\S]*?decoration:\s*BoxDecoration\(\s*color:\s*isSelected \? const Color\(0xFF0F7A63\) : Colors\.white,[\s\S]*?child:\s*Row\([\s\S]*?\}\);\s*\}/m;

const modeChipReplacement = `Widget _buildModeChip(String label, IconData icon, bool isSelected) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () => safeSetState(() => _selectedFilter = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 7.0),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF0F7A63)
              : FlutterFlowTheme.of(context).secondaryBackground,
          borderRadius: BorderRadius.circular(20.0),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF0F7A63)
                : (isDark ? const Color(0xFF2E3E38) : const Color(0xFFD6EAE0)),
            width: 1.3,
          ),
          boxShadow: isSelected
              ? const [
                  BoxShadow(
                    color: Color(0x280F7A63),
                    blurRadius: 6.0,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15.0,
              color: isSelected
                  ? Colors.white
                  : (isDark ? const Color(0xFF81B2A3) : const Color(0xFF0F7A63)),
            ),
            const SizedBox(width: 5.0),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected
                    ? Colors.white
                    : (isDark ? Colors.white : const Color(0xFF132A20)),
              ),
            ),
          ],
        ),
      ),
    );
  }`;

if (modeChipRegex.test(docList)) {
  docList = docList.replace(modeChipRegex, modeChipReplacement);
  console.log('✅ _buildModeChip mis à jour pour le mode sombre');
} else {
  console.log('⚠️ modeChipRegex non trouvé');
}

fs.writeFileSync(docListPath, docList, 'utf8');

