const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { logger } = require("firebase-functions");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");

initializeApp();

const CAMPUS_BROADCAST_TOPIC = "mafqood_all";
const ANDROID_CHANNEL_ID = "mafqood_high_importance";

/**
 * Triggered whenever a document is created in `notifications/{notificationId}`.
 * Sends real background/terminated FCM HTTP v1 push notifications either to:
 *  - Topic `mafqood_all` when `userId === "all"` (admin campus broadcast)
 *  - All registered FCM device tokens of the target user when `userId` is a UID
 */
exports.sendPushOnNotificationCreated = onDocumentCreated(
  {
    document: "notifications/{notificationId}",
    region: "europe-west1",
  },
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const notif = snap.data() || {};
    const notificationId = event.params.notificationId;
    const targetUserId = String(notif.userId || "").trim();
    const title = String(notif.title || notif.titleEn || "مفقود").trim();
    const body = String(notif.body || notif.bodyEn || "").trim();
    const type = String(notif.type || "system").trim();
    const relatedId = notif.relatedId ? String(notif.relatedId) : "";

    if (!targetUserId || !body) {
      logger.debug("Skipping push: missing targetUserId or body", {
        notificationId,
      });
      return;
    }

    const dataPayload = {
      notificationId,
      type,
      relatedId,
      title,
      body,
    };

    const androidConfig = {
      priority: "high",
      notification: {
        channelId: ANDROID_CHANNEL_ID,
        sound: "default",
      },
    };

    const apnsConfig = {
      payload: {
        aps: {
          sound: "default",
          badge: 1,
        },
      },
    };

    const messaging = getMessaging();

    // 1) Broadcast to campus topic
    if (targetUserId === "all") {
      try {
        const messageId = await messaging.send({
          topic: CAMPUS_BROADCAST_TOPIC,
          notification: { title, body },
          data: dataPayload,
          android: androidConfig,
          apns: apnsConfig,
        });
        logger.info("Broadcast FCM notification sent", {
          notificationId,
          messageId,
        });
      } catch (err) {
        logger.error("Failed to send broadcast FCM", err);
      }
      return;
    }

    // 2) Targeted user notification via stored device FCM tokens
    const db = getFirestore();
    const userRef = db.collection("users").doc(targetUserId);
    const userSnap = await userRef.get();
    if (!userSnap.exists) {
      logger.debug("Target user not found", { targetUserId });
      return;
    }

    const userData = userSnap.data() || {};
    if (userData.notificationsEnabled === false) {
      logger.debug("User disabled notifications", { targetUserId });
      return;
    }

    const tokenSet = new Set();
    if (typeof userData.fcmToken === "string" && userData.fcmToken.trim()) {
      tokenSet.add(userData.fcmToken.trim());
    }
    if (Array.isArray(userData.fcmTokens)) {
      for (const t of userData.fcmTokens) {
        if (typeof t === "string" && t.trim()) {
          tokenSet.add(t.trim());
        }
      }
    }

    const tokens = Array.from(tokenSet);
    if (tokens.length === 0) {
      logger.debug("No FCM tokens registered for user", { targetUserId });
      return;
    }

    const response = await messaging.sendEachForMulticast({
      tokens,
      notification: { title, body },
      data: dataPayload,
      android: androidConfig,
      apns: apnsConfig,
    });

    // Clean up expired or unregistered tokens automatically
    const staleTokens = [];
    response.responses.forEach((res, idx) => {
      if (!res.success) {
        const code = res.error?.code || "";
        if (
          code === "messaging/registration-token-not-registered" ||
          code === "messaging/invalid-registration-token"
        ) {
          staleTokens.push(tokens[idx]);
        }
      }
    });

    if (staleTokens.length > 0) {
      const updates = {
        fcmTokens: FieldValue.arrayRemove(...staleTokens),
      };
      if (staleTokens.includes(userData.fcmToken)) {
        updates.fcmToken = FieldValue.delete();
      }
      await userRef.set(updates, { merge: true });
    }

    logger.info("User FCM push completed", {
      notificationId,
      targetUserId,
      successCount: response.successCount,
      failureCount: response.failureCount,
    });
  }
);
