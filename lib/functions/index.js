const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

exports.sendQrNotification = functions.firestore
  .document('qr_logs/{logId}')
  .onCreate(async (snap, context) => {
    try {
      const logData = snap.data();

      // Sadece tip 1 olan QR logları için bildirim gönder
      if (logData.tip !== 1) return null;

      // Hedef öğretmenleri al: okul ve sınıf filtresi
      const ogretmenSnapshot = await admin.firestore()
        .collection('users')
        .where('role', '==', 'Ogretmen')
        .where('schoolId', '==', logData.schoolId)
        .get();

      // Sınıf filtresi: teacher’ın className listesinde sınıf var mı kontrol et
      const tokens = ogretmenSnapshot.docs
        .filter(doc => {
          const classNameList = doc.data().className || [];
          return classNameList.includes(logData.className);
        })
        .map(doc => doc.data().notificationId)
        .filter(token => token);

      if (tokens.length === 0) {
        console.log('Bildirim gönderilecek öğretmen bulunamadı.');
        return null;
      }

      const message = {
        notification: {
          title: 'Yeni QR Okutuldu',
          body: `Sınıf: ${logData.className}, bir öğrenci için QR okutuldu.`,
        },
        tokens: tokens,
      };

      const response = await admin.messaging().sendMulticast(message);
      console.log(`Bildirim gönderildi: ${response.successCount} başarılı, ${response.failureCount} başarısız`);

      return null;

    } catch (error) {
      console.error('Bildirim gönderme hatası:', error);
      return null;
    }
  });
