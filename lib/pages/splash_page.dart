import 'package:chat_app_stream/pages/home_screen.dart';
import 'package:chat_app_stream/pages/login_page.dart';
import 'package:flutter/material.dart';
import 'package:stream_chat_flutter/stream_chat_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SplashPage extends StatefulWidget {
  final StreamChatClient client;
  final Channel channel;
  const SplashPage({super.key, required this.client,
    required this.channel,});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  final supabase = Supabase.instance.client;

  nextscreen() async {
    await Future.delayed(const Duration(seconds: 2));
    if (supabase.auth.currentSession == null) {
      Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (context) => LoginPage(client: widget.client, channel: widget.channel)
      ));
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (context) => HomeScreen(client: widget.client, channel: widget.channel)
      ));
    }
  }

  @override
  void initState() {
    nextscreen();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: FlutterLogo(size: 100,),
      ),
    );
  }
}
