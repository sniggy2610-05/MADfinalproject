import 'dart:io';
import 'dart:async';
import 'dart:ui' show PlatformDispatcher;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'src/firebase_services.dart';
import 'src/models.dart';
import 'src/ai_helper.dart';
import 'src/focus_timer_page.dart';

// Run `flutterfire configure` first to generate lib/firebase_options.dart.
import 'firebase_options.dart';
import 'src/theme/app_theme.dart';
import 'src/rooms_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };
  try {
    await FlowFirebase.instance.initializeRemoteConfig();
  } catch (e) {
    debugPrint('Remote Config unavailable, using defaults: $e');
  }
  runApp(const FlowStateApp());
}

class FlowStateApp extends StatefulWidget {
  const FlowStateApp({super.key});
  @override State<FlowStateApp> createState() => _FlowStateAppState();
}
class _FlowStateAppState extends State<FlowStateApp> {
  @override void initState() {
    super.initState();
    FlowFirebase.instance.config.onConfigUpdated.listen((_) async {
      await FlowFirebase.instance.config.activate();
      if (mounted) setState(() {});
    });
  }
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'FlowState', theme: AppTheme.fromName(FlowFirebase.instance.themeName), darkTheme: AppTheme.fromName(FlowFirebase.instance.themeName, brightness: Brightness.dark), themeMode: ThemeMode.system,
    home: StreamBuilder<User?>(stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) => snapshot.data == null ? const AuthPage() : const ShellPage()));
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override State<AuthPage> createState() => _AuthPageState();
}
class _AuthPageState extends State<AuthPage> {
  final email = TextEditingController(), password = TextEditingController();
  String? error; bool busy = false;
  Future<void> run(Future<void> Function() action) async {
    setState(() {busy = true; error = null;});
    try { await action(); } catch(e) { if(mounted) setState(() => error = e.toString()); }
    finally {if(mounted) setState(() => busy = false);}
  }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('FlowState sign in')),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
      TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
      if(error != null) Text(error!, style: const TextStyle(color: Colors.red)),
      FilledButton(onPressed: busy ? null : () => run(() => FlowFirebase.instance.signIn(email.text,password.text)), child: const Text('Sign in')),
      OutlinedButton(onPressed: busy ? null : () => run(() => FlowFirebase.instance.register(email.text,password.text)), child: const Text('Create account')),
      TextButton(onPressed: busy ? null : () => run(() => FlowFirebase.instance.resetPassword(email.text)), child: const Text('Reset password')),
      OutlinedButton(onPressed: busy ? null : () => run(FlowFirebase.instance.signInWithGoogle), child: const Text('Continue with Google')),
    ]));
  @override void dispose() {email.dispose(); password.dispose(); super.dispose();}
}

class ShellPage extends StatefulWidget {const ShellPage({super.key}); @override State<ShellPage> createState()=>_ShellPageState();}
class _ShellPageState extends State<ShellPage> {
  int index = 0;
  @override void initState() {
    super.initState();
    FlowFirebase.instance.registerPushToken();
    FirebaseMessaging.onMessage.listen((message) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message.notification?.body ?? 'New alert')));
    });
    FirebaseMessaging.onMessageOpenedApp.listen((_) => openAlerts());
    FirebaseMessaging.instance.getInitialMessage().then((message) {if (message != null) openAlerts();});
  }
  void openAlerts() {if (mounted) setState(() => index = 2);}
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('FlowState')),
    body: IndexedStack(index: index, children: const [TaskPage(), SessionsPage(), NotificationsPage(), SettingsPage(), RoomsPage()]),
    bottomNavigationBar: NavigationBar(selectedIndex:index,onDestinationSelected:(i)=>setState(()=>index=i), destinations: const [
      NavigationDestination(icon: Icon(Icons.checklist),label:'Tasks'),
      NavigationDestination(icon: Icon(Icons.timer),label:'Focus'),
      NavigationDestination(icon: Icon(Icons.notifications),label:'Alerts'),
      NavigationDestination(icon: Icon(Icons.settings),label:'Settings'), NavigationDestination(icon: Icon(Icons.meeting_room), label: 'Rooms')]));
}
class TaskPage extends StatelessWidget {
  const TaskPage({super.key});
  @override Widget build(BuildContext context) => StreamBuilder<List<FlowTask>>(
    stream: FlowFirebase.instance.watchTasks(), builder: (context,snapshot) => Scaffold(
    floatingActionButton: FloatingActionButton.extended(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const TaskEditor())),
      icon: const Icon(Icons.add), label: const Text('New task')),
    body: snapshot.hasError ? Center(child:Text('${snapshot.error}')) : !snapshot.hasData
      ? const Center(child:CircularProgressIndicator()) : snapshot.data!.isEmpty
      ? const Center(child:Text('No tasks yet. Create one to start.')) : ListView(
      children: snapshot.data!.map((t)=>ListTile(
        title:Text(t.title),subtitle:Text('${t.minutes} min • ${t.notes}'),
        leading:Checkbox(value:t.completed,onChanged:t.completed?null:(_)=>FlowFirebase.instance.completeTask(t)),
        onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>TaskDetails(task:t))),
        trailing:IconButton(icon:const Icon(Icons.edit),onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>TaskEditor(task:t)))))).toList())));
}
class TaskEditor extends StatefulWidget {const TaskEditor({super.key,this.task}); final FlowTask? task;
  @override State<TaskEditor> createState()=>_TaskEditorState();}
class _TaskEditorState extends State<TaskEditor> {
  late final title=TextEditingController(text:widget.task?.title??'');
  late final notes=TextEditingController(text:widget.task?.notes??'');
  late double minutes=(widget.task?.minutes??25).toDouble();
  bool busy=false; String? error;
  @override Widget build(BuildContext context) => Scaffold(appBar:AppBar(title:Text(widget.task==null?'Create task':'Edit task')),
    body:ListView(padding:const EdgeInsets.all(20),children:[
      TextField(controller:title,maxLength:140,decoration:const InputDecoration(labelText:'Task title')),
      TextField(controller:notes,decoration:const InputDecoration(labelText:'Notes')),
      Text('Estimated minutes: ${minutes.round()}'),Slider(min:5,max:120,divisions:23,value:minutes.clamp(5,120).toDouble(),onChanged:(x)=>setState(()=>minutes=x)),
      if(error!=null) Text(error!,style:const TextStyle(color:Colors.red)),
      FilledButton(onPressed:busy?null:() async {
        setState(()=>busy=true);
        try {await FlowFirebase.instance.saveTask(id:widget.task?.id,title:title.text,notes:notes.text,minutes:minutes.round(),completed:widget.task?.completed??false,photoPath:widget.task?.photoPath);
          if(context.mounted) Navigator.pop(context);
        } catch(e) {setState(()=>error='$e');} finally {if(mounted)setState(()=>busy=false);}
      },child:const Text('Save'))]));
  @override void dispose(){title.dispose();notes.dispose();super.dispose();}
}
class TaskDetails extends StatefulWidget {const TaskDetails({super.key,required this.task});final FlowTask task;
  @override State<TaskDetails> createState()=>_TaskDetailsState();}
class _TaskDetailsState extends State<TaskDetails> {
  int energy=3; int completed=0; int? overrideMinutes;
  late String? photoPath = widget.task.photoPath;
  bool uploading=false; double uploadProgress=0; String? uploadError;
  Future<void> uploadPhoto() async {
    if (uploading) return;
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
    if (picked == null) return;
    setState(() {uploading=true; uploadProgress=0; uploadError=null;});
    try {
      final path = await FlowFirebase.instance.uploadTaskPhoto(widget.task.id, File(picked.path),
        onProgress: (v) {if(mounted) setState(()=>uploadProgress=v);});
      if(mounted) {
        setState(()=>photoPath=path);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Photo uploaded')));
      }
    } catch(e) {if(mounted) setState(()=>uploadError='$e');}
    finally {if(mounted) setState(()=>uploading=false);}
  }
  @override Widget build(BuildContext context){
    final advice=recommendFocusMinutes(taskMinutes:widget.task.minutes,completedToday:completed,energyLevel:energy);
    final chosen=overrideMinutes??advice.minutes;
    return Scaffold(appBar:AppBar(title:Text(widget.task.title)),body:ListView(padding:const EdgeInsets.all(20),children:[
      Text(widget.task.notes), const SizedBox(height:20),
      if(photoPath != null) FutureBuilder<String>(
        future: FlowFirebase.instance.photoUrl(photoPath!),
        builder: (context,snap) => snap.hasData ? Image.network(snap.data!,height:160,fit:BoxFit.contain,
          errorBuilder: (_,__,___)=>const Text('Unable to display photo')) :
          snap.hasError ? const Text('Unable to load photo') : const LinearProgressIndicator()),
      OutlinedButton.icon(onPressed:uploading?null:uploadPhoto,
        icon:const Icon(Icons.image),label:const Text('Upload task photo')),
      if(uploading) LinearProgressIndicator(value:uploadProgress),
      if(uploadError!=null) Text(uploadError!,style:const TextStyle(color:Colors.red)),
      const SizedBox(height:20),const Text('AI learning component: explainable focus suggestion'),
      Text('Energy: $energy/5'),Slider(min:1,max:5,divisions:4,value:energy.toDouble(),onChanged:(v)=>setState((){energy=v.round();overrideMinutes=null;})),
      Text('Tasks completed today (manual input): $completed'),Slider(min:0,max:10,divisions:10,value:completed.toDouble(),onChanged:(v)=>setState((){completed=v.round();overrideMinutes=null;})),
      Text('Suggested: ${advice.minutes} minutes (${advice.method})'),Text(advice.explanation),
      Text('Override length: $chosen min'),Slider(min:5,max:120,divisions:23,value:chosen.clamp(5,120).toDouble(),onChanged:(v)=>setState(()=>overrideMinutes=v.round())),
      FilledButton(onPressed:FlowFirebase.instance.featureEnabled?()async{
        final id=await FlowFirebase.instance.addSession(widget.task.id,chosen);
        if(context.mounted) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => FocusTimerPage(
            session: FocusSession(id:id, taskId:widget.task.id, minutes:chosen,
              completed:false, remainingSeconds:chosen*60))));
        }
      }:null,child:const Text('Start focus session')),
      TextButton(onPressed:()async{await FlowFirebase.instance.deleteTask(widget.task.id);if(context.mounted)Navigator.pop(context);},child:const Text('Delete task')),
    ]));
  }
}
class SessionsPage extends StatelessWidget {
  const SessionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<FocusSession>>(
      stream: FlowFirebase.instance.watchSessions(),
      builder: (context, snapshot) {
        final data = snapshot.data ?? [];
        final done = data.where((session) => session.completed).toList();
        final total = done.fold<int>(0, (sum, session) => sum + session.minutes);

        return ListView(
          children: [
            ListTile(
              title: Text('Completed focus: $total min'),
              subtitle: Text('${done.length} finished sessions'),
            ),
            if (snapshot.hasError) Text('${snapshot.error}'),
            if (!snapshot.hasData) const LinearProgressIndicator(),
            ...data.map((session) {
              return ListTile(
                title: Text('${session.minutes} min'),
                subtitle: Text(session.completed
                    ? 'Completed'
                    : 'Task ${session.taskId}'),
                leading: Icon(
                  session.completed
                      ? Icons.check_circle
                      : session.isRunning
                          ? Icons.timer
                          : Icons.timelapse,
                ),
                trailing: Wrap(
                  spacing: 4,
                  children: [
                    if (!session.completed)
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FocusTimerPage(session: session),
                          ),
                        ),
                        child: Text(session.isRunning ? 'Resume' : 'Start'),
                      ),
                    if (!session.completed)
                      TextButton(
                        onPressed: () async {
                          try {
                            await FlowFirebase.instance.finishSession(session.id);
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Could not complete session: $e')),
                              );
                            }
                          }
                        },
                        child: const Text('Complete'),
                      ),
                    IconButton(
                      tooltip: 'Edit duration',
                      onPressed: () async {
                        final controller = TextEditingController(
                          text: '${session.minutes}',
                        );
                        final result = await showDialog<int>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Edit focus duration'),
                            content: TextField(
                              controller: controller,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Minutes (1–480)',
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogContext),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(
                                  dialogContext,
                                  int.tryParse(controller.text),
                                ),
                                child: const Text('Save'),
                              ),
                            ],
                          ),
                        );
                        controller.dispose();
                        if (result != null) {
                          try {
                            await FlowFirebase.instance.updateSessionMinutes(
                              session.id,
                              result,
                            );
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Unable to update session: $e')),
                              );
                            }
                          }
                        }
                      },
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Delete session',
                      onPressed: () async {
                        try {
                          await FlowFirebase.instance.deleteSession(session.id);
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Unable to delete session: $e')),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
class NotificationsPage extends StatelessWidget {const NotificationsPage({super.key});
  @override Widget build(BuildContext context)=>StreamBuilder(stream:FlowFirebase.instance.watchNotifications(),builder:(context,snapshot){
    final docs=snapshot.data?.docs??[];return ListView(children:[if(snapshot.hasError)Text('${snapshot.error}'),
      ...docs.map((d)=>ListTile(title:Text(d.data()['title']??'Notification'),subtitle:Text(d.data()['body']??''),
        trailing:Icon((d.data()['read']??false)?Icons.done_all:Icons.mark_email_unread),
        onTap:()=>FlowFirebase.instance.markNotificationRead(d.id)))]);
  });}
class SettingsPage extends StatefulWidget {const SettingsPage({super.key});@override State<SettingsPage> createState()=>_SettingsPageState();}
class _SettingsPageState extends State<SettingsPage> {
  @override Widget build(BuildContext context){final svc=FlowFirebase.instance;return ListView(children:[
    ListTile(title:const Text('Signed in as'),subtitle:Text(svc.auth.currentUser?.email??'')),
    ListTile(title:const Text('Remote Config theme'),subtitle:Text(svc.themeName),trailing:Text(svc.featureEnabled?'AI on':'AI off')),
    ListTile(title:const Text('Fetch updated settings'),trailing:const Icon(Icons.refresh),onTap:()async{await svc.refreshRemoteConfig();if(mounted)setState((){});}),
    ListTile(title:const Text('Send analytics demo event'),onTap:() async {
      await svc.analytics.logEvent(name:'demo_settings_opened');
      if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Analytics event logged')));
    }),
    FutureBuilder<bool>(future: svc.isAdmin(), builder: (context, snap) => snap.data != true
      ? const SizedBox.shrink() : Column(children: [
        ListTile(title: const Text('Admin: send announcement'), onTap: svc.postAnnouncement),
        ListTile(title: const Text('Admin: force test crash'), onTap: svc.crashlytics.crash),
      ])),
    ListTile(title:const Text('Sign out'),onTap:svc.signOut),
  ]);}
}
