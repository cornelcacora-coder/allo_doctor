// Paiement MTN MoMo (Collections) d'une commande de pharmacie.
// Seul ce serveur écrit « payé » : les règles Firestore l'interdisent à l'application.
//
// Variables d'environnement (Vercel → Settings → Environment Variables) :
//   MOMO_SUBSCRIPTION_KEY     clé « Collections » de momodeveloper.mtn.com
//   MOMO_API_USER             identifiant d'utilisateur API (scripts/momo-sandbox-user.js)
//   MOMO_API_KEY              clé de cet utilisateur API
//   MOMO_TARGET_ENV           « sandbox » (défaut, argent fictif) ou « mtncongo » (réel)
//   MOMO_BASE_URL             facultatif : adresse fournie par MTN pour la production
//   FIREBASE_SERVICE_ACCOUNT  contenu JSON d'une clé de compte de service Firebase
const crypto = require('crypto');
const admin = require('firebase-admin');

const ALLOWED_ORIGINS = [
  'https://allo-doctor-app-92745.web.app',
  'https://allo-doctor-app-92745.firebaseapp.com',
];
// Au-delà, une demande inconnue de MTN est considérée comme jamais partie.
const LOST_AFTER_MS = 2 * 60 * 1000;

const TARGET = process.env.MOMO_TARGET_ENV || 'sandbox';
const TEST = TARGET === 'sandbox';
const BASE = process.env.MOMO_BASE_URL
  || (TEST ? 'https://sandbox.momodeveloper.mtn.com' : 'https://proxy.momoapi.mtn.com');
const CURRENCY = TEST ? 'EUR' : 'XAF'; // le bac à sable MTN n'accepte que l'euro

function initAdmin() {
  if (admin.apps.length) return true;
  const raw = process.env.FIREBASE_SERVICE_ACCOUNT;
  if (!raw) return false;
  admin.initializeApp({ credential: admin.credential.cert(JSON.parse(raw)) });
  return true;
}

class Refused extends Error {
  constructor(status, code) {
    super(code);
    this.status = status;
    this.code = code;
  }
}

async function mtnToken() {
  const basic = Buffer.from(`${process.env.MOMO_API_USER}:${process.env.MOMO_API_KEY}`).toString('base64');
  const r = await fetch(`${BASE}/collection/token/`, {
    method: 'POST',
    headers: { Authorization: `Basic ${basic}`, 'Ocp-Apim-Subscription-Key': process.env.MOMO_SUBSCRIPTION_KEY },
  });
  if (!r.ok) throw new Refused(502, 'mtn_auth');
  return (await r.json()).access_token;
}

function mtnHeaders(token, extra) {
  return {
    Authorization: `Bearer ${token}`,
    'X-Target-Environment': TARGET,
    'Ocp-Apim-Subscription-Key': process.env.MOMO_SUBSCRIPTION_KEY,
    ...extra,
  };
}

// Congo : numéros MTN en 06, au format international 242 06 xxx xx xx.
function msisdn(raw) {
  let d = String(raw || '').replace(/\D/g, '').replace(/^00/, '');
  if (/^06\d{7}$/.test(d)) d = `242${d}`;
  if (TEST) return /^\d{8,15}$/.test(d) ? d : null;
  return /^24206\d{7}$/.test(d) ? d : null;
}

// Demande à MTN où en est un paiement et enregistre le résultat. Renvoie le statut.
async function settle(reference) {
  const db = admin.firestore();
  const payRef = db.collection('momo_payments').doc(reference);
  const pay = (await payRef.get()).data();
  if (!pay) return 'failed';
  if (pay.status !== 'pending') return pay.status;

  const token = await mtnToken();
  const r = await fetch(`${BASE}/collection/v1_0/requesttopay/${reference}`, { headers: mtnHeaders(token) });
  let result = 'pending';
  let reason = '';
  let financialId = '';
  if (r.status === 404) {
    const started = pay.created_at ? pay.created_at.toMillis() : 0;
    if (Date.now() - started > LOST_AFTER_MS) {
      result = 'failed';
      reason = 'not_received';
    }
  } else if (r.ok) {
    const s = await r.json();
    if (s.status === 'SUCCESSFUL') {
      const same = Number(s.amount) === pay.amount && s.currency === pay.currency;
      result = same ? 'successful' : 'failed';
      reason = same ? '' : 'amount_mismatch';
      financialId = s.financialTransactionId || '';
    } else if (s.status === 'FAILED') {
      result = 'failed';
      reason = typeof s.reason === 'string' ? s.reason : (s.reason && s.reason.code) || '';
    }
  } else {
    throw new Refused(502, 'mtn_status');
  }
  if (result === 'pending') return result;

  const orderRef = db.collection('orders').doc(pay.order_id);
  await db.runTransaction(async (tx) => {
    const current = (await tx.get(payRef)).data();
    if (current.status !== 'pending') return; // déjà enregistré par un autre appel
    const order = (await tx.get(orderRef)).data() || {};
    const now = admin.firestore.FieldValue.serverTimestamp();
    tx.update(payRef, { status: result, reason, financial_id: financialId, settled_at: now });
    if (result === 'successful') {
      tx.update(orderRef, {
        momo_paid: true,
        momo_status: 'successful',
        momo_reference: reference,
        momo_amount: pay.amount,
        momo_test: pay.test,
        updated_at: now,
      });
      tx.set(db.collection('notifications').doc(`momo_${reference}`), {
        sender_uid: pay.patient_uid,
        recipient_uid: pay.pharmacy_id,
        user_uid: pay.pharmacy_id,
        title: pay.test ? 'Paiement MoMo de TEST' : 'Paiement MoMo reçu',
        message: `${order.patient_name || 'Un patient'} a payé ${pay.amount} F pour ${order.medicine_name || 'sa commande'}.`.slice(0, 600),
        type: 'pharmacy_order',
        reference_id: pay.order_id,
        created_at: now,
        is_read: false,
      });
    } else if (order.momo_reference === reference) {
      tx.update(orderRef, { momo_status: 'failed', updated_at: now });
    }
  });
  return result;
}

async function pay(uid, orderId, phone) {
  const db = admin.firestore();
  const orderRef = db.collection('orders').doc(orderId);
  const number = msisdn(phone);
  if (!number) throw new Refused(400, 'phone');

  let order = (await orderRef.get()).data();
  if (!order) throw new Refused(404, 'order');
  if (order.patient_uid !== uid) throw new Refused(403, 'not_party');

  // Une demande déjà en cours : on la vérifie avant d'en créer une autre.
  if (order.momo_status === 'pending' && order.momo_reference) {
    const previous = await settle(order.momo_reference);
    if (previous !== 'failed') return previous;
  }

  const reference = crypto.randomUUID();
  const payRef = db.collection('momo_payments').doc(reference);
  let amount;
  await db.runTransaction(async (tx) => {
    order = (await tx.get(orderRef)).data();
    if (order.momo_paid === true) throw new Refused(409, 'already_paid');
    if (order.momo_status === 'pending') throw new Refused(409, 'in_progress');
    if (order.status !== 'confirmed' || order.price_confirmed_by_pharmacy !== true) {
      throw new Refused(409, 'not_confirmed');
    }
    if (order.payment_mode !== 'momo') throw new Refused(409, 'not_momo');
    amount = order.total_price;
    if (!Number.isInteger(amount) || amount <= 0) throw new Refused(409, 'amount');
    const now = admin.firestore.FieldValue.serverTimestamp();
    tx.set(payRef, {
      order_id: orderId,
      pharmacy_id: order.pharmacy_id,
      patient_uid: uid,
      amount,
      currency: CURRENCY,
      phone: number,
      status: 'pending',
      test: TEST,
      created_at: now,
    });
    tx.update(orderRef, { momo_status: 'pending', momo_reference: reference, updated_at: now });
  });

  const abandon = async (reason) => {
    await payRef.update({ status: 'failed', reason });
    await orderRef.update({ momo_status: 'failed' });
  };
  let r;
  try {
    const token = await mtnToken();
    r = await fetch(`${BASE}/collection/v1_0/requesttopay`, {
      method: 'POST',
      headers: mtnHeaders(token, { 'X-Reference-Id': reference, 'Content-Type': 'application/json' }),
      body: JSON.stringify({
        amount: String(amount),
        currency: CURRENCY,
        externalId: orderId,
        payer: { partyIdType: 'MSISDN', partyId: number },
        payerMessage: 'Commande Allo Docteur',
        payeeNote: orderId,
      }),
    });
  } catch (e) {
    await abandon('unreachable');
    throw new Refused(502, 'mtn_unreachable');
  }
  if (r.status !== 202) {
    await abandon(`http_${r.status}`);
    throw new Refused(502, 'mtn_refused');
  }
  return 'pending';
}

async function status(uid, orderId) {
  const order = (await admin.firestore().collection('orders').doc(orderId).get()).data();
  if (!order) throw new Refused(404, 'order');
  if (order.patient_uid !== uid && order.pharmacy_id !== uid) throw new Refused(403, 'not_party');
  if (order.momo_paid === true) return 'successful';
  if (!order.momo_reference) return 'none';
  return settle(order.momo_reference);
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

  const { MOMO_SUBSCRIPTION_KEY, MOMO_API_USER, MOMO_API_KEY } = process.env;
  if (!MOMO_SUBSCRIPTION_KEY || !MOMO_API_USER || !MOMO_API_KEY || !initAdmin()) {
    return res.status(503).json({ error: 'not_configured' });
  }

  let uid;
  try {
    const auth = (req.headers.authorization || '').replace(/^Bearer /, '');
    uid = (await admin.auth().verifyIdToken(auth)).uid;
  } catch (e) {
    return res.status(401).json({ error: 'auth' });
  }

  try {
    const body = typeof req.body === 'string' ? JSON.parse(req.body || '{}') : (req.body || {});
    const orderId = String(body.orderId || '');
    if (!/^[A-Za-z0-9_-]{1,128}$/.test(orderId)) return res.status(400).json({ error: 'order' });
    if (body.action !== 'pay' && body.action !== 'status') return res.status(400).json({ error: 'action' });
    const result = body.action === 'pay'
      ? await pay(uid, orderId, body.phone)
      : await status(uid, orderId);
    return res.status(200).json({ status: result, test: TEST });
  } catch (e) {
    if (e instanceof Refused) return res.status(e.status).json({ error: e.code });
    console.error('momo', e);
    return res.status(500).json({ error: 'server' });
  }
};
