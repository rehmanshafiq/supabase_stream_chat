import 'package:chat_app_stream/pages/channel_list_page.dart';
import 'package:chat_app_stream/pages/channel_page.dart';
import 'package:chat_app_stream/pages/home_screen.dart';
import 'package:chat_app_stream/pages/login_page.dart';
import 'package:chat_app_stream/pages/splash_page.dart';
import 'package:flutter/material.dart';
import 'package:stream_chat_flutter/stream_chat_flutter.dart';

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.client,
    required this.channel,
  });

  final StreamChatClient client;

  final Channel channel;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SplashPage(client: client, channel: channel),
      // home: LoginPage(client: client, channel: channel),
      // builder: (context, widget) {
      //   return StreamChat(
      //     client: client,
      //     child: widget,
      //   );
      // },
      // home: StreamChannel(
      //   channel: channel,
      //   child: const ChannelListPage(),
      //   // child: const ChannelPage(),
      // ),
    );
  }
}