/**
 * seedTestAppointments.js
 * Ajoute des rendez-vous de test dans Firestore pour les comptes
 * clinique, médecin et banque de sang existants.
 */

const path = require('path');
const admin = require('firebase-admin');
const { getFirestore, Timestamp } = require('firebase-admin/firestore');

// ─── Init Firebase Admin ──────────────────────────────────────────────────────
const serviceAccount = require(path.join(__dirname, '..', 'firebase', 'serviceAccountKey.json'));
const app = admin.initializeApp({ credential: admin.cert(serviceAccount) });
const db = getFirestore(app);

// ─── Helpers ──────────────────────────────────────────────────────────────────
const ts = (date) => Timestamp.fromDate(date);

function addDays(date, days) {
  const d = new Date(date);
  d.setDate(d.getDate() + days);
  return d;
}

function dayStr(date) {
  const y = date.getFullYear();
  const m = String(date.getMonth() + 1).padStart(2, '0');
  const d = String(date.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

// ─── Patients de test (fictifs pour le provider, sans polluer la vue patient) ──
const TEST_PATIENTS = [
  { name: 'Amadou Diallo', uid: 'test_pat_001', photo: '' },
  { name: 'Fatima Koné',   uid: 'test_pat_002', photo: '' },
  { name: 'Jean-Marc Bah', uid: 'test_pat_003', photo: '' },
  { name: 'Mariama Sow',   uid: 'test_pat_004', photo: '' },
  { name: 'Ibrahim Camara',uid: 'test_pat_005', photo: '' },
];

const MOTIFS = [
  'Consultation générale', 'Suivi diabète', 'Douleurs abdominales',
  'Contrôle tension', 'Fièvre persistante', 'Bilan sanguin',
  'Renouvellement ordonnance', 'Douleurs articulaires',
];

const TYPES = ['clinique', 'teleconsultation', 'domicile'];

function randomItem(arr) { return arr[Math.floor(Math.random() * arr.length)]; }

// Dates de test
const now = new Date();
const mondayThisWeek = new Date(now);
mondayThisWeek.setDate(now.getDate() - (now.getDay() === 0 ? 6 : now.getDay() - 1));
mondayThisWeek.setHours(8, 0, 0, 0);

const DATES = [
  // Semaine courante (Lun -> Ven)
  addDays(mondayThisWeek, 0),
  addDays(mondayThisWeek, 1),
  addDays(mondayThisWeek, 2),
  addDays(mondayThisWeek, 3),
  addDays(mondayThisWeek, 4),
  // Semaine passée
  addDays(mondayThisWeek, -7),
  addDays(mondayThisWeek, -5),
  // Ce mois (hors semaine courante)
  new Date(now.getFullYear(), now.getMonth(), 2, 9, 0),
  new Date(now.getFullYear(), now.getMonth(), 5, 10, 30),
  new Date(now.getFullYear(), now.getMonth(), 18, 14, 0),
  // Mois précédents de l'année
  new Date(now.getFullYear(), 0, 15, 11, 0),
  new Date(now.getFullYear(), 1, 20, 9, 30),
  new Date(now.getFullYear(), 2, 10, 15, 0),
];

async function scanAccounts() {
  console.log('\n🔍 Recherche des comptes existants dans Firestore...\n');

  // Scanner users
  const usersSnap = await db.collection('users').get();
  const allUsers = usersSnap.docs.map(d => ({ uid: d.id, ...d.data() }));

  const clinics = [];
  const doctors = [];
  const bloodBanks = [];

  for (const u of allUsers) {
    const role = (u.role || u.user_role || u.type || '').toString().toLowerCase();
    const name = u.display_name || u.displayName || u.nom || u.name || u.email || u.uid;

    if (role.includes('clinic') || role.includes('clinique')) {
      clinics.push({ uid: u.uid, name, role: 'clinique' });
    } else if (role.includes('medecin') || role.includes('doctor') || role.includes('docteur')) {
      doctors.push({ uid: u.uid, name, role: 'medecin' });
    } else if (role.includes('blood') || role.includes('sang') || role.includes('banque')) {
      bloodBanks.push({ uid: u.uid, name, role: 'banque_sang' });
    }
  }

  // Scanner aussi clinics / practitioners / blood_banks collections
  try {
    const cSnap = await db.collection('clinics').get();
    for (const d of cSnap.docs) {
      if (!clinics.some(c => c.uid === d.id)) {
        clinics.push({ uid: d.id, name: d.data().name || d.data().clinic_name || 'Clinique', role: 'clinique' });
      }
    }
  } catch (_) {}

  try {
    const pSnap = await db.collection('practitioners').get();
    for (const d of pSnap.docs) {
      if (!doctors.some(c => c.uid === d.id)) {
        doctors.push({ uid: d.id, name: d.data().name || d.data().display_name || 'Docteur', role: 'medecin' });
      }
    }
  } catch (_) {}

  try {
    const bSnap = await db.collection('blood_banks').get();
    for (const d of bSnap.docs) {
      if (!bloodBanks.some(c => c.uid === d.id)) {
        bloodBanks.push({ uid: d.id, name: d.data().name || 'Banque de Sang', role: 'banque_sang' });
      }
    }
  } catch (_) {}

  console.log(`Cliniques trouvées (${clinics.length}):`, clinics.map(c => `${c.name} (${c.uid})`));
  console.log(`Médecins trouvés (${doctors.length}):`, doctors.map(d => `${d.name} (${d.uid})`));
  console.log(`Banques de sang trouvées (${bloodBanks.length}):`, bloodBanks.map(b => `${b.name} (${b.uid})`));

  return { clinics, doctors, bloodBanks, allUsers };
}

async function seedForAccount(account) {
  const batch = db.batch();
  let count = 0;

  for (const date of DATES) {
    const patient = randomItem(TEST_PATIENTS);
    const motif = randomItem(MOTIFS);
    const type = randomItem(TYPES);
    const isPast = date < now;
    const status = isPast ? randomItem(['completed', 'confirmed']) : 'pending';

    const aptDate = new Date(date);
    aptDate.setHours(8 + Math.floor(Math.random() * 8), [0, 15, 30, 45][Math.floor(Math.random() * 4)], 0, 0);

    const docRef = db.collection('appointments').doc();
    batch.set(docRef, {
      clinic_uid: account.role === 'clinique' ? account.uid : '',
      doctor_uid: account.role === 'medecin' ? account.uid : '',
      blood_bank_uid: account.role === 'banque_sang' ? account.uid : '',
      provider_type: account.role,
      provider_name: account.name,

      patient_uid: patient.uid,
      patient_name: patient.name,
      patient_photo: '',

      appointment_date: ts(aptDate),
      day: dayStr(aptDate),
      symptoms: motif,
      motif: motif,
      consult_mode: type,
      appointment_type: type,
      status: status,

      created_at: ts(new Date()),
      is_test_data: true,
    });
    count++;
  }

  await batch.commit();
  console.log(`  ✅ ${count} RDV injectés pour ${account.name} [${account.role}] (${account.uid})`);
}

async function main() {
  const { clinics, doctors, bloodBanks, allUsers } = await scanAccounts();

  const accountsToSeed = [...clinics, ...doctors, ...bloodBanks];

  if (accountsToSeed.length === 0) {
    console.log('Aucun compte spécifique trouvé avec ces rôles. Affichage de tous les rôles trouvés:');
    allUsers.forEach(u => console.log(`  UID: ${u.uid} | Role: ${u.role} | Name: ${u.display_name || u.email}`));
    return;
  }

  console.log(`\n🚀 Injection des rendez-vous pour ${accountsToSeed.length} compte(s)...\n`);
  for (const acc of accountsToSeed) {
    await seedForAccount(acc);
  }

  console.log('\n🎉 Tout est prêt ! Les données de test sont en place.');
}

main().catch(console.error);
