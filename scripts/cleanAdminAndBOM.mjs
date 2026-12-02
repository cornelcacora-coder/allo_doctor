import fs from 'fs';
import path from 'path';

// 1. Move lib/admin to .admin_backup outside lib
const adminDir = 'c:/Users/PC/Documents/allo_doctor (1)/lib/admin';
const backupDir = 'c:/Users/PC/Documents/allo_doctor (1)/.admin_backup';

if (fs.existsSync(adminDir)) {
  if (fs.existsSync(backupDir)) {
    fs.rmSync(backupDir, { recursive: true, force: true });
  }
  fs.renameSync(adminDir, backupDir);
  console.log('✅ lib/admin déplacé vers .admin_backup');
}

// 2. Remove BOM character 65279 from pharmacy_orders_widget.dart and any other modified file
const filesToClean = [
  'c:/Users/PC/Documents/allo_doctor (1)/lib/pharmacy/pharmacy_orders/pharmacy_orders_widget.dart',
  'c:/Users/PC/Documents/allo_doctor (1)/lib/pharmacy/pharma_wallet/pharma_wallet_widget.dart',
  'c:/Users/PC/Documents/allo_doctor (1)/lib/pharmacy/barcode_scanner/barcode_scanner_widget.dart',
  'c:/Users/PC/Documents/allo_doctor (1)/lib/pharmacy/assign_delivery/assign_delivery_widget.dart',
  'c:/Users/PC/Documents/allo_doctor (1)/lib/doctor/teleconsultation/teleconsultation_widget.dart'
];

for (const file of filesToClean) {
  if (fs.existsSync(file)) {
    let content = fs.readFileSync(file, 'utf8');
    // Strip BOM
    if (content.charCodeAt(0) === 0xFEFF) {
      content = content.slice(1);
    }
    // Remove any embedded BOM characters
    content = content.replace(/\uFEFF/g, '');
    fs.writeFileSync(file, content, { encoding: 'utf8' });
    console.log(`✅ Nettoyé BOM dans ${path.basename(file)}`);
  }
}

