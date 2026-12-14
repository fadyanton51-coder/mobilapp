const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { getMessaging } = require('firebase-admin/messaging');
const { getFirestore } = require('firebase-admin/firestore');

initializeApp();

exports.notifyDevHubChatMessage = onDocumentCreated(
  'devhub_chats/{chatId}/messages/{messageId}',
  async (event) => {
    const message = event.data && event.data.data();
    if (!message || !message.senderId) return;

    const db = getFirestore();
    const chatSnapshot = await db.collection('devhub_chats').doc(event.params.chatId).get();
    if (!chatSnapshot.exists) return;

    const chat = chatSnapshot.data() || {};
    const members = Array.isArray(chat.memberIds) ? chat.memberIds : [];
    const recipients = members.filter((uid) => uid && uid !== message.senderId);
    if (recipients.length === 0) return;

    const tokenSnapshots = await Promise.all(
      recipients.map((uid) => db.collection('users').doc(uid).collection('devices').get())
    );

    const tokenToOwner = new Map();
    for (const snapshot of tokenSnapshots) {
      for (const doc of snapshot.docs) {
        const token = doc.data().token;
        if (token) tokenToOwner.set(token, doc.ref);
      }
    }

    const tokens = [...tokenToOwner.keys()];
    if (tokens.length === 0) return;

    const body = String(message.text || '').trim() ||
      (message.type === 'image' ? '📷 Photo' : 'New attachment');

    const response = await getMessaging().sendEachForMulticast({
      tokens,
      notification: {
        title: String(message.senderName || 'DevHub message'),
        body: body.slice(0, 120),
      },
      data: {
        type: 'chat_message',
        chatId: String(event.params.chatId),
        messageId: String(event.params.messageId),
        senderId: String(message.senderId),
        senderName: String(message.senderName || 'Developer'),
        text: body.slice(0, 500),
        chatType: String(chat.type || 'private'),
        chatTitle: String(chat.title || 'Chat'),
      },
      android: {
        priority: 'high',
        notification: {
          channelId: 'devhub_messages',
          sound: 'default',
        },
      },
    });

    const invalid = [];
    response.responses.forEach((result, index) => {
      if (!result.success) {
        const code = result.error && result.error.code;
        if (code === 'messaging/registration-token-not-registered' ||
            code === 'messaging/invalid-registration-token') {
          invalid.push(tokenToOwner.get(tokens[index]));
        }
      }
    });

    if (invalid.length) {
      const batch = db.batch();
      invalid.filter(Boolean).forEach((ref) => batch.delete(ref));
      await batch.commit();
    }
  }
);
