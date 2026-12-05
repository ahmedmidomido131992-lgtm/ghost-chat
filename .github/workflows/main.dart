
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = "https://kyoqdrnjzjzwgyjasiwh.supabase.co";
const supabaseKey = "sb_publishable_Fy_MIgj-GmJBX1pEXF4Fvg_scVrgINa";

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  runApp(const GhostApp());
}
class GhostApp extends StatelessWidget {
  const GhostApp({super.key});
  @override Widget build(BuildContext context) {
    return MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: const Color(0xFF0A0A0A)), home: const ChatPage());
  }
}
class ChatPage extends StatefulWidget { const ChatPage({super.key}); @override State<ChatPage> createState() => _ChatPageState(); }
class _ChatPageState extends State<ChatPage> {
  final supabase = Supabase.instance.client;
  final ctrl = TextEditingController();
  late final String myId;
  List<Map<String,dynamic>> msgs = [];
  @override void initState() {
    super.initState();
    myId = 'ghost_${Random().nextInt(90000)+10000}';
    load();
    supabase.channel('msgs').onPostgresChanges(event: PostgresChangeEvent.insert, schema: 'public', table: 'messages', callback: (p){ load(); }).subscribe();
  }
  Future<void> load() async {
    final res = await supabase.from('messages').select().order('created_at', ascending: true).limit(100);
    setState(()=> msgs = List<Map<String,dynamic>>.from(res));
  }
  Future<void> send() async {
    final t = ctrl.text.trim(); if(t.isEmpty) return;
    ctrl.clear();
    final res = await supabase.from('messages').insert({'from_id': myId, 'to_id': 'global', 'text': t}).select().single();
    final id = res['id'];
    // disappearing after 5 seconds
    Future.delayed(const Duration(seconds: 5), () async {
      try { await supabase.from('messages').delete().eq('id', id); load(); } catch(_){}
    });
  }
  @override Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.black, title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('👻 Ghost Chat - LIVE', style: TextStyle(fontWeight: FontWeight.bold)), Text('ID: $myId  •  Online - Real Server', style: const TextStyle(fontSize: 11, color: Colors.greenAccent))])),
      body: Column(children: [
        Container(width: double.infinity, padding: const EdgeInsets.all(10), color: Colors.green.withOpacity(0.15), child: const Text('🟢 متصل بالسيرفر الحقيقي - الرسايل بتوصل بجد وبتتمسح بعد 5 ثواني', textAlign: TextAlign.center, style: TextStyle(fontSize: 12))),
        Expanded(child: msgs.isEmpty ? const Center(child: Text('لا توجد رسائل بعد\nابعت أول رسالة 👻', textAlign: TextAlign.center)) : ListView.builder(itemCount: msgs.length, itemBuilder: (c,i){
          final m = msgs[i]; final mine = m['from_id']==myId;
          return Align(alignment: mine?Alignment.centerRight:Alignment.centerLeft, child: Container(margin: const EdgeInsets.all(6), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: mine?Colors.deepPurple:Colors.grey[850], borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(m['from_id']??'', style: const TextStyle(fontSize: 10, color: Colors.grey)), Text(m['text']??'', style: const TextStyle(fontSize: 15))]))); 
        })),
        Padding(padding: const EdgeInsets.all(8), child: Row(children: [Expanded(child: TextField(controller: ctrl, decoration: InputDecoration(hintText: 'اكتب رسالة شبح...', filled: true, fillColor: Colors.grey[900], border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none)))), IconButton(onPressed: send, icon: const Icon(Icons.send, color: Colors.deepPurple))]))
      ]),
    );
  }
}
