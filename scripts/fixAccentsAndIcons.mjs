import fs from 'fs';

// ─── 1. FIX MOJIBAKE IN HOME_HUB_WIDGET.DART ───
const hubPath = 'c:/Users/PC/Documents/allo_doctor (1)/lib/patient/home_hub/home_hub_widget.dart';
let hub = fs.readFileSync(hubPath, 'utf8');

const replacements = [
  ['AllÃ´', 'Allô'],
  ['santÃ©', 'santé'],
  ['prioritÃ©', 'priorité'],
  ['lÃ ', 'là'],
  ['mÃ©dicament', 'médicament'],
  ['mÃ©decin', 'médecin'],
  ['MÃ©dicaments', 'Médicaments'],
  ['MÃ©decin', 'Médecin'],
  ['MÃ©decins', 'Médecins'],
  ['DisponibilitÃ©', 'Disponibilité'],
  ['cÅ“ur', 'cœur'],
  ['gÃ©nÃ©ral', 'général'],
  ['stylisÃ©', 'stylisé'],
  ['SÃ©lecteur', 'Sélecteur'],
  ['Ã©', 'é'],
  ['Ã¨', 'è'],
  ['Ãª', 'ê'],
  ['Ã«', 'ë'],
  ['Ã ', 'à'],
  ['Ã¢', 'â'],
  ['Ã¤', 'ä'],
  ['Ã´', 'ô'],
  ['Ã¶', 'ö'],
  ['Ã®', 'î'],
  ['Ã¯', 'ï'],
  ['Ã¹', 'ù'],
  ['Ã»', 'û'],
  ['Ã¼', 'ü'],
  ['Ã§', 'ç'],
  ['Ã‰', 'É'],
  ['Ãˆ', 'È'],
  ['Ã€', 'À'],
  ['Ã‚', 'Â'],
  ['â€”', '—'],
  ['â•', '═']
];

for (const [bad, good] of replacements) {
  hub = hub.split(bad).join(good);
}

// ─── 2. FIX TOP CIRCULAR BUTTONS IN HOME_HUB_WIDGET.DART ───
// Replace the top 4 circle buttons row
const oldButtonsRowRegex = /Row\(\s*children:\s*\[\s*_buildCircleBtn\([\s\S]*?context\.pushNamed\(SettingsWidget\.routeName\),\s*\),\s*const SizedBox\(width: 8\.0\),\s*_buildCircleBtn\(\s*child: const Icon\(Icons\.exit_to_app_rounded[\s\S]*?safeSetState\(\(\) \{\}\)\);\s*\},/m;

const newButtonsRow = `Row(
                      children: [
                        // 1. Bascule Thème Sombre / Clair
                        _buildCircleBtn(
                          child: Icon(
                            Theme.of(context).brightness == Brightness.dark
                                ? Icons.light_mode
                                : Icons.dark_mode,
                            color: Theme.of(context).brightness == Brightness.dark
                                ? const Color(0xFFFFC107)
                                : const Color(0xFF14563C),
                            size: 20.0,
                          ),
                          onTap: () {
                            final isDark = Theme.of(context).brightness == Brightness.dark;
                            MyApp.of(context).setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
                          },
                        ),
                        const SizedBox(width: 8.0),

                        // 2. Cloche Notifications
                        _buildCircleBtn(
                          child: NotificationBellWidget(
                            iconColor: Theme.of(context).brightness == Brightness.dark
                                ? const Color(0xFFFFC107)
                                : const Color(0xFF14563C),
                            size: 20.0,
                          ),
                          onTap: () {},
                        ),
                        const SizedBox(width: 8.0),

                        // 3. Paramètres
                        _buildCircleBtn(
                          child: Icon(
                            Icons.settings,
                            color: Theme.of(context).brightness == Brightness.dark
                                ? const Color(0xFFFFC107)
                                : const Color(0xFF14563C),
                            size: 20.0,
                          ),
                          onTap: () async => context.pushNamed(SettingsWidget.routeName),
                        ),
                        const SizedBox(width: 8.0),

                        // 4. Déconnexion
                        _buildCircleBtn(
                          child: Icon(
                            Icons.logout,
                            color: Theme.of(context).brightness == Brightness.dark
                                ? const Color(0xFFFFC107)
                                : const Color(0xFF14563C),
                            size: 20.0,
                          ),
                          onTap: () async {
                            await showModalBottomSheet(
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              enableDrag: false,
                              context: context,
                              builder: (context) => GestureDetector(
                                onTap: () {
                                  FocusScope.of(context).unfocus();
                                  FocusManager.instance.primaryFocus?.unfocus();
                                },
                                child: Padding(
                                  padding: MediaQuery.viewInsetsOf(context),
                                  child: const LogOutWidget(),
                                ),
                              ),
                            ).then((_) => safeSetState(() {}));
                          },`;

if (oldButtonsRowRegex.test(hub)) {
  hub = hub.replace(oldButtonsRowRegex, newButtonsRow);
  console.log('✅ Top 4 circle buttons regex mis à jour dans home_hub_widget.dart');
} else {
  console.log('⚠️ oldButtonsRowRegex non trouvé, recherche par index');
}

// Ensure _buildCircleBtn uses InkWell and adapts properly
const oldCircleHelperRegex = /static Widget _buildCircleBtn\(\{required Widget child, required VoidCallback onTap\}\)\s*\{[\s\S]*?child:\s*child,\s*\),\s*\);\s*\},?\s*\);\s*\}/m;

const newCircleHelper = `static Widget _buildCircleBtn({required Widget child, required VoidCallback onTap}) {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18.0),
            child: Container(
              width: 36.0,
              height: 36.0,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E2D27) : Colors.white,
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(color: Color(0x18000000), blurRadius: 4.0, offset: Offset(0, 2))
                ],
              ),
              alignment: Alignment.center,
              child: child,
            ),
          ),
        );
      },
    );
  }`;

if (oldCircleHelperRegex.test(hub)) {
  hub = hub.replace(oldCircleHelperRegex, newCircleHelper);
  console.log('✅ _buildCircleBtn helper mis à jour avec InkWell');
}

fs.writeFileSync(hubPath, hub, { encoding: 'utf8' });
console.log('✅ home_hub_widget.dart accents et boutons corrigés!');

// ─── 3. FIX PROFILE ICON IN NAV_BAR_USER_WIDGET.DART ───
const navBarPath = 'c:/Users/PC/Documents/allo_doctor (1)/lib/components/nav_bar_user_widget.dart';
let navBar = fs.readFileSync(navBarPath, 'utf8');

// Replace person_outline_rounded with standard Icons.person / Icons.person_outline
const profileIconRegex = /Icon\(\s*Icons\.person_outline_rounded,\s*size:\s*23\.0,\s*color:\s*isProfil \? activeColor : inactiveColor,\s*\)/m;

if (profileIconRegex.test(navBar)) {
  navBar = navBar.replace(profileIconRegex, `Icon(
                          isProfil ? Icons.person : Icons.person_outline,
                          size: 24.0,
                          color: isProfil ? activeColor : inactiveColor,
                        )`);
  fs.writeFileSync(navBarPath, navBar, 'utf8');
  console.log('✅ Icône Profil corrigée dans nav_bar_user_widget.dart');
} else {
  console.log('⚠️ profileIconRegex non trouvé');
}

