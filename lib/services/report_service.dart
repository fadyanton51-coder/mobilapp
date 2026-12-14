import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import '../models/github_user.dart';
class ReportService {
 static Future<void> exportDeveloper(GithubUser user,List<GithubRepo> repos) async {
  final doc=pw.Document(); final stars=repos.fold<int>(0,(s,r)=>s+r.stars);
  final langs=<String,int>{};for(final r in repos){if(r.language.isNotEmpty&&r.language!='Unknown')langs[r.language]=(langs[r.language]??0)+1;}
  final sorted=langs.entries.toList()..sort((a,b)=>b.value.compareTo(a.value));
  doc.addPage(pw.MultiPage(pageFormat:PdfPageFormat.a4,build:(context)=>[
   pw.Header(level:0,child:pw.Text('GitHub DevHub — Developer Report')),
   pw.Text('Generated: ${DateTime.now().toIso8601String()}'),pw.SizedBox(height:18),
   pw.Text(user.name,style:pw.TextStyle(fontSize:22,fontWeight:pw.FontWeight.bold)),pw.Text('@${user.login}'),pw.Text(user.bio),pw.SizedBox(height:12),
   pw.Table.fromTextArray(data:[['Metric','Value'],['Followers','${user.followers}'],['Following','${user.following}'],['Public repositories','${user.publicRepos}'],['Stars in fetched repositories','$stars']]),
   pw.SizedBox(height:18),pw.Header(level:1,child:pw.Text('Languages')),pw.Table.fromTextArray(data:[['Language','Repository count'],...sorted.map((e)=>[e.key,'${e.value}'])]),
   pw.SizedBox(height:18),pw.Header(level:1,child:pw.Text('Top repositories')),
   ...([...repos]..sort((a,b)=>b.stars.compareTo(a.stars))).take(15).map((r)=>pw.Padding(padding:const pw.EdgeInsets.symmetric(vertical:4),child:pw.Text('${r.name}  •  ★ ${r.stars}  •  ${r.language}'))),
   pw.SizedBox(height:20),pw.Text('Data source: GitHub REST API. Language totals are based on the repositories returned by the API, not byte-level language statistics.')
  ])); await Printing.layoutPdf(onLayout:(format)async=>doc.save());
 }
}
