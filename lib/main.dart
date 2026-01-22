import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:stream_chat_flutter/stream_chat_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import 'app.dart';

final apiKey =
    // "b67pax5b2wdq";
    "tt3gqs998gs3";
final userToken =
    // "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VyX2lkIjoidHV0b3JpYWwtZmx1dHRlciJ9.S-MJpoSwDiqyXpUURgO5wVqJ4vKlIVFLSEyrFYCOE1c";
    "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VyX2lkIjoiMTQ4MzAxMyJ9.8ZRkk8pkpQSqmjR3EGUOHSJME4F2PNAZFJ3yWmg1dLk";

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: ".env");
  Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );

  final client = StreamChatClient(
    apiKey, logLevel: Level.INFO,
  );

  await client.connectUser(
    User(id: 'tutorial-flutter'),
    userToken,
  );

  final channel = client.channel(
    'messaging',
    id: 'flutterdevs',
  );
  await channel.watch();

  runApp(MyApp(
    client: client,
    channel: channel,
  ));
}


