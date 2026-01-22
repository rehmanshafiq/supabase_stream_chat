import 'package:chat_app_stream/pages/home_screen.dart';
import 'package:chat_app_stream/pages/login_page.dart';
import 'package:flutter/material.dart';
import 'package:stream_chat_flutter/stream_chat_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RegisterPage extends StatefulWidget {
  final StreamChatClient client;
  final Channel channel;

  const RegisterPage({super.key, required this.client,
    required this.channel,});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool isLoading = false;
  final supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Register Page'),
      ),
      body: ListView(
        padding: EdgeInsets.all(16.0),
        children: [
          TextFormField(
            controller: emailController,
            decoration: InputDecoration(
              labelText: 'Email',
              border: OutlineInputBorder(),
            ),
          ),
          SizedBox(height: 16.0),
          TextFormField(
            controller: passwordController,
            decoration: InputDecoration(
              labelText: 'Email',
              border: OutlineInputBorder(),
            ),
          ),
          SizedBox(height: 16.0),
          isLoading ? Center(child: CircularProgressIndicator()) :
          ElevatedButton(
            onPressed: () {
              register();
            },
            child: Text('Register'),
          ),
          SizedBox(height: 16.0),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => LoginPage(
                    client: widget.client,
                    channel: widget.channel,
                  ),
                ),
              );
            },
            child: Text('Already have an account? Login' ),
          ),
        ],
      ),
    );
  }

  register() async {
    setState(() {
      isLoading = true;
    });
    try {
      final result = await supabase.auth.signUp(
        email: emailController.text,
        password: passwordController.text,
      );
      if (result.user != null && result.session != null) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => HomeScreen(
              client: widget.client,
              channel: widget.channel,
            ),
          ), (route) => false,
        );
      } else {
        print('Login failed');
      }
    } catch (e) {
      print('Login error: ${e.toString()}');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }
}
