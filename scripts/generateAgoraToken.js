// Génère un jeton Agora pour la salle privée d'un rendez-vous.
// Le certificat n'est JAMAIS écrit dans le code : il est lu dans l'environnement.
// Usage : AGORA_APP_ID=... AGORA_APP_CERTIFICATE=... node scripts/generateAgoraToken.js <appointmentId>
const { RtcTokenBuilder, RtcRole } = require('agora-token');

const appId = process.env.AGORA_APP_ID;
const appCertificate = process.env.AGORA_APP_CERTIFICATE;
const appointmentId = process.argv[2];

if (!appId || !appCertificate || !appointmentId) {
  console.error('Usage : AGORA_APP_ID=... AGORA_APP_CERTIFICATE=... node scripts/generateAgoraToken.js <appointmentId>');
  process.exit(1);
}

const channelName = `appt_${appointmentId}`;
const expireSeconds = 3600 * 2; // 2 heures
const now = Math.floor(Date.now() / 1000);

const token = RtcTokenBuilder.buildTokenWithUid(
  appId, appCertificate, channelName, 0, RtcRole.PUBLISHER, now + expireSeconds, now + expireSeconds,
);

console.log('Salle :', channelName);
console.log('Jeton :', token);
