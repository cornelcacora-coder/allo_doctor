/**
 * Fix compte coracornelca@gmail.com
 * - Supprime de la collection 'pharmacies'
 * - Supprime de la collection 'practitioners' si présent
 * - Garde intact dans 'users' avec role: patient
 */
import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { readFileSync, existsSync } from 'fs';
import { resolve, dirname } from 'path';
import { fileURLToPath } from 'url';

const __dirname = dirname(fileURLToPath(import.meta.url));

const possibleKeyPaths = [
  resolve(__dirname, 'serviceAccountKey.json'),
  resolve(__dirname, '..', 'serviceAccountKey.json'),
  resolve(__dirname, '..', 'firebase', 'serviceAccountKey.json'),
];

let keyPath = possibleKeyPaths.find(existsSync);
if (!keyPath) {
  console.error('❌ serviceAccountKey.json introuvable. Chemins testés:');
  possibleKeyPaths.forEach(p => console.error('  -', p));
  process.exit(1);
}

console.log('🔑 Clé trouvée:', keyPath);
const serviceAccount = JSON.parse(readFileSync(keyPath, 'utf8'));

initializeApp({ credential: cert(serviceAccount) });
const db = getFirestore();

const USER_ID = '22JLKVsacIenRctBZEIAYh8ShWs1';
const EMAIL = 'coracornelca@gmail.com';

async function fixAccount() {
  console.log(`\n🔍 Vérification du compte ${EMAIL} (${USER_ID})\n`);

  // 1. Vérifier dans users
  const userDoc = await db.collection('users').doc(USER_ID).get();
  if (userDoc.exists) {
    console.log('✅ users/', USER_ID, '→ role:', userDoc.data().role ?? 'non défini');
  } else {
    console.log('⚠️  Pas trouvé dans users');
  }

  // 2. Vérifier et supprimer de pharmacies
  const pharmacieDoc = await db.collection('pharmacies').doc(USER_ID).get();
  if (pharmacieDoc.exists) {
    console.log('⚠️  Trouvé dans pharmacies → Suppression...');
    await db.collection('pharmacies').doc(USER_ID).delete();
    console.log('✅ Supprimé de pharmacies');
  } else {
    console.log('✅ Pas dans pharmacies (rien à faire)');
  }

  // 3. Vérifier et supprimer de practitioners
  const practitionerDoc = await db.collection('practitioners').doc(USER_ID).get();
  if (practitionerDoc.exists) {
    console.log('⚠️  Trouvé dans practitioners → Suppression...');
    await db.collection('practitioners').doc(USER_ID).delete();
    console.log('✅ Supprimé de practitioners');
  } else {
    console.log('✅ Pas dans practitioners (rien à faire)');
  }

  // 4. Résumé final
  const userFinal = await db.collection('users').doc(USER_ID).get();
  console.log('\n📋 État final du compte:');
  console.log('  users →', userFinal.exists ? JSON.stringify(userFinal.data()) : 'absent');
  console.log('\n✅ Terminé! Le compte est maintenant uniquement patient.');
}

fixAccount().catch(err => {
  console.error('❌ Erreur:', err.message);
  process.exit(1);
});

