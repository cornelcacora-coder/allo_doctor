// Jeton Agora d'une téléconsultation, délivré seulement au patient ou au médecin
// d'un rendez-vous confirmé, le jour du rendez-vous.
//
// Variables d'environnement (Vercel → Settings → Environment Variables) :
//   AGORA_APP_ID                 identifiant de l'application Agora
//   AGORA_APP_CERTIFICATE        certificat Agora (régénéré, jamais dans le code)
//   FIREBASE_SERVICE_ACCOUNT     contenu JSON d'une clé de compte de service Firebase (nouvelle)
const { RtcTokenBuilder, RtcRole } = require('agora-token');
const admin = require('firebase-admin');

const ALLOWED_ORIGINS = [
  'https://allo-doctor-app-92745.web.app',
  'https://allo-doctor-app-92745.firebaseapp.com',
];
const EXPIRE_SECONDS = 2 * 3600;
// Fenêtre d'accès. « appointment_date » est le jour à 00 h (sans l'heure) :
// la salle reste donc ouverte toute la journée, avec une marge avant et après.
const BEFORE_MS = 2 * 3600 * 1000;
const AFTER_MS = 30 * 3600 * 1000;

function initAdmin() {
  if (admin.apps.length) return true;
  const raw = process.env.FIREBASE_SERVICE_ACCOUNT;
  if (!raw) return false;
  admin.initializeApp({ credential: admin.credential.cert(JSON.parse(raw)) });
  return true;
}

function toMillis(v) {
  if (!v) return null;
  if (typeof v.toMillis === 'function') return v.toMillis();
  const t = Date.parse(v);
  return Number.isNaN(t) ? null : t;
}

module.exports = async (req, res) => {
  const origin = req.headers.origin || '';
  if (ALLOWED_ORIGINS.includes(origin) || origin.endsWith('.vercel.app')) {
    res.setHeader('Access-Control-Allow-Origin', origin);
    res.setHeader('Vary', 'Origin');
  }
  res.setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type');
  res.setHeader('Access-Control-Allow-Methods', 'POST, OPTIONS');
  res.setHeader('Cache-Control', 'no-store');
  if (req.method === 'OPTIONS') return res.status(204).end();
  if (req.method !== 'POST') return res.status(405).json({ error: 'method' });

  const appId = process.env.AGORA_APP_ID;
  const certificate = process.env.AGORA_APP_CERTIFICATE;
  // Serveur pas encore configuré : l'app garde temporairement l'ancien mode.
  if (!appId || !certificate || !initAdmin()) {
    return res.status(503).json({ error: 'not_configured' });
  }

  try {
    const auth = (req.headers.authorization || '').replace(/^Bearer /, '');
    if (!auth) return res.status(401).json({ error: 'auth' });
    const user = await admin.auth().verifyIdToken(auth);

    const body = typeof req.body === 'string' ? JSON.parse(req.body || '{}') : (req.body || {});
    const apptId = String(body.appointmentId || '');
    if (!/^[A-Za-z0-9_-]{1,128}$/.test(apptId)) return res.status(400).json({ error: 'appointment' });

    const snap = await admin.firestore().collection('appointments').doc(apptId).get();
    if (!snap.exists) return res.status(404).json({ error: 'appointment' });
    const a = snap.data();

    const uid = user.uid;
    const party = [a.patient_id, a.patient_uid, a.doctor_id, a.doctor_uid].includes(uid);
    if (!party) return res.status(403).json({ error: 'not_party' });
    if (a.status !== 'confirmed') return res.status(403).json({ error: 'not_confirmed' });

    const when = toMillis(a.appointment_date) ?? toMillis(a.date_time);
    const now = Date.now();
    if (when !== null && (now < when - BEFORE_MS || now > when + AFTER_MS)) {
      return res.status(403).json({ error: 'outside_window' });
    }

    const channel = `appt_${apptId}`;
    const expire = Math.floor(now / 1000) + EXPIRE_SECONDS;
    const token = RtcTokenBuilder.buildTokenWithUid(appId, certificate, channel, 0, RtcRole.PUBLISHER, expire, expire);
    return res.status(200).json({ token, channel });
  } catch (e) {
    return res.status(401).json({ error: 'auth' });
  }
};
