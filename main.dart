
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
  @override Widget build(BuildContext context) => MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: const Color(0xFF0B141A), appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF1F2C34))).copyWith(scaffoldBackgroundColor: const Color(0xFF0A0A0A)), home: const GroupsPage());
}
class GroupsPage extends StatefulWidget { const GroupsPage({super.key}); @override State<GroupsPage> createState() => _GroupsPageState(); }
class _GroupsPageState extends State<GroupsPage> {
  final supabase = Supabase.instance.client;
  late final String myId;
  List<Map<String,dynamic>> groups = [];
  @override void initState() { super.initState(); myId = 'ghost_${Random().nextInt(90000)+10000}'; load(); }
  Future<void> load() async {
    try { final res = await supabase.from('groups').select().order('created_at', ascending: false).limit(50); setState(()=> groups = List<Map<String,dynamic>>.from(res)); } catch(e) { setState(()=> groups = []); }
  }
  String makeCode() { const chars='ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; return List.generate(6, (_)=> chars[Random().nextInt(chars.length)]).join(); }
  Future<void> createGroup() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(context: context, builder: (c)=> AlertDialog(title: const Text('اعمل جروب جديد 👥'), content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'اسم الجروب')), actions: [TextButton(onPressed: ()=> Navigator.pop(c), child: const Text('الغاء')), ElevatedButton(onPressed: ()=> Navigator.pop(c, ctrl.text.trim()), child: const Text('اعمل'))]));
    if(name==null || name.isEmpty) return;
    final code = makeCode();
    try { await supabase.from('groups').insert({'name': name, 'code': code, 'created_by': myId}); } catch(e) {}
    load();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('اتعمل! كود الجروب: $code ابعته لصحابك')));
  }
  Future<void> joinByCode() async {
    final ctrl = TextEditingController();
    final code = await showDialog<String>(context: context, builder: (c)=> AlertDialog(title: const Text('ادخل بكود 🔑'), content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'مثال: AB12CD')), actions: [TextButton(onPressed: ()=> Navigator.pop(c), child: const Text('الغاء')), ElevatedButton(onPressed: ()=> Navigator.pop(c, ctrl.text.trim().toUpperCase()), child: const Text('ادخل'))]));
    if(code==null || code.isEmpty) return;
    try { final res = await supabase.from('groups').select().eq('code', code).maybeSingle(); if(res!=null){ openChat(res); } else { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الكود غلط، اتأكد منه'))); } } catch(e) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('في مشكلة، اتأكد انك عملت جدول groups'))); }
  }
  void openChat(Map<String,dynamic> g){ Navigator.push(context, MaterialPageRoute(builder: (_)=> GroupChatPage(group: g, myId: myId))); }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('👻 Ghost Chat - LIVE\n$myId • Online - Real Server')),
    body: Column(children: [
      Container(padding: const EdgeInsets.all(12), color: Colors.green.withOpacity(0.15), child: const Row(children: [Icon(Icons.check_circle, color: Colors.green), SizedBox(width: 8), Expanded(child: Text('متصل بالسيرفر الحقيقي - الجروبات بتتمسح بعد 5 ثواني'))])),
      Padding(padding: const EdgeInsets.all(12), child: Row(children: [Expanded(child: ElevatedButton(onPressed: createGroup, child: const Text('➕ اعمل جروب'))), const SizedBox(width: 8), Expanded(child: OutlinedButton(onPressed: joinByCode, child: const Text('🔑 ادخل بكود')))])),
      Expanded(child: groups.isEmpty ? const Center(child: Text('لا توجد جروبات بعد\nاعمل أول جروب 👻')) : ListView.builder(itemCount: groups.length, itemBuilder: (c,i){ final g=groups[i]; return Card(child: ListTile(leading: const CircleAvatar(child: Text('👥')), title: Text(g['name']??'جروب'), subtitle: Text('كود: ${g['code']??''}'), trailing: const Icon(Icons.arrow_forward_ios), onTap: ()=> openChat(g))); })),
    ]),
    floatingActionButton: FloatingActionButton(onPressed: load, child: const Icon(Icons.refresh)),
  );
}
class GroupChatPage extends StatefulWidget { final Map<String,dynamic> group; final String myId; const GroupChatPage({super.key, required this.group, required this.myId}); @override State<GroupChatPage> createState() => _GroupChatPageState(); }
class _GroupChatPageState extends State<GroupChatPage> {
  final supabase = Supabase.instance.client; final ctrl = TextEditingController(); List<Map<String,dynamic>> msgs=[];
  String get code => widget.group['code'].toString();
  @override void initState(){ super.initState(); load(); supabase.channel('msgs-$code').onPostgresChanges(event: PostgresChangeEvent.insert, schema: 'public', table: 'messages', callback: (p){ load(); }).subscribe(); }
  Future<void> load() async { try{ final res = await supabase.from('messages').select().eq('to_id', code).order('created_at', ascending: true).limit(100); setState(()=> msgs = List<Map<String,dynamic>>.from(res)); }catch(e){} }
  Future<void> send() async { final t=ctrl.text.trim(); if(t.isEmpty) return; ctrl.clear(); final res = await supabase.from('messages').insert({'from_id': widget.myId, 'to_id': code, 'text': t}).select().single(); final id=res['id']; Future.delayed(const Duration(seconds: 5), () async { try{ await supabase.from('messages').delete().eq('id', id); load(); }catch(_){} }); }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text('👥 ${widget.group['name']}\nكود: $code - ابعته لصحابك')), body: Column(children: [Expanded(child: msgs.isEmpty ? const Center(child: Text('لا توجد رسائل بعد\nابعت أول رسالة 👻')) : ListView.builder(itemCount: msgs.length, itemBuilder: (c,i){ final m=msgs[i]; final mine=m['from_id']==widget.myId; return Align(alignment: mine? Alignment.centerRight: Alignment.centerLeft, child: Container(margin: const EdgeInsets.all(6), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: mine? Colors.purple: Colors.grey[800], borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(m['from_id']??'', style: const TextStyle(fontSize: 11, color: Colors.white70)), Text(m['text']??'', style: const TextStyle(fontSize: 16))]))); })), Row(children: [Expanded(child: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'اكتب رسالة شبح...'))), IconButton(onPressed: send, icon: const Icon(Icons.send, color: Colors.purple))])]));
}
