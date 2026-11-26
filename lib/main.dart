import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data.dart';

final notificationsPlugin = FlutterLocalNotificationsPlugin();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await notificationsPlugin.initialize(
    const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
  );
  runApp(const RafiqAlKhayrApp());
}

class RafiqAlKhayrApp extends StatefulWidget {
  const RafiqAlKhayrApp({super.key});
  @override
  State<RafiqAlKhayrApp> createState() => _RafiqAlKhayrAppState();
}

class _RafiqAlKhayrAppState extends State<RafiqAlKhayrApp> {
  double _fontScale = 1.0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'رفيق الخير',
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'QomraNaskh',
        scaffoldBackgroundColor: const Color(0xFFFBF8F1),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0E3B2E),
          primary: const Color(0xFF0E3B2E),
          secondary: const Color(0xFFC8A252),
          surface: const Color(0xFFFBF8F1),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0E3B2E),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
        ),
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(_fontScale)),
        child: child!,
      ),
      home: MainAppShell(
        fontScale: _fontScale,
        onFontScaleChange: (v) => setState(() => _fontScale = v),
      ),
    );
  }
}

class MainAppShell extends StatefulWidget {
  final double fontScale;
  final ValueChanged<double> onFontScaleChange;
  const MainAppShell({super.key, required this.fontScale, required this.onFontScaleChange});
  @override
  State<MainAppShell> createState() => _MainAppShellState();
}

class _MainAppShellState extends State<MainAppShell> {
  final FlutterTts _tts = FlutterTts();
  int _tabIndex = 0;
  String _selectedChapter = kHisnChapters.first;
  bool _sunnahTab = true;
  int _tasbihIndex = 0;
  int _tasbihCurrent = 0;
  int _tasbihTotalToday = 0;
  int _salawatToday = 0;
  bool _voiceEnabled = true;
  bool _salawatAuto = true;
  final Set<int> _doneSteps = {};
  final Map<String, int> _adhkarCounts = {};
  Timer? _salawatTimer;

  @override
  void initState() {
    super.initState();
    _tts.setLanguage('ar-SA');
    _tts.setSpeechRate(0.46);
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _salawatToday = p.getInt('salawat_today') ?? 0;
      _tasbihTotalToday = p.getInt('tasbih_total') ?? 0;
      _voiceEnabled = p.getBool('voice_enabled') ?? true;
      _salawatAuto = p.getBool('salawat_auto') ?? true;
    });
    _restartSalawatTimer();
  }

  Future<void> _savePrefs() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('salawat_today', _salawatToday);
    await p.setInt('tasbih_total', _tasbihTotalToday);
    await p.setBool('voice_enabled', _voiceEnabled);
    await p.setBool('salawat_auto', _salawatAuto);
  }

  void _restartSalawatTimer() {
    _salawatTimer?.cancel();
    if (!_salawatAuto) return;
    _salawatTimer = Timer.periodic(const Duration(minutes: 30), (_) {
      _notifyAndSpeak('تذكير بالصلاة على النبي ﷺ', 'اللهم صلّ وسلّم وبارك على نبينا محمد وعلى آله وصحبه أجمعين.');
    });
  }

  Future<void> _notifyAndSpeak(String title, String body) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails('rafiq_alkhayr_ch', 'تذكيرات رفيق الخير', importance: Importance.high, priority: Priority.high),
    );
    await notificationsPlugin.show(DateTime.now().millisecondsSinceEpoch % 100000, title, body, details);
    if (_voiceEnabled) {
      await _tts.stop();
      await _tts.speak('$title. $body');
    }
  }

  @override
  void dispose() {
    _salawatTimer?.cancel();
    _tts.stop();
    super.dispose();
  }

  void _openGuideModal(GuideEntry g) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFBF8F1),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: g.section == 'bidah' ? const Color(0x228B2E2E) : const Color(0x22C8A252),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(g.category, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: g.section == 'bidah' ? const Color(0xFF8B2E2E) : const Color(0xFF9A7830))),
              ),
              const SizedBox(height: 8),
              Text(g.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0E3B2E))),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE7DEC9))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.evidence, style: const TextStyle(fontFamily: 'Amiri', fontSize: 19, color: Color(0xFF0E3B2E), height: 1.7)),
                    const SizedBox(height: 6),
                    Text('المصدر: ${g.source}', style: const TextStyle(fontSize: 12, color: Color(0xFF5D6B63))),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(g.explanation, style: const TextStyle(fontSize: 15, height: 1.7)),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0x140E3B2E), borderRadius: BorderRadius.circular(12)),
                child: Text('التطبيق العملي: ${g.action}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0E3B2E), height: 1.6)),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0E3B2E), foregroundColor: Colors.white),
                      onPressed: () => _tts.speak('${g.title}. ${g.evidence}. ${g.action}'),
                      icon: const Icon(Icons.volume_up_rounded, size: 18),
                      label: const Text('استماع صوتي'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: '${g.title}\n\n${g.evidence}\n(${g.source})\n\n${g.action}\n— تطبيق رفيق الخير'));
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ الفائدة لمشاركتها')));
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('نسخ للمشاركة'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSettingsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFFBF8F1),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('الإشعارات وحجم الخط', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Color(0xFF0E3B2E))),
              const SizedBox(height: 10),
              SwitchListTile(
                title: const Text('النطق الصوتي التلقائي للإشعارات'),
                value: _voiceEnabled,
                activeColor: const Color(0xFF0E3B2E),
                onChanged: (v) { setState(() => _voiceEnabled = v); setModalState(() {}); _savePrefs(); },
              ),
              SwitchListTile(
                title: const Text('تذكير دوري بالصلاة على النبي ﷺ'),
                value: _salawatAuto,
                activeColor: const Color(0xFF0E3B2E),
                onChanged: (v) { setState(() => _salawatAuto = v); setModalState(() {}); _savePrefs(); _restartSalawatTimer(); },
              ),
              const Text('حجم الخط:', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0E3B2E))),
              Slider(
                value: widget.fontScale,
                min: 0.85,
                max: 1.35,
                divisions: 5,
                activeColor: const Color(0xFF0E3B2E),
                onChanged: (v) { widget.onFontScaleChange(v); setModalState(() {}); },
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0E3B2E), foregroundColor: Colors.white),
                  onPressed: () => _notifyAndSpeak('تذكير رفيق الخير', 'اللهم صلّ وسلّم وبارك على نبينا محمد وعلى آله وصحبه أجمعين'),
                  icon: const Icon(Icons.notifications_active_rounded),
                  label: const Text('تجربة الإشعار الصوتي الآن'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFFFBF8F1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('عن التطبيق', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF0E3B2E), fontWeight: FontWeight.bold)),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('تطبيق رفيق الخير', style: TextStyle(fontFamily: 'Amiri', fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0E3B2E))),
            SizedBox(height: 8),
            Text('«خيرٌ تتعلمه، وسنةٌ تحييها، وعبادةٌ تحافظ عليها، وأثرٌ طيب تتركه»', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Amiri', fontSize: 16)),
            Divider(height: 24, color: Color(0xFFC8A252)),
            Text('م. عبدالرحمن المهدلي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0E3B2E))),
            SizedBox(height: 4),
            Directionality(textDirection: TextDirection.ltr, child: Text('+967 776768126', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF9A7830)))),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('إغلاق'))],
      ),
    );
  }

  Widget _buildHomeTab() {
    final sunnah = kGuides.firstWhere((e) => e.section == 'sunnah');
    final deed = kGuides.firstWhere((e) => e.section == 'deeds');
    final bidah = kGuides.firstWhere((e) => e.section == 'bidah');
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Positioned.fill(child: Image.asset('assets/images/hero_bg.png', fit: BoxFit.cover)),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [const Color(0xFF0E3B2E).withOpacity(0.28), const Color(0xFF08241C).withOpacity(0.86)],
                  ),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.handshake_rounded, size: 58, color: Color(0xFFE5CFA0)),
                    SizedBox(height: 10),
                    Text('رفيق الخير', style: TextStyle(fontFamily: 'Amiri', fontSize: 34, fontWeight: FontWeight.bold, color: Color(0xFFE5CFA0))),
                    SizedBox(height: 4),
                    Text('رفيقك إلى الطاعة والاستقامة', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    SizedBox(height: 12),
                    Text('«أحب الأعمال إلى الله أدومها وإن قلّ»', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Amiri', fontSize: 18, color: Colors.white)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE7DEC9))),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: const Color(0x1EC8A252), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.favorite_rounded, color: Color(0xFF9A7830), size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('الصلاة على النبي ﷺ', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0E3B2E))),
                    Text('صليت اليوم: $_salawatToday مرة', style: const TextStyle(fontSize: 12, color: Color(0xFF5D6B63))),
                  ],
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0E3B2E), foregroundColor: Colors.white),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  setState(() => _salawatToday++);
                  _savePrefs();
                  _notifyAndSpeak('الصلاة على النبي ﷺ', 'اللهم صلّ وسلّم وبارك على نبينا محمد');
                },
                child: const Text('صلِّ عليه ﷺ'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text('أقسام رفيق الخير', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0E3B2E))),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.35,
          children: [
            _pillarCard('حصن المسلم', 'أذكار الصباح والمساء والنوم كاملة', Icons.menu_book_rounded, 1),
            _pillarCard('أعمال الخير', 'إرشادات وخطوات الخير والتذكير', Icons.volunteer_activism_rounded, 2),
            _pillarCard('سنن وبدع', 'منهج أهل السنة والجماعة', Icons.verified_rounded, 3),
            _pillarCard('المسبحة والذكر', 'عداد تسبيح واستغفار وتكبير', Icons.touch_app_rounded, 4),
          ],
        ),
        const SizedBox(height: 16),
        const Text('تذكيرات اليوم', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0E3B2E))),
        const SizedBox(height: 8),
        for (final g in [sunnah, deed, bidah]) _guideTile(g),
      ],
    );
  }

  Widget _pillarCard(String title, String sub, IconData icon, int targetTab) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => setState(() => _tabIndex = targetTab),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE7DEC9))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: const Color(0x140E3B2E), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: const Color(0xFF0E3B2E), size: 22),
            ),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0E3B2E))),
            Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Color(0xFF5D6B63))),
          ],
        ),
      ),
    );
  }

  Widget _guideTile(GuideEntry g) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFE7DEC9))),
      child: ListTile(
        title: Text(g.title, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0E3B2E))),
        subtitle: Text(g.summary, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_left_rounded, color: Color(0xFFC8A252)),
        onTap: () => _openGuideModal(g),
      ),
    );
  }

  Widget _buildHisnTab() {
    final items = kHisnAdhkar.where((e) => e.chapter == _selectedChapter).toList();
    return Column(
      children: [
        SizedBox(
          height: 54,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            itemCount: kHisnChapters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final ch = kHisnChapters[i];
              final selected = ch == _selectedChapter;
              return ChoiceChip(
                label: Text(ch, style: TextStyle(color: selected ? Colors.white : const Color(0xFF0E3B2E), fontWeight: FontWeight.w600, fontSize: 12)),
                selected: selected,
                selectedColor: const Color(0xFF0E3B2E),
                backgroundColor: Colors.white,
                onSelected: (_) => setState(() => _selectedChapter = ch),
              );
            },
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            itemCount: items.length,
            itemBuilder: (_, i) {
              final d = items[i];
              final cur = _adhkarCounts[d.id] ?? 0;
              final done = cur >= d.count;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: done ? const Color(0xFFF3EFE4) : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: done ? const Color(0xFFC8A252) : const Color(0xFFE7DEC9)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(d.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0E3B2E)))),
                        IconButton(icon: const Icon(Icons.volume_up_rounded, size: 20, color: Color(0xFF9A7830)), onPressed: () => _tts.speak('${d.title}. ${d.text}')),
                        IconButton(
                          icon: const Icon(Icons.copy_rounded, size: 18, color: Color(0xFF5D6B63)),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: '${d.title}\n${d.text}\n(${d.source})'));
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ الذكر')));
                          },
                        ),
                      ],
                    ),
                    Text(d.text, style: const TextStyle(fontFamily: 'Amiri', fontSize: 19, height: 1.9, color: Color(0xFF1E2A24))),
                    const SizedBox(height: 6),
                    Text(d.source, style: const TextStyle(fontSize: 11, color: Color(0xFF5D6B63))),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: done ? const Color(0xFFC8A252) : const Color(0xFF0E3B2E),
                              foregroundColor: done ? const Color(0xFF08241C) : Colors.white,
                            ),
                            onPressed: () {
                              if (!done) {
                                HapticFeedback.lightImpact();
                                setState(() => _adhkarCounts[d.id] = cur + 1);
                              }
                            },
                            child: Text(done ? 'اكتمل ($cur / ${d.count})' : 'اضغط للتكرار: $cur / ${d.count}'),
                          ),
                        ),
                        if (cur > 0) ...[
                          const SizedBox(width: 8),
                          TextButton(onPressed: () => setState(() => _adhkarCounts[d.id] = 0), child: const Text('إعادة')),
                        ],
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDeedsTab() {
    final deeds = kGuides.where((e) => e.section == 'deeds').toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFF0E3B2E), borderRadius: BorderRadius.circular(18)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('خطوات الخير اليومية (${_doneSteps.length} / ${kDailySteps.length})', style: const TextStyle(color: Color(0xFFE5CFA0), fontWeight: FontWeight.bold, fontSize: 17)),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: _doneSteps.length / kDailySteps.length, backgroundColor: Colors.white24, color: const Color(0xFFC8A252)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < kDailySteps.length; i++)
          Card(
            color: Colors.white,
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 6),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFE7DEC9))),
            child: CheckboxListTile(
              value: _doneSteps.contains(i),
              activeColor: const Color(0xFF0E3B2E),
              title: Text(kDailySteps[i], style: const TextStyle(fontSize: 14)),
              onChanged: (_) => setState(() => _doneSteps.contains(i) ? _doneSteps.remove(i) : _doneSteps.add(i)),
            ),
          ),
        const SizedBox(height: 14),
        const Text('إرشادات وأبواب فعل الخير', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0E3B2E))),
        const SizedBox(height: 8),
        for (final d in deeds) _guideTile(d),
      ],
    );
  }

  Widget _buildSunnahBidahTab() {
    final list = kGuides.where((e) => e.section == (_sunnahTab ? 'sunnah' : 'bidah')).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: Center(child: Text('سنن نبوية ثابتة', style: TextStyle(color: _sunnahTab ? Colors.white : const Color(0xFF0E3B2E), fontWeight: FontWeight.bold))),
                  selected: _sunnahTab,
                  selectedColor: const Color(0xFF0E3B2E),
                  backgroundColor: Colors.white,
                  onSelected: (_) => setState(() => _sunnahTab = true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ChoiceChip(
                  label: Center(child: Text('التحذير من البدع', style: TextStyle(color: !_sunnahTab ? Colors.white : const Color(0xFF8B2E2E), fontWeight: FontWeight.bold))),
                  selected: !_sunnahTab,
                  selectedColor: const Color(0xFF8B2E2E),
                  backgroundColor: Colors.white,
                  onSelected: (_) => setState(() => _sunnahTab = false),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [for (final g in list) _guideTile(g)],
          ),
        ),
      ],
    );
  }

  Widget _buildTasbihTab() {
    final preset = kTasbihPresets[_tasbihIndex];
    final target = preset.$3;
    final progress = (_tasbihCurrent / target).clamp(0.0, 1.0);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: kTasbihPresets.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final p = kTasbihPresets[i];
              final sel = i == _tasbihIndex;
              return ChoiceChip(
                label: Text(p.$2.length > 22 ? '${p.$2.substring(0, 22)}...' : p.$2, style: TextStyle(fontSize: 12, color: sel ? Colors.white : const Color(0xFF0E3B2E))),
                selected: sel,
                selectedColor: const Color(0xFF0E3B2E),
                backgroundColor: Colors.white,
                onSelected: (_) => setState(() { _tasbihIndex = i; _tasbihCurrent = 0; }),
              );
            },
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFE7DEC9))),
          child: Column(
            children: [
              Text(preset.$2, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Amiri', fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0E3B2E))),
              const SizedBox(height: 22),
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  setState(() {
                    _tasbihCurrent = (_tasbihCurrent >= target) ? 1 : _tasbihCurrent + 1;
                    _tasbihTotalToday++;
                  });
                  _savePrefs();
                },
                child: SizedBox(
                  width: 190,
                  height: 190,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(width: 190, height: 190, child: CircularProgressIndicator(value: progress, strokeWidth: 10, backgroundColor: const Color(0xFFE7DEC9), color: const Color(0xFF0E3B2E))),
                      Container(
                        width: 158,
                        height: 158,
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF0E3B2E)),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('$_tasbihCurrent', style: const TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: Color(0xFFE5CFA0))),
                            Text('من $target', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton.icon(onPressed: () => setState(() => _tasbihCurrent = 0), icon: const Icon(Icons.refresh_rounded, size: 18), label: const Text('تصفير العداد')),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(onPressed: () => _tts.speak(preset.$2), icon: const Icon(Icons.volume_up_rounded, size: 18), label: const Text('نطق الذكر')),
                ],
              ),
              const SizedBox(height: 12),
              Text('مجموع تسبيحاتك اليوم: $_tasbihTotalToday', style: const TextStyle(fontSize: 13, color: Color(0xFF5D6B63), fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['رفيق الخير', 'حصن المسلم', 'أعمال الخير', 'سنن وبدع', 'المسبحة والذكر'];
    final views = [_buildHomeTab(), _buildHisnTab(), _buildDeedsTab(), _buildSunnahBidahTab(), _buildTasbihTab()];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tabIndex], style: const TextStyle(fontFamily: 'Amiri', fontSize: 22, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.notifications_active_outlined), onPressed: _showSettingsSheet, tooltip: 'الإشعارات والإعدادات'),
          IconButton(icon: const Icon(Icons.info_outline_rounded), onPressed: _showAboutDialog, tooltip: 'عن التطبيق'),
        ],
      ),
      body: views[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0x26C8A252),
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded, color: Color(0xFF0E3B2E)), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book_rounded, color: Color(0xFF0E3B2E)), label: 'حصن المسلم'),
          NavigationDestination(icon: Icon(Icons.volunteer_activism_outlined), selectedIcon: Icon(Icons.volunteer_activism_rounded, color: Color(0xFF0E3B2E)), label: 'الخير'),
          NavigationDestination(icon: Icon(Icons.verified_outlined), selectedIcon: Icon(Icons.verified_rounded, color: Color(0xFF0E3B2E)), label: 'سنن وبدع'),
          NavigationDestination(icon: Icon(Icons.touch_app_outlined), selectedIcon: Icon(Icons.touch_app_rounded, color: Color(0xFF0E3B2E)), label: 'المسبحة'),
        ],
      ),
    );
  }
}
