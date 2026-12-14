import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';
import 'models.dart';

class FlowFirebase {
  FlowFirebase._();
  static final instance = FlowFirebase._();
  final auth = FirebaseAuth.instance;
  final db = FirebaseFirestore.instance;
  final storage = FirebaseStorage.instance;
  final messaging = FirebaseMessaging.instance;
  final analytics = FirebaseAnalytics.instance;
  final config = FirebaseRemoteConfig.instance;
  final crashlytics = FirebaseCrashlytics.instance;
  String get uid => auth.currentUser?.uid ?? (throw StateError('Sign in first'));
  CollectionReference<Map<String, dynamic>> get tasks => db.collection('users').doc(uid).collection('tasks');
  CollectionReference<Map<String, dynamic>> get sessions => db.collection('users').doc(uid).collection('sessions');
  CollectionReference<Map<String, dynamic>> get notifications => db.collection('users').doc(uid).collection('notifications');

  Future<void> register(String email, String password) async {
    await auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    await analytics.logSignUp(signUpMethod: 'password');
  }
  Future<void> signIn(String email, String password) async {
    await auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    await analytics.logLogin(loginMethod: 'password');
  }
  Future<void> signInWithGoogle() async {
    await auth.signInWithProvider(GoogleAuthProvider());
    await analytics.logLogin(loginMethod: 'google');
  }
  Future<void> resetPassword(String email) => auth.sendPasswordResetEmail(email: email.trim());
  Future<void> signOut() async { await auth.signOut(); }

  Stream<List<FlowTask>> watchTasks() => tasks.orderBy('createdAt', descending: true)
    .snapshots().map((snapshot) => snapshot.docs.map(FlowTask.fromDoc).toList());
  Stream<List<FocusSession>> watchSessions() => sessions.orderBy('createdAt', descending: true)
    .snapshots().map((snapshot) => snapshot.docs.map(FocusSession.fromDoc).toList());

  Future<void> saveTask({String? id, required String title, String notes = '',
    required int minutes, bool completed = false, String? photoPath}) async {
    if (title.trim().isEmpty || title.length > 140 || minutes < 1 || minutes > 480) {
      throw ArgumentError('Provide a title (1–140 chars) and minutes (1–480).');
    }
    final data = <String, dynamic>{'title': title.trim(), 'notes': notes,
      'minutes': minutes, 'completed': completed, 'updatedAt': FieldValue.serverTimestamp()};
    if (photoPath != null) data['photoPath'] = photoPath;
    if (id == null) {
      data['createdAt'] = FieldValue.serverTimestamp();
      await tasks.add(data);
      await analytics.logEvent(name: 'task_created');
    } else {
      await tasks.doc(id).update(data);
      await analytics.logEvent(name: 'task_updated');
    }
  }
  Future<void> completeTask(FlowTask task) async {
    await tasks.doc(task.id).update({'completed': true, 'updatedAt': FieldValue.serverTimestamp()});
    await analytics.logEvent(name: 'task_completed');
  }
  Future<void> deleteTask(String id) async {
    await tasks.doc(id).delete();
    await analytics.logEvent(name: 'task_deleted');
  }
  Future<String> addSession(String taskId, int minutes) async {
    if (minutes < 1 || minutes > 480) throw ArgumentError('minutes out of bounds');
    final ref = await sessions.add({'taskId': taskId, 'minutes': minutes,
      'completed': false, 'remainingSeconds': minutes * 60, 'isRunning': false,
      'startedAt': null, 'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp()});
    await analytics.logEvent(name: 'focus_started', parameters: {'minutes': minutes});
    return ref.id;
  }
  Future<void> startFocusSession(String sessionId, int remainingSeconds) async {
    if (remainingSeconds < 1) throw ArgumentError('There is no time remaining.');
    await sessions.doc(sessionId).update({
      'isRunning': true,
      'remainingSeconds': remainingSeconds,
      'startedAt': Timestamp.now(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> pauseFocusSession(String sessionId, int remainingSeconds) async {
    await sessions.doc(sessionId).update({
      'isRunning': false,
      'remainingSeconds': remainingSeconds.clamp(0, 480 * 60),
      'startedAt': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> finishSession(String sessionId) async {
    await sessions.doc(sessionId).update({
      'completed': true,
      'isRunning': false,
      'remainingSeconds': 0,
      'startedAt': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await analytics.logEvent(name: 'focus_completed');
  }
  Future<void> deleteSession(String id) => sessions.doc(id).delete();
  Future<void> updateSessionMinutes(String id, int minutes) async {
    if(minutes < 1 || minutes > 480) throw ArgumentError('Minutes must be 1–480');
    await sessions.doc(id).update({'minutes': minutes});
  }

  Future<String> uploadTaskPhoto(String taskId, File file, {void Function(double)? onProgress}) async {
    final ext = file.path.toLowerCase().split('.').last;
    final mime = switch(ext) {'png' => 'image/png', 'webp' => 'image/webp', 'jpg' || 'jpeg' => 'image/jpeg', _ => null};
    if (mime == null) throw ArgumentError('Only JPEG, PNG and WebP files are supported.');
    if (await file.length() > 5 * 1024 * 1024) throw ArgumentError('Image must be 5 MB or smaller');
    if (!(await tasks.doc(taskId).get()).exists) throw StateError('Task not found');
    final name = '${const Uuid().v4()}.$ext';
    final ref = storage.ref('users/$uid/task_photos/$name');
    final task = ref.putFile(file, SettableMetadata(contentType: mime));
    task.snapshotEvents.listen((event) {
      if (event.totalBytes > 0) onProgress?.call(event.bytesTransferred / event.totalBytes);
    });
    await task;
    await tasks.doc(taskId).update({'photoPath': ref.fullPath});
    await analytics.logEvent(name: 'task_photo_uploaded');
    return ref.fullPath;
  }
  /// Role lives in users/{uid}.role and is set only in the Firebase console.
  Future<bool> isAdmin() async =>
    (await db.collection('users').doc(uid).get()).data()?['role'] == 'admin';
  Future<void> postAnnouncement() => db.collection('announcements').add({
    'title': 'FlowState', 'body': 'Time for a focus session!',
    'createdAt': FieldValue.serverTimestamp()});

  Future<String> photoUrl(String path) => storage.ref(path).getDownloadURL();

  Future<void> initializeRemoteConfig() async {
    await config.setDefaults({'focus_enabled': true, 'focus_theme': 'indigo', 'focus_length': 25});
    await config.setConfigSettings(RemoteConfigSettings(
      fetchTimeout: const Duration(seconds: 10),
      minimumFetchInterval: const Duration(minutes: 1)));
    await config.fetchAndActivate();
  }
  Future<void> refreshRemoteConfig() => config.fetchAndActivate().then((_) {});
  bool get featureEnabled => config.getBool('focus_enabled');
  String get themeName => config.getString('focus_theme');

  Future<void> registerPushToken() async {
    if (Platform.isIOS) await messaging.setForegroundNotificationPresentationOptions(
      alert:true, badge:true, sound:true);
    // In-app notification stream is displayed on the Alerts tab. FCM notification
    // taps may be routed to this tab by the host app after integration.
    final permission = await messaging.requestPermission();
    if (permission.authorizationStatus != AuthorizationStatus.authorized &&
        permission.authorizationStatus != AuthorizationStatus.provisional) return;
    await messaging.subscribeToTopic('announcements');
    final token = await messaging.getToken();
    if (token != null) await _savePushToken(token);
    FirebaseMessaging.instance.onTokenRefresh.listen(_savePushToken);
  }
  Future<void> _savePushToken(String token) async {
    if (auth.currentUser == null) return;
    await db.collection('users').doc(uid).collection('devices')
      .doc(const Uuid().v5(Uuid.NAMESPACE_URL, token))
      .set({'token': token, 'platform': Platform.operatingSystem,
        'updatedAt': FieldValue.serverTimestamp()});
  }
  Stream<QuerySnapshot<Map<String, dynamic>>> watchNotifications() =>
    notifications.orderBy('createdAt', descending: true).snapshots();
  Future<void> markNotificationRead(String id) => notifications.doc(id).update({'read': true});
}
