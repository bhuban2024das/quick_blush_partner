import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:flutter/foundation.dart';
import '../utils/constants.dart';

Future<void> initializeTrackingService() async {
  if (kIsWeb) {
    print("Background service not supported on Web. Skipping calculation.");
    return;
  }
  
  final service = FlutterBackgroundService();

  // Setup notification channel for Android foreground service
  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'quickblush_vendor_tracking', // id
    'QuickBlush Tracking', // name
    description: 'This channel is used for tracking vendor location.', // description
    importance: Importance.low,
  );

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: false,
      isForegroundMode: true,
      notificationChannelId: 'quickblush_vendor_tracking',
      initialNotificationTitle: 'QuickBlush Partner',
      initialNotificationContent: 'Tracking location for new jobs...',
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
  );
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  return true;
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  // Only available for flutter 3.0.0 and later
  DartPluginRegistrant.ensureInitialized();

  // Allow the main UI to kill this background service on Logout
  service.on('stopService').listen((event) {
    service.stopSelf();
  });

  final dio = Dio();
  final initialToken = await AppConstants.storage.read(key: AppConstants.vendorTokenKey);

  // Initialize Socket.io Connection
  IO.Socket socket = IO.io(AppConstants.baseUrl, <String, dynamic>{
    'transports': ['websocket'],
    'path': '/api/socket.io',
    'autoConnect': false,
    if (initialToken != null) 'extraHeaders': {'Authorization': 'Bearer $initialToken'},
  });

  socket.connect();
  
  socket.onConnect((_) {
    print('BACKGROUND SOCKET CONNECTED');
  });

  socket.on('vendor:new_job_alert', (data) async {
    print('🔔 NEW JOB ALERT RECEIVED: $data');
    
    try {
      // 0. Only ring if this vendor is actually in the assigned list
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload(); // FORCE sync with main isolate disk changes!
      final dataStr = prefs.getString('VENDOR_DATA');
      if (dataStr != null) {
        final vendorData = jsonDecode(dataStr);
        final myVendorId = vendorData['_id'] ?? vendorData['id'];
        final List<dynamic>? assignedVendors = data['assignedVendors'];
        
        if (assignedVendors != null && myVendorId != null && !assignedVendors.contains(myVendorId)) {
          print('🔔 Alert ignored - not assigned to this vendor ($myVendorId)');
          return;
        }
      }

      // 1. Inform the foreground UI immediately!
      service.invoke('show_incoming_job', data);

      // 2. Safely initialize and show a system notification (in case app is buried)
      final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      await flutterLocalNotificationsPlugin.initialize(
        settings: const InitializationSettings(android: androidSettings),
      );

      const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        'quickblush_vendor_tracking', 'QuickBlush Tracking',
        importance: Importance.max, priority: Priority.high, fullScreenIntent: true,
      );
      
      await flutterLocalNotificationsPlugin.show(
        id: DateTime.now().millisecond,
        title: 'New Job Request! 💅',
        body: 'Tap to open the app and accept!',
        notificationDetails: const NotificationDetails(android: androidDetails),
        payload: jsonEncode(data),
      );
    } catch (e) {
      print('Error processing socket alert: $e');
    }
  });

  // This loop runs every 20 seconds to ping the location
  Timer.periodic(const Duration(seconds: 20), (timer) async {
    try {
      final token = await AppConstants.storage.read(key: AppConstants.vendorTokenKey);
      if (token == null || token.isEmpty) return;

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) return;

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high)
      );

      await dio.put(
        '${AppConstants.baseUrl}/api/vendors/location',
        data: {
          'lat': position.latitude,
          'lng': position.longitude,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );
      
      print("Location pinged: ${position.latitude}, ${position.longitude}");
    } catch (e) {
      print("Error pinging location: $e");
    }
  });
}
