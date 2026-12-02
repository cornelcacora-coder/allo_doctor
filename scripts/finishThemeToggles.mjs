import fs from 'fs';

// home_hub
let hub = fs.readFileSync('c:/Users/PC/Documents/allo_doctor (1)/lib/patient/home_hub/home_hub_widget.dart', 'utf8');
if (!hub.includes('theme_toggle_button.dart')) {
  hub = "import '/components/theme_toggle_button.dart';\n" + hub;
}
hub = hub.replace(/_buildCircleBtn\(\s*child:\s*const NotificationBellWidget\(iconColor:\s*Color\(0xFF1A382C\),\s*size:\s*19\.0\),/,
  `_buildCircleBtn(child: const ThemeToggleButton(size: 19.0), onTap: () {}),
                          const SizedBox(width: 8.0),
                          _buildCircleBtn(child: const NotificationBellWidget(iconColor: Color(0xFF1A382C), size: 19.0),`
);
fs.writeFileSync('c:/Users/PC/Documents/allo_doctor (1)/lib/patient/home_hub/home_hub_widget.dart', hub, 'utf8');
console.log('✅ Hub done');

// home_doctor
let doc = fs.readFileSync('c:/Users/PC/Documents/allo_doctor (1)/lib/doctor/home_doctor/home_doctor_widget.dart', 'utf8');
if (!doc.includes('theme_toggle_button.dart')) {
  doc = "import '/components/theme_toggle_button.dart';\n" + doc;
}
doc = doc.replace(/NotificationBellWidget\(\s*iconColor:\s*FlutterFlowTheme\.of\(context\)\.onPrimary,\s*size:\s*24\.0,\s*\),/,
  `ThemeToggleButton(color: FlutterFlowTheme.of(context).onPrimary, size: 24.0),
                        const SizedBox(width: 10.0),
                        NotificationBellWidget(iconColor: FlutterFlowTheme.of(context).onPrimary, size: 24.0),`
);
fs.writeFileSync('c:/Users/PC/Documents/allo_doctor (1)/lib/doctor/home_doctor/home_doctor_widget.dart', doc, 'utf8');
console.log('✅ Doc done');

