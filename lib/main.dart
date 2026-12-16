import 'dart:io';
import 'dart:math' as math;
import 'package:archive/archive.dart';
import 'package:excel/excel.dart' as xls;
import 'package:file_picker/file_picker.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:signature/signature.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter/services.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

const brand = Color(0xFF0D535E);
const ink = Color(0xFF17313A);
const muted = Color(0xFF75868C);
const accent = Color(0xFF2D8A76);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.instance.open();
  runApp(const TnsApp());
}

class TnsApp extends StatelessWidget {
  const TnsApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'TNS Fitment Cert',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: brand, surface: const Color(0xFFF5F8F7)), scaffoldBackgroundColor: const Color(0xFFF5F8F7), appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF5F8F7), foregroundColor: ink, elevation: 0), inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE4EBE9))), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE4EBE9))), contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14)), cardTheme: CardThemeData(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFE7EEEC)))), fontFamily: 'Roboto'),
        home: const HomeScreen(),
      );
}

class Bus {
  final int? id;
  final String regNo, regYear, chassisNo, engineNo, make, model, rto, school, address, mobile;
  final String iccid, simNumber, portalUser, portalPass, imei, devid, sdCard;
  final List<String> photos;
  final String signaturePath;
  final bool completed;
  Bus({this.id, this.regNo='', this.regYear='', this.chassisNo='', this.engineNo='', this.make='', this.model='', this.rto='', this.school='', this.address='', this.mobile='', this.iccid='', this.simNumber='', this.portalUser='', this.portalPass='', this.imei='', this.devid='', this.sdCard='64 GB', this.photos=const [], this.signaturePath='', this.completed=false});
  factory Bus.fromMap(Map<String,dynamic> m) => Bus(id:m['id'] as int?, regNo:m['reg_no']??'', regYear:m['reg_year']??'', chassisNo:m['chassis_no']??'', engineNo:m['engine_no']??'', make:m['make']??'', model:m['model']??'', rto:m['rto']??'', school:m['school_name']??'', address:m['address']??'', mobile:m['mobile']??'', iccid:m['iccid']??'', simNumber:m['sim_number']??'', portalUser:m['portal_user']??'', portalPass:m['portal_pass']??'', imei:m['imei']??'', devid:m['devid']??'', sdCard:m['sd_card']??'64 GB', photos:((m['photos']??'') as String).isEmpty? <String>[]:(m['photos'] as String).split('|'), signaturePath:m['signature_path']??'', completed:(m['completed']??0)==1);
  Map<String,Object?> toMap() => {'id':id,'reg_no':regNo,'reg_year':regYear,'chassis_no':chassisNo,'engine_no':engineNo,'make':make,'model':model,'rto':rto,'school_name':school,'address':address,'mobile':mobile,'iccid':iccid,'sim_number':simNumber,'portal_user':portalUser,'portal_pass':portalPass,'imei':imei,'devid':devid,'sd_card':sdCard,'photos':photos.join('|'),'signature_path':signaturePath,'completed':completed?1:0};
}

class Store {
  Store._(); static final instance=Store._(); late Database db;
  Future<void> open() async { final dir=await getApplicationDocumentsDirectory(); db=await openDatabase(p.join(dir.path,'tns_fitment.db'),version:1,onCreate:(d,_) async {
    await d.execute('''CREATE TABLE buses(id INTEGER PRIMARY KEY AUTOINCREMENT,reg_no TEXT UNIQUE,reg_year TEXT,chassis_no TEXT,engine_no TEXT,make TEXT,model TEXT,rto TEXT,school_name TEXT,address TEXT,mobile TEXT,iccid TEXT,sim_number TEXT,portal_user TEXT,portal_pass TEXT,imei TEXT,devid TEXT,sd_card TEXT,photos TEXT,signature_path TEXT,completed INTEGER DEFAULT 0)''');
    await d.execute('CREATE TABLE settings(key TEXT PRIMARY KEY,value TEXT)');
    await d.execute('CREATE TABLE sim_mapping(iccid TEXT PRIMARY KEY,sim_number TEXT,portal_user TEXT,portal_pass TEXT)');
    const defaults={'dealer_name':'TECH NET SYSTEMS','dealer_address':'KOLATHUR, CHENNAI - 600099','rto':'RTO-KOLATHUR (TN05)','school_name':'','school_address':'','school_mobile':'','platform':'Woo Campus Fleet ERP','portal_password':'','certificate_prefix':'TNS2026,BSJT98,','invoice_no':'','invoice_date':'','master_invoice':'','warranty_letter':'','datasheet':''};
    for(final e in defaults.entries){await d.insert('settings',{'key':e.key,'value':e.value});}
  }); }
  Future<List<Bus>> buses({String query=''}) async { final rows=await db.query('buses',where:query.isEmpty?null:'reg_no LIKE ? OR school_name LIKE ?',whereArgs:query.isEmpty?null:['%$query%','%$query%'],orderBy:'reg_no COLLATE NOCASE'); return rows.map(Bus.fromMap).toList(); }
  Future<void> saveBus(Bus bus) async { final m=bus.toMap()..remove('id'); await db.insert('buses',m,conflictAlgorithm:ConflictAlgorithm.replace); }
  Future<void> importBus(Bus incoming) async { final rows=await db.query('buses',where:'reg_no=?',whereArgs:[incoming.regNo],limit:1); if(rows.isEmpty){await saveBus(incoming);return;} final old=Bus.fromMap(rows.first); final merged=Bus(id:old.id,regNo:incoming.regNo,regYear:incoming.regYear.isEmpty?old.regYear:incoming.regYear,chassisNo:incoming.chassisNo.isEmpty?old.chassisNo:incoming.chassisNo,engineNo:incoming.engineNo.isEmpty?old.engineNo:incoming.engineNo,make:incoming.make.isEmpty?old.make:incoming.make,model:incoming.model.isEmpty?old.model:incoming.model,rto:incoming.rto.isEmpty?old.rto:incoming.rto,school:incoming.school.isEmpty?old.school:incoming.school,address:incoming.address.isEmpty?old.address:incoming.address,mobile:incoming.mobile.isEmpty?old.mobile:incoming.mobile,iccid:incoming.iccid.isEmpty?old.iccid:incoming.iccid,simNumber:incoming.simNumber.isEmpty?old.simNumber:incoming.simNumber,portalUser:incoming.portalUser.isEmpty?old.portalUser:incoming.portalUser,portalPass:incoming.portalPass.isEmpty?old.portalPass:incoming.portalPass,imei:old.imei,devid:old.devid,sdCard:old.sdCard,photos:old.photos,signaturePath:old.signaturePath,completed:old.completed); final values=merged.toMap()..remove('id'); await db.update('buses',values,where:'id=?',whereArgs:[old.id]); }
  Future<String> setting(String key) async { final rows=await db.query('settings',columns:['value'],where:'key=?',whereArgs:[key],limit:1); return rows.isEmpty?'':(rows.first['value'] as String? ?? ''); }
  Future<void> setSetting(String key,String val) async { await db.insert('settings',{'key':key,'value':val},conflictAlgorithm:ConflictAlgorithm.replace); }
  Future<void> addSim(Map<String,dynamic> row) async {final id=(row['iccid']??'').toString().trim();if(id.isEmpty)return;final old=await findSim(id);String field(String key)=>((row[key]??'').toString().isEmpty?(old?[key]??'').toString():(row[key]??'').toString());await db.insert('sim_mapping',{'iccid':id,'sim_number':field('sim_number'),'portal_user':field('portal_user'),'portal_pass':field('portal_pass')},conflictAlgorithm:ConflictAlgorithm.replace);}
  Future<Map<String,Object?>?> findSim(String code) async {final rows=await db.query('sim_mapping',where:'iccid=?',whereArgs:[code],limit:1);return rows.isEmpty?null:rows.first;}
  Future<List<Map<String,Object?>>> settings() async=>db.query('settings');
}

class HomeScreen extends StatefulWidget { const HomeScreen({super.key}); @override State<HomeScreen> createState()=>_HomeScreenState(); }
class _HomeScreenState extends State<HomeScreen> {
  int tab=0; String search=''; List<Bus> items=[]; bool loading=true; int fleetTotal=0, fleetDone=0;
  @override void initState(){super.initState();refresh();}
  Future<void> refresh() async { final data=await Store.instance.buses(query:search); final all=await Store.instance.buses(); if(mounted)setState((){items=data;fleetTotal=all.length;fleetDone=all.where((b)=>b.completed).length;loading=false;}); }
  @override Widget build(BuildContext context){final done=fleetDone; return Scaffold(appBar:AppBar(title:Row(children:[Container(width:38,height:38,decoration:BoxDecoration(color:brand,borderRadius:BorderRadius.circular(12)),child:const Icon(Icons.directions_bus_filled,color:Colors.white,size:21)),const SizedBox(width:11),const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('TNS Fitment Cert',style:TextStyle(fontSize:17,fontWeight:FontWeight.w800)),Text('TECH NET SYSTEMS  ·  OFFLINE',style:TextStyle(fontSize:9,letterSpacing:1.15,color:muted,fontWeight:FontWeight.w700))])]),actions:[IconButton(onPressed:refresh,icon:const Icon(Icons.sync))]),body:tab==0?_dashboard(done):const SettingsScreen(),floatingActionButton:tab==0?FloatingActionButton.extended(onPressed:importExcel,backgroundColor:brand,foregroundColor:Colors.white,icon:const Icon(Icons.upload_file),label:const Text('Import fleet')):null,bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const [NavigationDestination(icon:Icon(Icons.grid_view_rounded),label:'Fleet'),NavigationDestination(icon:Icon(Icons.tune_rounded),label:'Project settings')]),);
  }
  Widget _dashboard(int done)=>RefreshIndicator(onRefresh:refresh,child:ListView(padding:const EdgeInsets.fromLTRB(18,8,18,110),children:[_hero(done),const SizedBox(height:19),TextField(onChanged:(v){search=v;refresh();},decoration:const InputDecoration(hintText:'Search reg. no. or school',prefixIcon:Icon(Icons.search),isDense:true)),const SizedBox(height:9),SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:exportAll,icon:const Icon(Icons.archive_outlined),label:const Text('Export All ZIP + Master Excel'),style:OutlinedButton.styleFrom(foregroundColor:brand,padding:const EdgeInsets.symmetric(vertical:13)))),const SizedBox(height:14),Row(children:[const Text('Fleet buses',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800,color:ink)),const Spacer(),Text('${items.length} records',style:const TextStyle(color:muted,fontSize:12))]),const SizedBox(height:10),if(loading)const Center(child:Padding(padding:EdgeInsets.all(30),child:CircularProgressIndicator())) else if(items.isEmpty)_empty() else ...items.map(_busTile)]));
  Widget _hero(int completed){return Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF0D535E),Color(0xFF13766C)],begin:Alignment.topLeft,end:Alignment.bottomRight),borderRadius:BorderRadius.circular(22)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('School fleet compliance',style:TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.w800)),SizedBox(height:5),Text('Vehicle CCTV installation packets',style:TextStyle(color:Color(0xFFD4EAE5),fontSize:12))])),Container(padding:const EdgeInsets.all(11),decoration:BoxDecoration(color:Colors.white.withValues(alpha:.14),borderRadius:BorderRadius.circular(14)),child:const Icon(Icons.verified_user_outlined,color:Colors.white))]),const SizedBox(height:22),Row(crossAxisAlignment:CrossAxisAlignment.end,children:[Text('$completed',style:const TextStyle(color:Colors.white,fontSize:34,fontWeight:FontWeight.w800,height:1)),const Padding(padding:EdgeInsets.only(bottom:4),child:Text(' completed',style:TextStyle(color:Colors.white70,fontSize:13))),const Spacer(),Text('$completed / ${fleetTotal==0?136:fleetTotal} Completed',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700,fontSize:15))]),const SizedBox(height:12),ClipRRect(borderRadius:BorderRadius.circular(8),child:LinearProgressIndicator(value:(completed/(fleetTotal==0?136:fleetTotal)).clamp(0,1).toDouble(),minHeight:7,backgroundColor:Colors.white24,color:const Color(0xFF9CE0BC))),const SizedBox(height:13),const Text('Pictor / BSJ T98  ·  Non-AI 4G dual-channel',style:TextStyle(color:Color(0xFFD4EAE5),fontSize:11))]));}
  Widget _empty()=>Container(padding:const EdgeInsets.all(30),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(18)),child:const Column(children:[Icon(Icons.directions_bus_outlined,size:34,color:muted),SizedBox(height:10),Text('No buses yet',style:TextStyle(fontWeight:FontWeight.w700)),SizedBox(height:5),Text('Import the fleet spreadsheet or add a vehicle manually.',textAlign:TextAlign.center,style:TextStyle(color:muted,fontSize:12))]));
  Widget _busTile(Bus b){return Card(child:InkWell(borderRadius:BorderRadius.circular(18),onTap:()=>openBus(b),child:Padding(padding:const EdgeInsets.all(14),child:Row(children:[Container(width:42,height:42,decoration:BoxDecoration(color:b.completed?const Color(0xFFE5F5EE):const Color(0xFFF0F3F2),borderRadius:BorderRadius.circular(13)),child:Icon(Icons.directions_bus_rounded,color:b.completed?accent:muted)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(b.regNo.isEmpty?'Registration pending':b.regNo,style:const TextStyle(fontWeight:FontWeight.w800,color:ink,fontSize:14)),const SizedBox(height:3),Text([b.make,b.model,b.school].where((x)=>x.isNotEmpty).join(' · ').ifEmpty('Vehicle details'),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:muted,fontSize:11))])),Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),decoration:BoxDecoration(color:b.completed?const Color(0xFFE5F5EE):const Color(0xFFFFF3DD),borderRadius:BorderRadius.circular(20)),child:Text(b.completed?'Completed':'Pending',style:TextStyle(color:b.completed?accent:const Color(0xFF9B6A12),fontWeight:FontWeight.w700,fontSize:10))),const SizedBox(width:5),const Icon(Icons.chevron_right,color:muted)]))));}
  Future<void> openBus(Bus b) async {await Navigator.push(context,MaterialPageRoute(builder:(_)=>FitmentScreen(bus:b)));refresh();}
  Future<void> importExcel() async {try{final result=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['xlsx'],withData:true);if(result==null)return;final bytes=result.files.single.bytes ?? await File(result.files.single.path!).readAsBytes();final book=xls.Excel.decodeBytes(bytes);final sheet=book.tables.values.first; if(sheet.rows.isEmpty)return; final headers=sheet.rows.first.map((c)=>(c?.value??'').toString().trim().toLowerCase()).toList(); String cell(List<dynamic> row,String key){final i=headers.indexOf(key);return i<0||i>=row.length?'':(row[i]?.value??'').toString().trim();} int count=0; for(final row in sheet.rows.skip(1)){final reg=cell(row,'reg_no'); if(reg.isEmpty)continue; final b=Bus(regNo:reg,regYear:cell(row,'reg_year'),chassisNo:cell(row,'chassis_no'),engineNo:cell(row,'engine_no'),make:cell(row,'make'),model:cell(row,'model'),rto:cell(row,'rto'),school:cell(row,'school_name'),address:cell(row,'address'),mobile:cell(row,'mobile'),iccid:cell(row,'iccid'),simNumber:cell(row,'sim_number'),portalUser:cell(row,'portal_user'),portalPass:cell(row,'portal_pass'));await Store.instance.importBus(b); if(b.iccid.isNotEmpty&&(b.simNumber.isNotEmpty||b.portalUser.isNotEmpty||b.portalPass.isNotEmpty))await Store.instance.addSim({'iccid':b.iccid,'sim_number':b.simNumber,'portal_user':b.portalUser,'portal_pass':b.portalPass});count++;} await refresh(); if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Imported $count bus records')));}catch(e){_msg('Could not import workbook: $e');}}
  Future<void> exportAll() async {try{final all=await Store.instance.buses();final workbook=xls.Excel.createExcel();final sheet=workbook['Fleet'];final headers=['reg_no','reg_year','chassis_no','engine_no','make','model','rto','school_name','address','mobile','iccid','sim_number','portal_user','portal_pass','imei','devid','status','certificate_pdf'];sheet.appendRow(headers.map((s)=>xls.TextCellValue(s)).toList());final zip=Archive();for(final b in all){sheet.appendRow([b.regNo,b.regYear,b.chassisNo,b.engineNo,b.make,b.model,b.rto,b.school,b.address,b.mobile,b.iccid,b.simNumber,b.portalUser,b.portalPass,b.imei,b.devid,b.completed?'Completed':'Pending',b.completed?'${b.regNo}_Fitment_Certificate.pdf':''].map((s)=>xls.TextCellValue(s)).toList());final file=File(p.join((await getApplicationDocumentsDirectory()).path,'${safeName(b.regNo)}_Fitment_Certificate.pdf'));if(await file.exists())zip.addFile(ArchiveFile(p.basename(file.path),await file.length(),await file.readAsBytes()));}final tmp=await getTemporaryDirectory();final xfile=File(p.join(tmp.path,'TNS_Fleet_Master.xlsx'))..writeAsBytesSync(workbook.encode()!);zip.addFile(ArchiveFile('TNS_Fleet_Master.xlsx',xfile.lengthSync(),xfile.readAsBytesSync()));final zfile=File(p.join(tmp.path,'TNS_Fleet_Export.zip'))..writeAsBytesSync(ZipEncoder().encode(zip)!);await Share.shareXFiles([XFile(zfile.path)],text:'TNS Fitment Cert • Fleet export');}catch(e){_msg('Export failed: $e');}}
  void _msg(String s)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));
}
extension NonEmpty on String {String ifEmpty(String fallback)=>isEmpty?fallback:this;}
String safeName(String value)=>value.replaceAll(RegExp(r'[^A-Za-z0-9_-]'),'_');

class SettingsScreen extends StatefulWidget {const SettingsScreen({super.key});@override State<SettingsScreen> createState()=>_SettingsScreenState();}
class _SettingsScreenState extends State<SettingsScreen>{final Map<String,TextEditingController> c={}; final fields={'dealer_name':'Dealer / Installer Name','dealer_address':'Dealer Address','rto':'RTO Jurisdiction','school_name':'School / Institution Name','school_address':'School Address','school_mobile':'School Mobile','platform':'Platform Partner','portal_password':'Default Portal Password','certificate_prefix':'Certificate Prefix','invoice_no':'GST Invoice No.','invoice_date':'GST Invoice Date'}; bool loaded=false;
 @override void initState(){super.initState();_load();} Future<void> _load()async{for(final e in fields.entries){c[e.key]=TextEditingController(text:await Store.instance.setting(e.key));}if(mounted)setState(()=>loaded=true);}
 @override void dispose(){for(final v in c.values){v.dispose();}super.dispose();}
 Future<void> _attach(String key,String filename)async{final r=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['pdf'],withData:true);if(r==null)return;final base=await getApplicationDocumentsDirectory();final dir=Directory(p.join(base.path,'compliance'))..createSync(recursive:true);final out=File(p.join(dir.path,filename));await out.writeAsBytes(r.files.single.bytes??await File(r.files.single.path!).readAsBytes(),flush:true);await Store.instance.setSetting(key,out.path);setState((){});}
 Future<void> _save()async{for(final e in c.entries){await Store.instance.setSetting(e.key,e.value.text.trim());}if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Project defaults saved on this device')));}
 @override Widget build(BuildContext context){if(!loaded)return const Center(child:CircularProgressIndicator());return ListView(padding:const EdgeInsets.fromLTRB(18,4,18,36),children:[_sectionHeader('Project profile','Details printed on each certificate'),...fields.entries.map((e)=>Padding(padding:const EdgeInsets.only(bottom:11),child:TextField(controller:c[e.key],keyboardType:e.key=='school_mobile'?TextInputType.phone:TextInputType.text,decoration:InputDecoration(labelText:e.value)))),const SizedBox(height:4),_sectionHeader('Master compliance PDFs','Stored securely in local app storage'),_attachment('master_invoice','Attach Master GST Invoice PDF','invoice_master.pdf'),_attachment('warranty_letter','Attach Pictor Warranty Letter PDF','warranty_letter.pdf'),_attachment('datasheet','Attach Pictor T98 Datasheet PDF','t98_datasheet.pdf'),const SizedBox(height:10),Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xFFEAF3F1),borderRadius:BorderRadius.circular(16)),child:const Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.lock_outline,color:brand,size:18),SizedBox(width:10),Expanded(child:Text('Offline-first storage. Fleet records, SIM mappings, photographs and PDFs remain on this device until you choose to share or export them.',style:TextStyle(color:ink,fontSize:12,height:1.4)))])),const SizedBox(height:18),FilledButton.icon(onPressed:_save,icon:const Icon(Icons.save_outlined),label:const Text('Save project settings'),style:FilledButton.styleFrom(backgroundColor:brand,padding:const EdgeInsets.symmetric(vertical:15)))]);}
 Widget _attachment(String key,String title,String filename){return FutureBuilder<String>(future:Store.instance.setting(key),builder:(context,s){final value=s.data??'';return Card(child:ListTile(leading:Container(width:42,height:42,decoration:BoxDecoration(color:value.isNotEmpty?const Color(0xFFE6F4EE):const Color(0xFFF1F4F3),borderRadius:BorderRadius.circular(12)),child:Icon(value.isNotEmpty?Icons.task_alt:Icons.picture_as_pdf_outlined,color:value.isNotEmpty?accent:muted)),title:Text(title,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w700)),subtitle:Text(value.isEmpty?'Not attached':p.basename(value),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11,color:muted)),trailing:TextButton(onPressed:()=>_attach(key,filename),child:Text(value.isEmpty?'Attach':'Replace'))));});}
}
Widget _sectionHeader(String title,String sub)=>Padding(padding:const EdgeInsets.fromLTRB(2,12,2,12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:17,color:ink)),const SizedBox(height:3),Text(sub,style:const TextStyle(color:muted,fontSize:11))]));

class FitmentScreen extends StatefulWidget {final Bus bus;const FitmentScreen({super.key,required this.bus});@override State<FitmentScreen> createState()=>_FitmentScreenState();}
class _FitmentScreenState extends State<FitmentScreen>{late Bus bus;final Map<String,TextEditingController> c={};final picker=ImagePicker();final sig=SignatureController(penStrokeWidth:2,penColor:brand,exportBackgroundColor:Colors.white);String sd='64 GB';bool busy=false;
 static const keys=['regNo','regYear','chassisNo','engineNo','make','model','rto','school','address','mobile','imei','devid','iccid','simNumber','portalUser','portalPass'];static const labels=['Registration number','Registration year','Chassis number','Engine number','Make','Model','RTO jurisdiction','School / institution','School address','School mobile','T98 IMEI · 15 digits','Terminal ID / DEVID · 12 digits','Airtel ICCID','SIM number','Woo Campus user ID','Portal password'];
 @override void initState(){super.initState();bus=widget.bus;sd=bus.sdCard;final vals=[bus.regNo,bus.regYear,bus.chassisNo,bus.engineNo,bus.make,bus.model,bus.rto,bus.school,bus.address,bus.mobile,bus.imei,bus.devid,bus.iccid,bus.simNumber,bus.portalUser,bus.portalPass];for(var i=0;i<keys.length;i++){c[keys[i]]=TextEditingController(text:vals[i]);}}
 @override void dispose(){for(final v in c.values){v.dispose();}sig.dispose();super.dispose();}
 String val(String key)=>c[key]!.text.trim();
 Future<void> scan(bool imei)async{final result=await Navigator.push<String>(context,MaterialPageRoute(builder:(_)=>ScanScreen(imei:imei)));if(result==null)return;if(imei){c['imei']!.text=result;c['devid']!.text=result.substring(3);}else{c['iccid']!.text=result;final mapping=await Store.instance.findSim(result);if(mapping!=null){c['simNumber']!.text=(mapping['sim_number']??'').toString();c['portalUser']!.text=(mapping['portal_user']??'').toString();c['portalPass']!.text=(mapping['portal_pass']??'').toString();}else{final defaultPass=await Store.instance.setting('portal_password');if(c['portalPass']!.text.isEmpty)c['portalPass']!.text=defaultPass;}}setState((){});}
 Future<void> photo(int i)async{final x=await picker.pickImage(source:ImageSource.camera);if(x==null)return;final dir=await getApplicationDocumentsDirectory();final photoDir=Directory(p.join(dir.path,'photos'))..createSync(recursive:true);final out=p.join(photoDir.path,'${safeName(val('regNo'))}_${i+1}.jpg');final decoded=img.decodeImage(await File(x.path).readAsBytes());final scale=decoded==null?1.0:math.min(1.0,math.min(800/decoded.width,600/decoded.height));final targetWidth=decoded==null?800:(decoded.width*scale).round().clamp(1,800).toInt();final targetHeight=decoded==null?600:(decoded.height*scale).round().clamp(1,600).toInt();final compressed=await FlutterImageCompress.compressAndGetFile(x.path,out,minWidth:targetWidth,minHeight:targetHeight,quality:75,format:CompressFormat.jpeg);if(compressed!=null){final next=[...bus.photos];while(next.length<4){next.add('');}next[i]=compressed.path;bus=Bus(id:bus.id,regNo:bus.regNo,regYear:bus.regYear,chassisNo:bus.chassisNo,engineNo:bus.engineNo,make:bus.make,model:bus.model,rto:bus.rto,school:bus.school,address:bus.address,mobile:bus.mobile,iccid:bus.iccid,simNumber:bus.simNumber,portalUser:bus.portalUser,portalPass:bus.portalPass,imei:bus.imei,devid:bus.devid,sdCard:sd,photos:next,signaturePath:bus.signaturePath,completed:bus.completed);setState((){});}}
 Future<void> save({bool makePdf=false})async{if(val('regNo').isEmpty){_toast('Registration number is required');return;}setState(()=>busy=true);try{String signaturePath=bus.signaturePath;if(sig.isNotEmpty){final data=await sig.toPngBytes();if(data!=null){final dir=await getApplicationDocumentsDirectory();Directory(p.join(dir.path,'photos')).createSync(recursive:true);signaturePath=p.join(dir.path,'photos','${safeName(val('regNo'))}_signature.png');await File(signaturePath).writeAsBytes(data);}}final saved=Bus(id:bus.id,regNo:val('regNo'),regYear:val('regYear'),chassisNo:val('chassisNo'),engineNo:val('engineNo'),make:val('make'),model:val('model'),rto:val('rto').ifEmpty(await Store.instance.setting('rto')),school:val('school').ifEmpty(await Store.instance.setting('school_name')),address:val('address').ifEmpty(await Store.instance.setting('school_address')),mobile:val('mobile').ifEmpty(await Store.instance.setting('school_mobile')),iccid:val('iccid'),simNumber:val('simNumber'),portalUser:val('portalUser'),portalPass:val('portalPass'),imei:val('imei'),devid:val('devid'),sdCard:sd,photos:bus.photos,signaturePath:signaturePath,completed:bus.photos.where((s)=>s.isNotEmpty).length==4&&val('imei').length==15);await Store.instance.saveBus(saved);if(saved.iccid.isNotEmpty)await Store.instance.addSim({'iccid':saved.iccid,'sim_number':saved.simNumber,'portal_user':saved.portalUser,'portal_pass':saved.portalPass});bus=saved;if(makePdf){final file=await CertificateBuilder.create(saved);if(mounted)await _showPdfActions(file);}else{_toast('Vehicle record saved offline');if(mounted)Navigator.pop(context);} }catch(e){_toast('Could not save: $e');}finally{if(mounted)setState(()=>busy=false);}}
 Future<void> _showPdfActions(File file)async{await showModalBottomSheet(context:context,showDragHandle:true,builder:(ctx)=>SafeArea(child:Padding(padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,children:[const Text('Certificate packet ready',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800,color:ink)),const SizedBox(height:5),Text(p.basename(file.path),style:const TextStyle(color:muted,fontSize:12)),const SizedBox(height:18),Row(children:[_actionButton(ctx,Icons.visibility_outlined,'Preview',()=>Navigator.push(ctx,MaterialPageRoute(builder:(_)=>PdfPreviewScreen(file:file)))),const SizedBox(width:8),_actionButton(ctx,Icons.print_outlined,'Print',()=>Printing.layoutPdf(onLayout:(_)=>file.readAsBytes())),const SizedBox(width:8),_actionButton(ctx,Icons.chat_outlined,'WhatsApp',()=>Share.shareXFiles([XFile(file.path)],text:'Vehicle CCTV Fitment Certificate – ${val('regNo')}'))]),const SizedBox(height:12)]))));}
 Widget _actionButton(BuildContext ctx,IconData icon,String title,VoidCallback action)=>Expanded(child:FilledButton.tonal(onPressed:action,style:FilledButton.styleFrom(padding:const EdgeInsets.symmetric(vertical:15)),child:Column(children:[Icon(icon),const SizedBox(height:5),Text(title,style:const TextStyle(fontSize:11))])));
 void _toast(String text)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(text)));
 @override Widget build(BuildContext context){return Scaffold(appBar:AppBar(title:Text(bus.regNo.isEmpty?'Vehicle fitment':'${bus.regNo} fitment',style:const TextStyle(fontSize:17,fontWeight:FontWeight.w800)),actions:[TextButton(onPressed:busy?null:()=>save(),child:const Text('Save'))]),body:ListView(padding:const EdgeInsets.fromLTRB(18,4,18,115),children:[_sectionHeader('Vehicle RC details','Imported details are editable'),...List.generate(10,(i)=>_field(i)),const SizedBox(height:10),_sectionHeader('Device & connectivity','Scan labels or enter the values manually'),Row(children:[Expanded(child:FilledButton.tonalIcon(onPressed:()=>scan(true),icon:const Icon(Icons.qr_code_scanner),label:const Text('Scan T98 IMEI'))),const SizedBox(width:8),Expanded(child:FilledButton.tonalIcon(onPressed:()=>scan(false),icon:const Icon(Icons.sim_card_outlined),label:const Text('Scan Airtel ICCID')))]),const SizedBox(height:12),...List.generate(6,(i)=>_field(i+10)),DropdownButtonFormField<String>(initialValue:sd,decoration:const InputDecoration(labelText:'MicroSD capacity'),items:const ['32 GB','64 GB','128 GB'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(),onChanged:(v)=>setState(()=>sd=v??'64 GB')),const SizedBox(height:8),_sectionHeader('Fitment evidence','Capture clear, well-lit photos on site'),...List.generate(4,(i)=>_photoCard(i)),_sectionHeader('Customer / transport in-charge signature','Optional — leave blank for a physical stamp or signature'),Container(height:140,decoration:BoxDecoration(color:Colors.white,border:Border.all(color:const Color(0xFFE4EBE9)),borderRadius:BorderRadius.circular(15)),child:Signature(controller:sig,backgroundColor:Colors.white)),Align(alignment:Alignment.centerRight,child:TextButton.icon(onPressed:sig.clear,icon:const Icon(Icons.restart_alt,size:17),label:const Text('Clear signature')))]),bottomNavigationBar:SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(18,8,18,12),child:FilledButton.icon(onPressed:busy?null:()=>save(makePdf:true),style:FilledButton.styleFrom(backgroundColor:brand,padding:const EdgeInsets.symmetric(vertical:16)),icon:busy?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Icon(Icons.picture_as_pdf_outlined),label:Text(busy?'Preparing packet…':'Generate compliance packet')))));}
 Widget _field(int i)=>Padding(padding:const EdgeInsets.only(bottom:10),child:TextField(controller:c[keys[i]],keyboardType:i==9?TextInputType.phone:TextInputType.text,decoration:InputDecoration(labelText:labels[i])));
 Widget _photoCard(int i){const names=['Vehicle With Camera 1 · Front windshield','Vehicle With Camera 2 · Cabin interior','Fitter Vehicle · Bus front + number plate','4G DVR · Mounted T98 unit'];final path=i<bus.photos.length?bus.photos[i]:'';return Card(child:InkWell(onTap:()=>photo(i),borderRadius:BorderRadius.circular(16),child:Padding(padding:const EdgeInsets.all(12),child:Row(children:[Container(width:65,height:58,decoration:BoxDecoration(color:const Color(0xFFF1F5F4),borderRadius:BorderRadius.circular(12)),child:path.isNotEmpty&&File(path).existsSync()?ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.file(File(path),fit:BoxFit.cover)):const Icon(Icons.add_a_photo_outlined,color:brand)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(names[i],style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700,color:ink)),const SizedBox(height:4),Text(path.isEmpty?'Tap to capture':'Photo saved on device',style:const TextStyle(fontSize:10,color:muted))])),const Icon(Icons.camera_alt_outlined,color:muted,size:20)]))));}
}

class ScanScreen extends StatefulWidget {final bool imei;const ScanScreen({super.key,required this.imei});@override State<ScanScreen> createState()=>_ScanScreenState();}
class _ScanScreenState extends State<ScanScreen>{bool found=false;@override Widget build(BuildContext context)=>Scaffold(backgroundColor:Colors.black,appBar:AppBar(backgroundColor:Colors.black,foregroundColor:Colors.white,title:Text(widget.imei?'Scan T98 IMEI':'Scan Airtel ICCID')),body:Stack(children:[MobileScanner(onDetect:(capture){if(found)return;for(final code in capture.barcodes){final value=code.rawValue??'';final valid=widget.imei?RegExp(r'^\d{15}$').hasMatch(value):RegExp(r'^8991\d{15,16}$').hasMatch(value);if(valid){found=true;Navigator.pop(context,value);return;}}}),Center(child:Container(width:300,height:150,decoration:BoxDecoration(border:Border.all(color:const Color(0xFF9CE0BC),width:3),borderRadius:BorderRadius.circular(18)))),Align(alignment:Alignment.bottomCenter,child:Container(margin:const EdgeInsets.all(24),padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:Colors.black.withValues(alpha:.65),borderRadius:BorderRadius.circular(15)),child:Text(widget.imei?'Frame the 15-digit numeric IMEI barcode.':'Frame an ICCID beginning 8991 (19–20 digits).',style:const TextStyle(color:Colors.white),textAlign:TextAlign.center)))]));}

class PdfPreviewScreen extends StatelessWidget{final File file;const PdfPreviewScreen({super.key,required this.file});@override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Certificate preview')),body:PdfPreview(build:(_)=>file.readAsBytes(),allowPrinting:false,allowSharing:false));}

class CertificateBuilder {
 static Future<File> create(Bus b) async {final pdf=pw.Document();final data=await rootBundle.load('assets/images/tns_seal.png');final seal=pw.MemoryImage(data.buffer.asUint8List());final photos=<pw.MemoryImage?>[];for(var i=0;i<4;i++){if(i<b.photos.length&&b.photos[i].isNotEmpty&&await File(b.photos[i]).exists()){photos.add(pw.MemoryImage(await File(b.photos[i]).readAsBytes()));}else{photos.add(null);}}final pw.MemoryImage? sigImage=b.signaturePath.isNotEmpty&&await File(b.signaturePath).exists()?pw.MemoryImage(await File(b.signaturePath).readAsBytes()):null;final now=DateFormat('dd MMM yyyy').format(DateTime.now());final prefix=await Store.instance.setting('certificate_prefix');final inv=await Store.instance.setting('invoice_no');final invDate=await Store.instance.setting('invoice_date');final rto=b.rto.ifEmpty(await Store.instance.setting('rto'));final school=b.school.ifEmpty(await Store.instance.setting('school_name'));final schoolAddress=b.address.ifEmpty(await Store.instance.setting('school_address'));final platform=await Store.instance.setting('platform');final dealerName=await Store.instance.setting('dealer_name');final dealerAddress=await Store.instance.setting('dealer_address');
 pw.Widget labelValue(String label,String value)=>pw.Container(padding:const pw.EdgeInsets.all(5),decoration:pw.BoxDecoration(border:pw.Border.all(color:PdfColor.fromHex('#DDE6E4'))),child:pw.Row(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[pw.SizedBox(width:92,child:pw.Text(label,style:pw.TextStyle(fontSize:7,color:PdfColor.fromHex('#5C7075'),fontWeight:pw.FontWeight.bold))),pw.Expanded(child:pw.Text(value.isEmpty?'—':value,style:const pw.TextStyle(fontSize:7.5)))]));
 pw.Widget section(String title,List<List<String>> rows)=>pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.stretch,children:[pw.Container(color:PdfColor.fromHex('#EAF2F0'),padding:const pw.EdgeInsets.symmetric(horizontal:7,vertical:4),child:pw.Text(title.toUpperCase(),style:pw.TextStyle(fontSize:8,fontWeight:pw.FontWeight.bold,color:PdfColor.fromHex('#0D535E')))),pw.Row(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[pw.Expanded(child:pw.Column(children:rows.take((rows.length+1)~/2).map((r)=>labelValue(r[0],r[1])).toList())),pw.Expanded(child:pw.Column(children:rows.skip((rows.length+1)~/2).map((r)=>labelValue(r[0],r[1])).toList()))])]);
 pdf.addPage(
   pw.Page(
     pageFormat: PdfPageFormat.a4,
     margin: const pw.EdgeInsets.fromLTRB(25, 22, 25, 18),
     build: (ctx) => pw.Column(
       crossAxisAlignment: pw.CrossAxisAlignment.stretch,
       children: [
         pw.Row(
           children: [
             pw.Expanded(
               child: pw.Column(
                 crossAxisAlignment: pw.CrossAxisAlignment.start,
                 children: [
                   pw.Text(dealerName, style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#0D535E'))),
                   pw.SizedBox(height: 3),
                   pw.Text('Vehicle CCTV Camera Installation & Warranty Certificate', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                 ],
               ),
             ),
             pw.Container(
               padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 6),
               decoration: pw.BoxDecoration(color: PdfColor.fromHex('#EAF2F0'), borderRadius: pw.BorderRadius.circular(6)),
               child: pw.Text('TAMIL NADU  •  RTO', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#0D535E'))),
             ),
           ],
         ),
         pw.SizedBox(height: 8),
         pw.Container(
           padding: const pw.EdgeInsets.all(7),
           decoration: pw.BoxDecoration(color: PdfColor.fromHex('#0D535E'), borderRadius: pw.BorderRadius.circular(4)),
           child: pw.Row(
             children: [
               pw.Expanded(child: pw.Text('CERTIFICATE  $prefix${b.regNo}', style: pw.TextStyle(fontSize: 8, color: PdfColors.white, fontWeight: pw.FontWeight.bold))),
               pw.Text('DATE  $now   •   GST  ${inv.ifEmpty('—')} / ${invDate.ifEmpty('—')}   •   TO  $rto', style: const pw.TextStyle(fontSize: 7, color: PdfColors.white)),
             ],
           ),
         ),
         pw.SizedBox(height: 7),
         section('Vehicle details', [['Registration No.', b.regNo], ['Reg. year', b.regYear], ['Chassis No.', b.chassisNo], ['Engine No.', b.engineNo], ['Make', b.make], ['Model', b.model]]),
         pw.SizedBox(height: 5),
         section('Owner & installer details', [['School / Institution', school], ['School address', schoolAddress], ['School mobile', b.mobile], ['Dealer / Installer', dealerName], ['Installer address', dealerAddress], ['Platform partner', platform]]),
         pw.SizedBox(height: 5),
         section('Product & connectivity', [['Camera 1', 'PICTOR / BSJ T98 4G FRONT (1080P, 3.6mm, 110°)'], ['Camera 2', 'PICTOR / BSJ T98 4G CABIN (1080P, 2.8mm, 140°)'], ['IMEI / Serial', b.imei], ['Terminal ID / DEVID', b.devid], ['Power & storage', '9-36V DC • MicroSD (Class 10) · ${b.sdCard}'], ['SIM network', 'AIRTEL 4G (airtelgprs.com) · ${b.simNumber}']]),
         pw.SizedBox(height: 5),
         pw.Row(
           crossAxisAlignment: pw.CrossAxisAlignment.start,
           children: [
             pw.Expanded(
               child: pw.Container(
                 padding: const pw.EdgeInsets.all(8),
                 decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColor.fromHex('#DDE6E4')), borderRadius: pw.BorderRadius.circular(4)),
                 child: pw.Column(
                   crossAxisAlignment: pw.CrossAxisAlignment.start,
                   children: [
                     pw.Text('WOO CAMPUS PORTAL LOGIN', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#0D535E'))),
                     pw.SizedBox(height: 5),
                     pw.Text('Portal: ${platform.ifEmpty('Woo Campus Fleet ERP')}', style: const pw.TextStyle(fontSize: 7.5)),
                     pw.Text('User ID: ${b.portalUser.ifEmpty('—')}', style: const pw.TextStyle(fontSize: 7.5)),
                     pw.Text('Password: ${b.portalPass.isEmpty ? '—' : b.portalPass}', style: const pw.TextStyle(fontSize: 7.5)),
                   ],
                 ),
               ),
             ),
             pw.SizedBox(width: 8),
             pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: 'REG:${b.regNo}\nIMEI:${b.imei}\nUSER:${b.portalUser}\nPASS:${b.portalPass}', width: 48, height: 48),
           ],
         ),
         pw.SizedBox(height: 5),
         pw.Row(
           children: List.generate(4, (i) => pw.Expanded(
             child: pw.Container(
               height: 67,
               margin: pw.EdgeInsets.only(right: i == 3 ? 0 : 4),
               decoration: pw.BoxDecoration(color: PdfColor.fromHex('#F1F5F4'), border: pw.Border.all(color: PdfColor.fromHex('#DDE6E4'))),
               child: pw.Column(
                 children: [
                   pw.Expanded(child: photos[i] == null ? pw.Center(child: pw.Text('PHOTO', style: pw.TextStyle(fontSize: 8, color: PdfColor.fromHex('#879699')))) : pw.Image(photos[i]!, fit: pw.BoxFit.cover)),
                   pw.Container(
                     width: double.infinity,
                     color: PdfColor.fromHex('#EAF2F0'),
                     padding: const pw.EdgeInsets.all(3),
                     child: pw.Text(['Front windshield', 'Cabin interior', 'Bus front + plate', 'Mounted T98 DVR'][i], textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 6)),
                   ),
                 ],
               ),
             ),
           )),
         ),
         pw.SizedBox(height: 5),
         pw.Container(
           padding: const pw.EdgeInsets.all(6),
           decoration: pw.BoxDecoration(color: PdfColor.fromHex('#F7F9F8'), border: pw.Border.all(color: PdfColor.fromHex('#DDE6E4'))),
           child: pw.Text(
             'DECLARATION: This certifies that the above vehicle is fitted with a Pictor / BSJ T98 non-AI 4G dual-channel CCTV camera system for school bus safety and fleet monitoring. The installation is completed and inspected for the vehicle identified above. The installation and supplied equipment carry a 12-month warranty subject to manufacturer terms. This document is issued for submission to the Tamil Nadu Transport Department / RTO and school authorities, including applicable directions of the Hon’ble Madras High Court and School Education Department. All vehicle and fitment particulars are recorded as supplied and verified at installation.',
             style: const pw.TextStyle(fontSize: 6.5, lineSpacing: 1.2),
           ),
         ),
         pw.SizedBox(height: 7),
         pw.Row(
           crossAxisAlignment: pw.CrossAxisAlignment.end,
           children: [
             pw.Expanded(
               child: pw.Column(
                 children: [
                   pw.Image(seal, width: 120, height: 47, fit: pw.BoxFit.contain),
                   pw.Container(height: 1, color: PdfColor.fromHex('#52676C')),
                   pw.SizedBox(height: 3),
                   pw.Text('Authorised Dealer / Installer Signature', style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold)),
                   pw.Text('$dealerName  ·  $dealerAddress', style: const pw.TextStyle(fontSize: 6)),
                 ],
               ),
             ),
             pw.SizedBox(width: 18),
             pw.Expanded(
               child: pw.Column(
                 children: [
                   if (sigImage != null) pw.Image(sigImage, height: 42) else pw.SizedBox(height: 47),
                   pw.Container(height: 1, color: PdfColor.fromHex('#52676C')),
                   pw.SizedBox(height: 3),
                   pw.Text('Customer / School Transport Signature', style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold)),
                   pw.Text('Name / seal', style: const pw.TextStyle(fontSize: 6)),
                 ],
               ),
             ),
           ],
         ),
       ],
     ),
   ),
 );
 final initial=await pdf.save(); final merged=sf.PdfDocument(inputBytes:Uint8List.fromList(initial)); for(final key in ['master_invoice','warranty_letter','datasheet']){final path=await Store.instance.setting(key);if(path.isEmpty||!await File(path).exists())continue;try{final source=sf.PdfDocument(inputBytes:await File(path).readAsBytes());for(var i=0;i<source.pages.count;i++){final page=source.pages[i];final template=page.createTemplate();merged.pageSettings=sf.PdfPageSettings()..size=Size(page.size.width,page.size.height)..margins.all=0;merged.pages.add().graphics.drawPdfTemplate(template,const Offset(0,0));}source.dispose();}catch(_){/* Invalid or password-protected attachment is skipped without losing the certificate. */}}
 final bytes=await merged.save();merged.dispose();final dir=await getApplicationDocumentsDirectory();final file=File(p.join(dir.path,'${safeName(b.regNo)}_Fitment_Certificate.pdf'));await file.writeAsBytes(bytes,flush:true);return file;
 }
}
