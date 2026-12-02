import fs from 'fs';
import path from 'path';

const basePath = 'c:/Users/PC/Documents/allo_doctor (1)';

const targets = [
  { file: 'lib/pharmacy/pharma_wallet/pharma_wallet_widget.dart', role: 'pharmacie' },
  { file: 'lib/pharmacy/pharmacy_orders/pharmacy_orders_widget.dart', role: 'pharmacie' },
  { file: 'lib/pharmacy/pharma_chat_inbox_widget.dart', role: 'pharmacie' },
  { file: 'lib/pharmacy/chat/pharmacy_chat_inbox_page_widget.dart', role: 'pharmacie' },
  { file: 'lib/pharmacy/barcode_scanner/barcode_scanner_widget.dart', role: 'pharmacie' },
  { file: 'lib/pharmacy/assign_delivery/assign_delivery_widget.dart', role: 'pharmacie' },
  { file: 'lib/doctor/chat/doctor_chat_inbox_widget.dart', role: 'medecin' },
  { file: 'lib/doctor/teleconsultation/teleconsultation_widget.dart', role: 'medecin' },
  { file: 'lib/clinique/chat/clinique_chat_inbox_widget.dart', role: 'clinique' },
  { file: 'lib/livreur/chat/livreur_chat_inbox_widget.dart', role: 'livreur' },
  { file: 'lib/livreur/delivery_tracking/delivery_tracking_widget.dart', role: 'livreur' },
];

for (const t of targets) {
  const fullPath = path.join(basePath, t.file);
  let content = fs.readFileSync(fullPath, 'utf8');

  // Check if guardRole already present
  if (content.includes('guardRole(')) {
    console.log(`⏩ ${t.file} a déjà guardRole`);
    continue;
  }

  // Add import if not present
  if (!content.includes('/auth/role_guard.dart')) {
    content = "import '/auth/role_guard.dart';\n" + content;
  }

  // Inject into initState
  const superInitRegex = /super\.initState\(\);\r?\n/;
  if (superInitRegex.test(content)) {
    const replacement = `super.initState();\n    WidgetsBinding.instance.addPostFrameCallback((_) async {\n      await guardRole(context, '${t.role}');\n    });\n`;
    content = content.replace(superInitRegex, replacement);
    fs.writeFileSync(fullPath, content, 'utf8');
    console.log(`✅ ${t.file} -> guardRole('${t.role}') ajouté !`);
  } else {
    console.log(`⚠️ ${t.file} : 'super.initState()' non trouvé`);
  }
}

