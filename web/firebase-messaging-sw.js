// Firebase Messaging Service Worker for Web Push Notifications.
// This file MUST be placed at web/firebase-messaging-sw.js

importScripts('https://www.gstatic.com/firebasejs/10.7.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.7.0/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyAYh7dDvmQn_iXS1D4CHOgh2W_u_bTS1w4',
  authDomain: 'rent-everything-e66e2.firebaseapp.com',
  projectId: 'rent-everything-e66e2',
  storageBucket: 'rent-everything-e66e2.firebasestorage.app',
  messagingSenderId: '919898334330',
  appId: '1:919898334330:web:a22ea74e41ccc24c8a47c3',
});

const messaging = firebase.messaging();

// Handle background messages
messaging.onBackgroundMessage((payload) => {
  console.log('[firebase-messaging-sw.js] Background message: ', payload);

  const notificationTitle = payload.notification?.title ?? 'RentEverything';
  const notificationOptions = {
    body: payload.notification?.body ?? '',
    icon: '/icons/Icon-192.png',
    badge: '/icons/Icon-192.png',
  };

  self.registration.showNotification(notificationTitle, notificationOptions);
});
