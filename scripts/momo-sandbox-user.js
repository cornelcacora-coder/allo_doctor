// Crée l'utilisateur API de TEST de MTN MoMo (à lancer une fois, sur votre ordinateur).
// PowerShell :
//   $env:MOMO_SUBSCRIPTION_KEY="votre clé Collections"
//   node scripts/momo-sandbox-user.js
// Recopiez ensuite les deux valeurs affichées dans Vercel. Ne les mettez jamais dans le code.
const crypto = require('crypto');

const BASE = 'https://sandbox.momodeveloper.mtn.com';
const key = process.env.MOMO_SUBSCRIPTION_KEY;

async function main() {
  if (!key) throw new Error('Définissez d\'abord MOMO_SUBSCRIPTION_KEY.');
  const user = crypto.randomUUID();
  const headers = { 'Ocp-Apim-Subscription-Key': key, 'Content-Type': 'application/json' };

  const created = await fetch(`${BASE}/v1_0/apiuser`, {
    method: 'POST',
    headers: { ...headers, 'X-Reference-Id': user },
    body: JSON.stringify({ providerCallbackHost: 'example.com' }),
  });
  if (created.status !== 201) throw new Error(`Création refusée (${created.status}). Vérifiez la clé.`);

  const keyRes = await fetch(`${BASE}/v1_0/apiuser/${user}/apikey`, { method: 'POST', headers });
  if (!keyRes.ok) throw new Error(`Clé refusée (${keyRes.status}).`);
  const { apiKey } = await keyRes.json();

  console.log(`MOMO_API_USER=${user}`);
  console.log(`MOMO_API_KEY=${apiKey}`);
}

main().catch((e) => {
  console.error(e.message);
  process.exit(1);
});
