import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

// Sayfalar ve modeller
import 'package:kurumzili/views/login_page.dart';
import 'package:kurumzili/views/teacherhome_page.dart';
import 'package:kurumzili/views/ogretmen_qr_page.dart';
import 'package:kurumzili/views/yoneticihome_page.dart';
import 'package:kurumzili/views/siniflarhome_page.dart';
import 'package:kurumzili/views/veliekle_page.dart';
import 'package:kurumzili/views/profile_page.dart';
import 'package:kurumzili/views/ogretmenler_page.dart';
import 'model/user_model.dart';
import 'model/school_model.dart';
import 'firebase_options.dart';

// Bildirim kanalı tanımlama
const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'high_importance_channel',
  'Yüksek Öncelikli Bildirimler',
  description: 'Bu kanal yüksek öncelikli bildirimler için kullanılır.',
  importance: Importance.max,
);

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

// Arka planda bildirim işleyici
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  debugPrint('Handling a background message: ${message.messageId}');
  await _showNotification(message);
}

// Bildirimi gösterme fonksiyonu
Future<void> _showNotification(RemoteMessage message) async {
  const AndroidNotificationDetails androidPlatformChannelSpecifics =
      AndroidNotificationDetails(
    'high_importance_channel',
    'Yüksek Öncelikli Bildirimler',
    channelDescription: 'Bu kanal yüksek öncelikli bildirimler için kullanılır.',
    importance: Importance.max,
    priority: Priority.high,
    showWhen: true,
  );
  const NotificationDetails platformChannelSpecifics =
      NotificationDetails(android: androidPlatformChannelSpecifics);

  await flutterLocalNotificationsPlugin.show(
    message.messageId.hashCode,
    message.notification?.title ?? 'Bildirim',
    message.notification?.body ?? 'Yeni bir bildirim alındı.',
    platformChannelSpecifics,
    payload: message.data.toString(),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Yerel bildirimleri başlat
  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('app_icon'); // 'app_icon' yerine uygulamanızın ikon adını yazın
  final InitializationSettings initializationSettings =
      InitializationSettings(android: initializationSettingsAndroid);
  await flutterLocalNotificationsPlugin.initialize(initializationSettings);

  // Bildirim kanalını oluştur
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    setupFirebaseMessaging();
  }

  Future<void> setupFirebaseMessaging() async {
    try {
      // Bildirim izni talep et
      PermissionStatus status = await Permission.notification.request();
      if (status.isGranted) {
        debugPrint("Bildirim izni alındı");
      } else {
        debugPrint("Bildirim izni reddedildi");
      }

      // Ön planda bildirimleri dinle
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint(
          '📩 Foreground message: ${message.notification?.title} - ${message.notification?.body}',
        );
        _showNotification(message);
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('📲 Notification opened: ${message.notification?.title}');
        // Bildirime tıklanınca yönlendirme yapabilirsiniz
        // Örneğin: Navigator.pushNamed(context, '/somePage');
      });
    } catch (e, stack) {
      debugPrint("Firebase Messaging Error: $e");
      debugPrint("Stacktrace: $stack");
    }
  }

  Widget _errorPage(BuildContext context, String message) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hata')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(message),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pushNamedAndRemoveUntil(
                context,
                '/login',
                (route) => false,
              ),
              child: const Text('Giriş Sayfasına Dön'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Veli Uygulaması',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue),
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginPage(),
        '/teacherHome': (context) => Builder(
              builder: (context) {
                final args = ModalRoute.of(context)?.settings.arguments;
                if (args == null || args is! Users) {
                  return _errorPage(context, 'Kullanıcı bilgisi eksik.');
                }
                return TeacherHomePage(user: args);
              },
            ),
        '/ogretmenqr': (context) => Builder(
              builder: (context) {
                final args = ModalRoute.of(context)?.settings.arguments;
                if (args == null || args is! Users) {
                  return _errorPage(context, 'Kullanıcı bilgisi eksik.');
                }
                return OgretmenQrPage(user: args);
              },
            ),
        '/yoneticihome': (context) => Builder(
              builder: (context) {
                final args = ModalRoute.of(context)?.settings.arguments;
                if (args == null || args is! Users) {
                  return _errorPage(context, 'Kullanıcı bilgisi eksik.');
                }
                return YoneticihomePage(user: args);
              },
            ),
        '/ogretmenler': (context) => Builder(
              builder: (context) {
                final args = ModalRoute.of(context)?.settings.arguments;
                if (args == null || args is! Map<String, dynamic>) {
                  return _errorPage(context, 'Argümanlar eksik.');
                }
                final user = args['user'];
                final selectedSchool = args['selectedSchool'];
                final allowedSchools = args['allowedSchools'];
                if (user == null || user is! Users) {
                  return _errorPage(context, 'Kullanıcı bilgisi eksik.');
                }
                if (selectedSchool == null || selectedSchool is! Schools) {
                  return _errorPage(context, 'Okul bilgisi eksik.');
                }
                if (allowedSchools == null || allowedSchools is! List<Schools>) {
                  return _errorPage(context, 'İzin verilen okullar eksik.');
                }
                return OgretmenlerPage(
                  user: user,
                  selectedSchool: selectedSchool,
                  allowedSchools: allowedSchools,
                );
              },
            ),
        '/viewClasses': (context) => Builder(
              builder: (context) {
                final args = ModalRoute.of(context)?.settings.arguments;
                if (args == null ||
                    args is! Map<String, dynamic> ||
                    args['user'] is! Users) {
                  return _errorPage(context, 'Kullanıcı bilgisi eksik.');
                }
                return SiniflarHomePage(
                  user: args['user'] as Users,
                  selectedSchoolId: args['selectedSchoolId'] as String?,
                );
              },
            ),
        '/VeliEkle': (context) => Builder(
              builder: (context) {
                final args = ModalRoute.of(context)?.settings.arguments;
                if (args == null ||
                    args is! Map<String, dynamic> ||
                    args['allowedSchools'] is! List<Schools>) {
                  return _errorPage(context, 'Okul bilgisi eksik.');
                }
                return VelieklePage(
                  allowedSchools: args['allowedSchools'] as List<Schools>,
                );
              },
            ),
        '/profile': (context) => Builder(
              builder: (context) {
                final args = ModalRoute.of(context)?.settings.arguments;
                if (args == null || args is! Users) {
                  return _errorPage(context, 'Kullanıcı bilgisi eksik.');
                }
                return ProfilePage(user: args);
              },
            ),
      },
      onUnknownRoute: (settings) => MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Sayfa Bulunamadı')),
          body: Center(
            child: Text('404: ${settings.name} rotası bulunamadı.'),
          ),
        ),
      ),
    );
  }
}