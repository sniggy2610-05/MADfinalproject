const {onDocumentCreated, onDocumentUpdated} = require('firebase-functions/v2/firestore');
const admin = require('firebase-admin');
admin.initializeApp();
const db = admin.firestore();

// Function 1: Firestore-triggered welcome alert; visible in in-app notifications.
exports.onTaskCreated = onDocumentCreated('users/{uid}/tasks/{taskId}', async (event) => {
  const {uid, taskId} = event.params;
  const task = event.data?.data();
  if (!task) return;
  await db.doc(`users/${uid}/notifications/task-${taskId}`).set({
    title: 'Task created', body: `Ready to focus: ${String(task.title).slice(0, 100)}`,
    taskId, read: false, createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });
});

// Function 2: Notify when a task is completed. Token values never enter log output.
exports.onTaskCompleted = onDocumentUpdated('users/{uid}/tasks/{taskId}', async (event) => {
  const before = event.data?.before.data();
  const after = event.data?.after.data();
  if (!before || !after || before.completed || !after.completed) return;
  const {uid, taskId} = event.params;
  await db.doc(`users/${uid}/notifications/completed-${taskId}`).set({
    title: 'Nice work!', body: `You completed ${String(after.title).slice(0,100)}`,
    taskId, read: false, createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  const tokens = await db.collection(`users/${uid}/devices`).get();
  const activeDocs = tokens.docs.filter((d) => typeof d.data().token === 'string' && d.data().token.length > 0);
  const messages = activeDocs.map((d) => ({
    token: d.data().token,
    notification: {title: 'FlowState', body: 'Task completed. Keep your momentum!'},
    data: {type: 'task_completed', taskId},
  }));
  if (messages.length) {
    const invalid = new Set(['messaging/registration-token-not-registered','messaging/invalid-registration-token']);
    for (let start = 0; start < messages.length; start += 500) {
      const batchDocs = activeDocs.slice(start, start + 500);
      const result = await admin.messaging().sendEach(messages.slice(start, start + 500));
      await Promise.all(result.responses.map((r,i) =>
        !r.success && invalid.has(r.error?.code) ? batchDocs[i].ref.delete() : Promise.resolve()
      ));
    }
  }
});

// Optional scheduled maintenance demonstrates an extension point, disabled to avoid costs.
// Deploy only after billing permissions and notification policy are reviewed.

exports.onAnnouncementCreated = onDocumentCreated('announcements/{id}', async (event) => {
  const a = event.data?.data();
  if (!a) return;
  await admin.messaging().send({topic: 'announcements',
    notification: {title: a.title, body: a.body}, data: {route: 'alerts'}});
});
