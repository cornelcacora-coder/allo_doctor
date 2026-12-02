import fs from 'fs';

// 1. home_hub_widget.dart
const hubPath = 'c:/Users/PC/Documents/allo_doctor (1)/lib/patient/home_hub/home_hub_widget.dart';
let hub = fs.readFileSync(hubPath, 'utf8');
if (!hub.includes('theme_toggle_button.dart')) {
  hub = "import '/components/theme_toggle_button.dart';\n" + hub;
}
const hubTarget = `_buildCircleBtn(
                            child: const NotificationBellWidget(iconColor: Color(0xFF1A382C), size: 19.0),`;
const hubReplacement = `_buildCircleBtn(
                            child: const ThemeToggleButton(size: 19.0),
                            onTap: () {},
                          ),
                          const SizedBox(width: 8.0),
                          _buildCircleBtn(
                            child: const NotificationBellWidget(iconColor: Color(0xFF1A382C), size: 19.0),`;
if (hub.includes(hubTarget)) {
  hub = hub.replace(hubTarget, hubReplacement);
  fs.writeFileSync(hubPath, hub, 'utf8');
  console.log('✅ ThemeToggleButton ajouté dans home_hub_widget.dart');
}

// 2. home_doctor_widget.dart
const docHomePath = 'c:/Users/PC/Documents/allo_doctor (1)/lib/doctor/home_doctor/home_doctor_widget.dart';
let docHome = fs.readFileSync(docHomePath, 'utf8');
if (!docHome.includes('theme_toggle_button.dart')) {
  docHome = "import '/components/theme_toggle_button.dart';\n" + docHome;
}
const docHomeTarget = `NotificationBellWidget(
                          iconColor: FlutterFlowTheme.of(context).onPrimary,
                          size: 24.0,`;
const docHomeReplacement = `ThemeToggleButton(
                          color: FlutterFlowTheme.of(context).onPrimary,
                          size: 24.0,
                        ),
                        const SizedBox(width: 10.0),
                        NotificationBellWidget(
                          iconColor: FlutterFlowTheme.of(context).onPrimary,
                          size: 24.0,`;
if (docHome.includes(docHomeTarget)) {
  docHome = docHome.replace(docHomeTarget, docHomeReplacement);
  fs.writeFileSync(docHomePath, docHome, 'utf8');
  console.log('✅ ThemeToggleButton ajouté dans home_doctor_widget.dart');
}

// 3. home_pharmacy_widget.dart
const pharmaHomePath = 'c:/Users/PC/Documents/allo_doctor (1)/lib/pharmacy/home_pharmacy/home_pharmacy_widget.dart';
let pharmaHome = fs.readFileSync(pharmaHomePath, 'utf8');
if (!pharmaHome.includes('theme_toggle_button.dart')) {
  pharmaHome = "import '/components/theme_toggle_button.dart';\n" + pharmaHome;
}
const pharmaTarget = `NotificationBellWidget(iconColor: FlutterFlowTheme.of(context).onPrimary, size: 24.0),`;
const pharmaReplacement = `ThemeToggleButton(color: FlutterFlowTheme.of(context).onPrimary, size: 24.0),
                        const SizedBox(width: 8.0),
                        NotificationBellWidget(iconColor: FlutterFlowTheme.of(context).onPrimary, size: 24.0),`;
if (pharmaHome.includes(pharmaTarget)) {
  pharmaHome = pharmaHome.replace(pharmaTarget, pharmaReplacement);
  fs.writeFileSync(pharmaHomePath, pharmaHome, 'utf8');
  console.log('✅ ThemeToggleButton ajouté dans home_pharmacy_widget.dart');
}

// 4. home_clinique_widget.dart
const clinicHomePath = 'c:/Users/PC/Documents/allo_doctor (1)/lib/clinique/home_clinique/home_clinique_widget.dart';
let clinicHome = fs.readFileSync(clinicHomePath, 'utf8');
if (!clinicHome.includes('theme_toggle_button.dart')) {
  clinicHome = "import '/components/theme_toggle_button.dart';\n" + clinicHome;
}
const clinicTarget = `// ─── BOUTONS ACTIONS (PARAMÈTRES & DÉCONNEXION) ───
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    onTap: () => context.pushNamed(SettingsWidget.routeName),`;
const clinicReplacement = `// ─── BOUTONS ACTIONS (PARAMÈTRES & DÉCONNEXION) ───
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ThemeToggleButton(color: Colors.white, size: 22.0),
                  const SizedBox(width: 8.0),
                  InkWell(
                    onTap: () => context.pushNamed(SettingsWidget.routeName),`;
if (clinicHome.includes(clinicTarget)) {
  clinicHome = clinicHome.replace(clinicTarget, clinicReplacement);
  fs.writeFileSync(clinicHomePath, clinicHome, 'utf8');
  console.log('✅ ThemeToggleButton ajouté dans home_clinique_widget.dart');
} else {
  // Try regex
  const regexClinic = /Row\(\s*mainAxisSize:\s*MainAxisSize\.min,\s*children:\s*\[\s*InkWell\(\s*onTap:\s*\(\)\s*=>\s*context\.pushNamed\(SettingsWidget\.routeName\),/;
  if (regexClinic.test(clinicHome)) {
    clinicHome = clinicHome.replace(regexClinic, `Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ThemeToggleButton(color: Colors.white, size: 22.0),
                  const SizedBox(width: 8.0),
                  InkWell(
                    onTap: () => context.pushNamed(SettingsWidget.routeName),`);
    fs.writeFileSync(clinicHomePath, clinicHome, 'utf8');
    console.log('✅ ThemeToggleButton regex ajouté dans home_clinique_widget.dart');
  }
}

