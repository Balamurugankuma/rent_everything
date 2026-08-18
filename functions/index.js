const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { initializeApp } = require("firebase-admin/app");
const { getMessaging } = require("firebase-admin/messaging");
const { getFirestore } = require("firebase-admin/firestore");

initializeApp();

/**
 * New booking notification trigger for owner
 * Trigger: /booking_notifications/{notificationId}
 */
exports.sendBookingNotification = onDocumentCreated(
  "booking_notifications/{notificationId}",
  async (event) => {
    console.log("====================================================");
    console.log("[CLOUD FUNCTION WORKFLOW START] New document in booking_notifications!");

    const data = event.data?.data();

    if (!data) {
      console.log("[CLOUD FUNCTION WORKFLOW ERROR] No document data found.");
      return;
    }

    let ownerFcmToken = data.ownerFcmToken;
    const ownerId = data.ownerId;
    const renterName = data.renterName || "Someone";
    const itemName = data.itemName || "your item";
    const bookingId = data.bookingId || "";

    console.log(`[CLOUD FUNCTION WORKFLOW] Details: OwnerId=${ownerId}, Renter=${renterName}, Item=${itemName}, BookingId=${bookingId}`);

    // If ownerFcmToken wasn't passed directly in doc, look it up from users/{ownerId}
    if (!ownerFcmToken && ownerId) {
      try {
        console.log(`[CLOUD FUNCTION WORKFLOW] Querying Firestore for users/${ownerId}...`);
        const userDoc = await getFirestore().collection("users").doc(ownerId).get();
        if (userDoc.exists) {
          ownerFcmToken = userDoc.data().fcmToken;
          if (ownerFcmToken) {
            console.log(`[CLOUD FUNCTION WORKFLOW SUCCESS] Retrieved token for owner ${ownerId}: ${ownerFcmToken.substring(0, 15)}...`);
          }
        } else {
          console.log(`[CLOUD FUNCTION WORKFLOW WARNING] User document users/${ownerId} does not exist.`);
        }
      } catch (err) {
        console.error("[CLOUD FUNCTION WORKFLOW ERROR] Error looking up owner FCM token:", err);
      }
    }

    if (!ownerFcmToken) {
      console.log(`[CLOUD FUNCTION WORKFLOW ERROR] Owner FCM token is MISSING for ownerId: ${ownerId}. Cannot send push notification.`);
      return;
    }

    // Format high-priority FCM message for Android & Web Push
    const message = {
      token: ownerFcmToken,

      notification: {
        title: "📅 New Booking Request",
        body: `${renterName} requested to book "${itemName}"`,
      },

      data: {
        type: "new_booking",
        bookingId: bookingId,
        itemName: itemName,
        renterName: renterName,
      },

      android: {
        priority: "high",
        notification: {
          channelId: "rent_everything_channel",
          sound: "default",
          priority: "max",
          visibility: "public",
          defaultSound: true,
          defaultVibrateTimings: true,
          notificationPriority: "PRIORITY_MAX",
        },
      },

      webpush: {
        headers: {
          Urgency: "high",
        },
        notification: {
          title: "📅 New Booking Request",
          body: `${renterName} requested to book "${itemName}"`,
          icon: "/favicon.png",
          requireInteraction: true,
        },
      },

      apns: {
        payload: {
          aps: {
            alert: {
              title: "📅 New Booking Request",
              body: `${renterName} requested to book "${itemName}"`,
            },
            sound: "default",
            badge: 1,
          },
        },
      },
    };

    try {
      console.log(`[CLOUD FUNCTION WORKFLOW] Sending FCM message to token: ${ownerFcmToken.substring(0, 15)}...`);
      const response = await getMessaging().send(message);

      console.log(
        "[CLOUD FUNCTION WORKFLOW SUCCESS] Booking notification sent successfully! Message ID:",
        response
      );
      console.log("====================================================");
    } catch (error) {
      console.error(
        "[CLOUD FUNCTION WORKFLOW ERROR] Error sending booking notification:",
        error
      );
      console.log("====================================================");
    }
  }
);

/**
 * Booking status update trigger for renter (accept/reject)
 * Trigger: /status_notifications/{notificationId}
 */
exports.sendBookingStatusNotification = onDocumentCreated(
  "status_notifications/{notificationId}",
  async (event) => {
    console.log("====================================================");
    console.log("[CLOUD FUNCTION WORKFLOW START] New document in status_notifications!");

    const data = event.data?.data();

    if (!data) {
      console.log("[CLOUD FUNCTION WORKFLOW ERROR] No document data found.");
      return;
    }

    let targetFcmToken = data.targetFcmToken;
    const renterId = data.renterId;
    const itemName = data.itemName || "your item";
    const status = data.status || "updated";
    const bookingId = data.bookingId || "";

    console.log(`[CLOUD FUNCTION WORKFLOW STATUS] Details: RenterId=${renterId}, Status=${status}, Item=${itemName}, BookingId=${bookingId}`);

    if (!targetFcmToken && renterId) {
      try {
        console.log(`[CLOUD FUNCTION WORKFLOW] Querying Firestore for users/${renterId}...`);
        const userDoc = await getFirestore().collection("users").doc(renterId).get();
        if (userDoc.exists) {
          targetFcmToken = userDoc.data().fcmToken;
          if (targetFcmToken) {
            console.log(`[CLOUD FUNCTION WORKFLOW SUCCESS] Retrieved token for renter ${renterId}: ${targetFcmToken.substring(0, 15)}...`);
          }
        }
      } catch (err) {
        console.error("[CLOUD FUNCTION WORKFLOW ERROR] Error looking up renter FCM token:", err);
      }
    }

    if (!targetFcmToken) {
      console.log(`[CLOUD FUNCTION WORKFLOW ERROR] Renter FCM token is MISSING for renterId: ${renterId}. Cannot send status push notification.`);
      return;
    }

    const isAccepted = status === "accepted";
    const title = isAccepted ? "✅ Booking Accepted!" : "❌ Booking Rejected";
    const body = isAccepted
      ? `Your booking request for "${itemName}" has been accepted by the owner.`
      : `Your booking request for "${itemName}" was rejected by the owner.`;

    const message = {
      token: targetFcmToken,
      notification: {
        title: title,
        body: body,
      },
      data: {
        type: status,
        bookingId: bookingId,
        itemName: itemName,
      },
      android: {
        priority: "high",
        notification: {
          channelId: "rent_everything_channel",
          sound: "default",
          priority: "max",
          visibility: "public",
          defaultSound: true,
          defaultVibrateTimings: true,
          notificationPriority: "PRIORITY_MAX",
        },
      },
      webpush: {
        headers: {
          Urgency: "high",
        },
        notification: {
          title: title,
          body: body,
          icon: "/favicon.png",
          requireInteraction: true,
        },
      },
      apns: {
        payload: {
          aps: {
            alert: {
              title: title,
              body: body,
            },
            sound: "default",
            badge: 1,
          },
        },
      },
    };

    try {
      console.log(`[CLOUD FUNCTION WORKFLOW] Sending status FCM message to token: ${targetFcmToken.substring(0, 15)}...`);
      const response = await getMessaging().send(message);
      console.log("[CLOUD FUNCTION WORKFLOW SUCCESS] Status notification sent successfully! Message ID:", response);
      console.log("====================================================");
    } catch (error) {
      console.error("[CLOUD FUNCTION WORKFLOW ERROR] Error sending status notification:", error);
      console.log("====================================================");
    }
  }
);
