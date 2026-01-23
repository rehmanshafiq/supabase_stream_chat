import 'package:flutter/material.dart';
import 'package:stream_chat_flutter/stream_chat_flutter.dart';
import 'services/stream_service.dart';
import 'pages/splash_page.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        // Wrap entire app with StreamChat
        return StreamChat(
          client: StreamService().client,
          child: child!,
        );
      },
      home: const SplashPage(),
    );
  }
}