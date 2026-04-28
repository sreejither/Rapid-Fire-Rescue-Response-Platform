const admin = require('firebase-admin');
const path = require('path');

let firebaseApp;

const initFirebase = () => {
  if (!firebaseApp) {
    const serviceAccountPath = path.resolve(
      process.env.FIREBASE_SERVICE_ACCOUNT_PATH || './firebase-service-account.json'
    );

    try {
      const serviceAccount = require(serviceAccountPath);
      firebaseApp = admin.initializeApp({
        credential: admin.credential.cert(serviceAccount),
      });
      console.log('✅ Firebase Admin initialized');
    } catch (err) {
      console.warn(
        '⚠️  Firebase service account not found. Firebase token verification will be disabled.'
      );
    }
  }
  return admin;
};

module.exports = { initFirebase, admin };
