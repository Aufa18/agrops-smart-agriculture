import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────────────────────
// AGROPS v2 — dirancang ulang dari pemetaan kebutuhan staf greenhouse.
// Spec v1 hanya referensi fungsional. Keputusan: antrean rute, denah blok,
// pindai sebagai aksi primer, catat < 30 detik. Tanpa gradien/KPI/banner.
// Jalankan: flutter run -t lib/main_v2.dart · board: /?board=1
// ─────────────────────────────────────────────────────────────────────────────

void main() => runApp(const AgropsV2App());

class C2 {
  static const paper = Color(0xFFF7F6F1);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF191C19);
  static const muted = Color(0xFF6B7268);
  static const faint = Color(0xFF9AA096);
  static const line = Color(0xFFE4E2D9);
  static const fill = Color(0xFFECEAE2);
  static const forest = Color(0xFF205C40);
  static const forestTint = Color(0xFFE3EDE4);
  static const amber = Color(0xFFB45309);
  static const amberTint = Color(0xFFF7EBDD);
  static const red = Color(0xFFB42318);
  static const slate = Color(0xFF31556E);
}

ThemeData themeV2() => ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: C2.paper,
  fontFamily: 'Inter',
  colorScheme: ColorScheme.fromSeed(
    seedColor: C2.forest,
    primary: C2.forest,
    surface: C2.surface,
  ),
  textTheme: const TextTheme(
    headlineMedium: TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.8,
      color: C2.ink,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.4,
      color: C2.ink,
    ),
    titleMedium: TextStyle(
      fontSize: 15.5,
      fontWeight: FontWeight.w600,
      color: C2.ink,
    ),
    bodyMedium: TextStyle(fontSize: 14, height: 1.45, color: C2.ink),
    bodySmall: TextStyle(fontSize: 12.5, height: 1.4, color: C2.muted),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: C2.surface,
    hintStyle: const TextStyle(color: C2.faint, fontSize: 14),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: C2.line),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: C2.line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: C2.ink, width: 1.4),
    ),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: C2.ink,
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(50),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
      ),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: C2.ink,
      minimumSize: const Size.fromHeight(50),
      side: const BorderSide(color: Color(0xFFCFCDBF)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
      ),
    ),
  ),
);

// ── Data ─────────────────────────────────────────────────────────────────────
enum BedStatus { sehat, cek, panen }

extension BedStatusX on BedStatus {
  String get label => switch (this) {
    BedStatus.sehat => 'Sehat',
    BedStatus.cek => 'Perlu dicek',
    BedStatus.panen => 'Siap panen',
  };
  Color get color => switch (this) {
    BedStatus.sehat => C2.forest,
    BedStatus.cek => C2.amber,
    BedStatus.panen => C2.slate,
  };
}

class Bed {
  const Bed(
    this.code,
    this.crop,
    this.ageDays,
    this.status,
    this.nextTask, {
    this.note = '',
    this.population = 0,
    this.photo = '',
  });
  final String code, crop, nextTask, note, photo;
  final int ageDays, population;
  final BedStatus status;
  String get block => code[0];
}

const beds = [
  Bed(
    'A1',
    'Tomat Ceri',
    39,
    BedStatus.sehat,
    'Siram 16.00',
    population: 48,
    photo: 'assets/images/tomato.jpg',
  ),
  Bed(
    'A2',
    'Paprika Merah',
    33,
    BedStatus.sehat,
    'Pupuk 13.00',
    population: 24,
    photo: 'assets/images/paprika.jpg',
  ),
  Bed(
    'A3',
    'Tomat Beef',
    25,
    BedStatus.sehat,
    'Ajir besok',
    population: 36,
    photo: 'assets/images/rows.jpg',
  ),
  Bed(
    'A4',
    'Mentimun',
    18,
    BedStatus.sehat,
    'Siram besok',
    population: 30,
    photo: 'assets/images/greenhouse.jpg',
  ),
  Bed(
    'B1',
    'Selada Hidroponik',
    23,
    BedStatus.sehat,
    'Cek EC 10.00',
    population: 120,
    photo: 'assets/images/lettuce.jpg',
  ),
  Bed(
    'B2',
    'Bayam Hijau',
    19,
    BedStatus.sehat,
    'Siram besok',
    population: 60,
    photo: 'assets/images/spinach.jpg',
  ),
  Bed(
    'B3',
    'Pakcoy',
    14,
    BedStatus.panen,
    'Panen Kamis',
    population: 80,
    photo: 'assets/images/lettuce.jpg',
  ),
  Bed(
    'B4',
    'Kangkung',
    11,
    BedStatus.sehat,
    'Siram besok',
    population: 90,
    photo: 'assets/images/spinach.jpg',
  ),
  Bed(
    'C1',
    'Cabai Rawit',
    46,
    BedStatus.cek,
    'Cek daun 09.30',
    note: 'Daun menguning di sisi timur',
    population: 36,
    photo: 'assets/images/chili.jpg',
  ),
  Bed(
    'C2',
    'Cabai Keriting',
    40,
    BedStatus.sehat,
    'Pupuk Jumat',
    population: 36,
    photo: 'assets/images/chili.jpg',
  ),
  Bed(
    'C3',
    'Stroberi',
    62,
    BedStatus.cek,
    'Buang buah busuk 11.00',
    note: 'Kelembapan terlalu tinggi',
    population: 45,
    photo: 'assets/images/strawberry.jpg',
  ),
  Bed(
    'C4',
    'Terong Ungu',
    30,
    BedStatus.sehat,
    'Siram besok',
    population: 28,
    photo: 'assets/images/greenhouse.jpg',
  ),
];

class Task2 {
  Task2(
    this.time,
    this.title,
    this.bed,
    this.detail, {
    this.done = false,
    this.priority = false,
  });
  final String time, title, bed, detail;
  bool done;
  final bool priority;
}

List<Task2> sampleTasks2() => [
  Task2('07.00', 'Siram', 'A1', '12 L · tetes', done: true),
  Task2('07.20', 'Siram', 'A2', '8 L · tetes', done: true),
  Task2('09.30', 'Cek daun menguning', 'C1', 'Foto sisi timur', priority: true),
  Task2('10.00', 'Cek EC & pH', 'B1', 'Target EC 1,4 · pH 6,0'),
  Task2(
    '11.00',
    'Buang buah busuk',
    'C3',
    'Lalu buka ventilasi C',
    priority: true,
  ),
  Task2('13.00', 'Pupuk NPK', 'A2', '200 g dilarutkan'),
  Task2('16.00', 'Siram', 'A1', '12 L · tetes'),
];

// ── Komponen kecil ───────────────────────────────────────────────────────────
class Micro extends StatelessWidget {
  const Micro(this.text, {super.key, this.color = C2.muted});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.1,
      color: color,
    ),
  );
}

class BedCode extends StatelessWidget {
  const BedCode(this.code, {super.key, this.dark = false});
  final String code;
  final bool dark;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: dark ? C2.ink : C2.fill,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      code,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
        color: dark ? Colors.white : C2.ink,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
  );
}

class StatusDot extends StatelessWidget {
  const StatusDot(this.status, {super.key, this.showLabel = true});
  final BedStatus status;
  final bool showLabel;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: status.color, shape: BoxShape.circle),
      ),
      if (showLabel) ...[
        const SizedBox(width: 6),
        Text(
          status.label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: status.color,
          ),
        ),
      ],
    ],
  );
}

class PageHead extends StatelessWidget {
  const PageHead(
    this.micro,
    this.title, {
    super.key,
    this.trailing,
    this.subtitle,
  });
  final String micro, title;
  final String? subtitle;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Micro(micro),
              const SizedBox(height: 5),
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    ),
  );
}

class AvatarBtn extends StatelessWidget {
  const AvatarBtn({super.key, this.onTap});
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: C2.forest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Text(
        'A',
        style: TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class TaskRow extends StatelessWidget {
  const TaskRow(this.task, {super.key, this.onToggle, this.onTap});
  final Task2 task;
  final VoidCallback? onToggle, onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 46,
              child: Text(
                task.time,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: task.done ? C2.faint : C2.muted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            InkWell(
              onTap: onToggle,
              borderRadius: BorderRadius.circular(7),
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: task.done ? C2.forest : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: task.done ? C2.forest : const Color(0xFFC4C2B4),
                    width: 1.6,
                  ),
                ),
                child: task.done
                    ? const Icon(Icons.check, size: 17, color: Colors.white)
                    : null,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          task.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: task.done ? C2.faint : C2.ink,
                            decoration: task.done
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                          maxLines: 2,
                        ),
                      ),
                      if (task.priority && !task.done) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: C2.amberTint,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: const Text(
                            'PRIORITAS',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                              color: C2.amber,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    task.detail,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            BedCode(task.bed),
          ],
        ),
      ),
    );
  }
}

class BottomBarV2 extends StatelessWidget {
  const BottomBarV2(this.index, {super.key, this.onTap, this.onScan});
  final int index;
  final ValueChanged<int>? onTap;
  final VoidCallback? onScan;

  @override
  Widget build(BuildContext context) {
    Widget tab(int i, IconData icon, String label) {
      final active = index == i;
      return Expanded(
        child: InkWell(
          onTap: () => onTap?.call(i),
          child: Padding(
            padding: const EdgeInsets.only(top: 9, bottom: 7),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 22, color: active ? C2.ink : C2.faint),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? C2.ink : C2.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        color: C2.surface,
        border: Border(top: BorderSide(color: C2.line)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            tab(0, Icons.today_outlined, 'Hari Ini'),
            tab(1, Icons.grid_view_outlined, 'Blok'),
            SizedBox(
              width: 76,
              height: 58,
              child: Center(
                child: Transform.translate(
                  offset: const Offset(0, -14),
                  child: Material(
                    color: C2.ink,
                    shape: const CircleBorder(),
                    elevation: 3,
                    child: InkWell(
                      onTap: onScan,
                      customBorder: const CircleBorder(),
                      child: const SizedBox(
                        width: 56,
                        height: 56,
                        child: Icon(
                          Icons.qr_code_scanner,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            tab(2, Icons.eco_outlined, 'Tanaman'),
            tab(3, Icons.calendar_month_outlined, 'Rencana'),
          ],
        ),
      ),
    );
  }
}

Widget withBar(Widget body, int index) =>
    Scaffold(body: body, bottomNavigationBar: BottomBarV2(index));

// ── Hari Ini: antrean rute + pengecualian ────────────────────────────────────
class TodayScreen extends StatelessWidget {
  const TodayScreen({
    super.key,
    required this.tasks,
    this.onToggle,
    this.onProfile,
    this.onOpenBed,
  });
  final List<Task2> tasks;
  final ValueChanged<Task2>? onToggle;
  final VoidCallback? onProfile;
  final ValueChanged<String>? onOpenBed;

  @override
  Widget build(BuildContext context) {
    final done = tasks.where((t) => t.done).length;
    final problems = beds.where((b) => b.status == BedStatus.cek).toList();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          PageHead(
            'Senin, 21 Desember',
            'Hari ini',
            trailing: AvatarBtn(onTap: onProfile),
          ),
          const SizedBox(height: 18),
          // Cuaca eksplisit (label No. 7), tetap satu baris kondisi.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Expanded(child: Micro('Cuaca & kondisi greenhouse')),
                const Icon(
                  Icons.location_on_outlined,
                  size: 13,
                  color: C2.muted,
                ),
                const SizedBox(width: 3),
                const Text(
                  'Bogor · GPS',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: C2.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _metric(context, '28°', 'suhu'),
                _vline(),
                _metric(context, '72%', 'RH'),
                _vline(),
                _metric(context, '840', 'µmol'),
                const Spacer(),
                const Icon(Icons.air, size: 17, color: C2.muted),
                const SizedBox(width: 5),
                const Text(
                  'Ventilasi buka',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: C2.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 7),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Cerah berawan · prakiraan hujan ringan ±14.00',
              style: TextStyle(fontSize: 12.5, color: C2.muted),
            ),
          ),
          const SizedBox(height: 18),
          // Pengecualian dulu, sebelum antrean.
          for (final b in problems)
            InkWell(
              onTap: () => onOpenBed?.call(b.code),
              child: Container(
                margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
                decoration: const BoxDecoration(
                  color: C2.amberTint,
                  border: Border(left: BorderSide(color: C2.amber, width: 3)),
                ),
                child: Row(
                  children: [
                    BedCode(b.code),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${b.crop} — ${b.note.toLowerCase()}',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: C2.ink,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right, size: 18, color: C2.amber),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Expanded(child: Micro('Antrean · rute A → B → C')),
                Text(
                  '$done dari ${tasks.length} selesai',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: C2.muted,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 9, 20, 4),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: tasks.isEmpty ? 0 : done / tasks.length,
                minHeight: 4,
                backgroundColor: C2.fill,
                valueColor: const AlwaysStoppedAnimation(C2.forest),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                for (var i = 0; i < tasks.length; i++) ...[
                  TaskRow(
                    tasks[i],
                    onToggle: () => onToggle?.call(tasks[i]),
                    onTap: () => onOpenBed?.call(tasks[i].bed),
                  ),
                  if (i < tasks.length - 1)
                    const Divider(height: 1, color: C2.line, indent: 46),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Berikutnya setelah antrean ini: ajir A3 besok pagi. '
              'Tidak ada tugas lain yang jatuh tempo hari ini.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(BuildContext context, String value, String label) => Row(
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    children: [
      Text(
        value,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: C2.ink,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(fontSize: 11.5, color: C2.muted)),
    ],
  );

  Widget _vline() => Container(
    width: 1,
    height: 18,
    margin: const EdgeInsets.symmetric(horizontal: 13),
    color: C2.line,
  );
}

// ── Blok: denah spasial ──────────────────────────────────────────────────────
class BlockScreen extends StatefulWidget {
  const BlockScreen({super.key, this.onOpenBed});
  final ValueChanged<Bed>? onOpenBed;
  @override
  State<BlockScreen> createState() => _BlockScreenState();
}

class _BlockScreenState extends State<BlockScreen> {
  String block = 'A';
  String? selected;

  @override
  Widget build(BuildContext context) {
    final inBlock = beds.where((b) => b.block == block).toList();
    final conditions = switch (block) {
      'B' => [('26°', 'suhu'), ('68%', 'RH'), ('1,4', 'EC'), ('6,0', 'pH')],
      'C' => [('29°', 'suhu'), ('81%', 'RH'), ('—', 'EC'), ('6,4', 'pH tanah')],
      _ => [('28°', 'suhu'), ('72%', 'RH'), ('—', 'EC'), ('6,2', 'pH tanah')],
    };
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          const PageHead('Greenhouse Bogor', 'Blok'),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                for (final b in ['A', 'B', 'C'])
                  Padding(
                    padding: const EdgeInsets.only(right: 22),
                    child: InkWell(
                      onTap: () => setState(() {
                        block = b;
                        selected = null;
                      }),
                      child: Column(
                        children: [
                          Text(
                            'Blok $b',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: block == b ? C2.ink : C2.faint,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            width: 34,
                            height: 2.5,
                            color: block == b ? C2.ink : Colors.transparent,
                          ),
                        ],
                      ),
                    ),
                  ),
                const Spacer(),
                Text(
                  '${inBlock.where((b) => b.status == BedStatus.cek).length} perlu dicek',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: C2.muted,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: C2.line),
          const SizedBox(height: 18),
          // Denah top-down: bed sebagai lajur memanjang.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Micro('Denah bed · utara di atas'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final bed in inBlock) ...[
                      Expanded(child: _bedPlot(bed)),
                      if (bed != inBlock.last) const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                const Row(
                  children: [
                    _Legend(C2.forest, 'Sehat'),
                    SizedBox(width: 16),
                    _Legend(C2.amber, 'Perlu dicek'),
                    SizedBox(width: 16),
                    _Legend(C2.slate, 'Siap panen'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: C2.line),
                  bottom: BorderSide(color: C2.line),
                ),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < conditions.length; i++) ...[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            conditions[i].$1,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: C2.ink,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            conditions[i].$2,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: C2.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (i < conditions.length - 1)
                      Container(width: 1, height: 30, color: C2.line),
                    if (i < conditions.length - 1) const SizedBox(width: 14),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                for (var i = 0; i < inBlock.length; i++) ...[
                  InkWell(
                    onTap: () => widget.onOpenBed?.call(inBlock[i]),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      child: Row(
                        children: [
                          BedCode(inBlock[i].code),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  inBlock[i].crop,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: C2.ink,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  'Umur ${inBlock[i].ageDays} hari · ${inBlock[i].nextTask}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          StatusDot(inBlock[i].status),
                        ],
                      ),
                    ),
                  ),
                  if (i < inBlock.length - 1)
                    const Divider(height: 1, color: C2.line),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bedPlot(Bed bed) {
    final tint = switch (bed.status) {
      BedStatus.sehat => C2.forestTint,
      BedStatus.cek => C2.amberTint,
      BedStatus.panen => const Color(0xFFE1EAF0),
    };
    final isSel = selected == bed.code;
    return InkWell(
      onTap: () => setState(() => selected = bed.code),
      onDoubleTap: () => widget.onOpenBed?.call(bed),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 168,
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: tint,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSel ? C2.ink : bed.status.color.withValues(alpha: 0.35),
            width: isSel ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatusDot(bed.status, showLabel: false),
            const Spacer(),
            Text(
              bed.code,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                color: C2.ink,
              ),
            ),
            Text(
              bed.crop,
              style: const TextStyle(
                fontSize: 11,
                height: 1.25,
                color: C2.muted,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.label);
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12, color: C2.muted)),
    ],
  );
}

// ── Detail bed: satu scroll, tanpa tab ───────────────────────────────────────
class BedDetailScreen extends StatelessWidget {
  const BedDetailScreen(
    this.bed, {
    super.key,
    this.onQuickLog,
    this.onSchedule,
  });
  final Bed bed;
  final VoidCallback? onQuickLog, onSchedule;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      if (Navigator.canPop(context)) Navigator.pop(context);
                    },
                    icon: const Icon(Icons.arrow_back, color: C2.ink),
                  ),
                  BedCode(bed.code, dark: true),
                  const SizedBox(width: 10),
                  Text(
                    'Blok ${bed.block}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: C2.muted,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.more_horiz, color: C2.ink),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                children: [
                  Text(
                    bed.crop,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      StatusDot(bed.status),
                      const SizedBox(width: 12),
                      Text(
                        'Umur ${bed.ageDays} hari · ${bed.population} tanaman',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  if (bed.note.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
                      decoration: const BoxDecoration(
                        color: C2.amberTint,
                        border: Border(
                          left: BorderSide(color: C2.amber, width: 3),
                        ),
                      ),
                      child: Text(
                        bed.note,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: C2.ink,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      bed.photo,
                      height: 196,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Micro('Dokumentasi foto'),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      for (final (img, tgl) in [
                        (bed.photo, '21 Des'),
                        ('assets/images/leaf.jpg', '7 Des'),
                        ('assets/images/seedling.jpg', '23 Nov'),
                      ]) ...[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(9),
                                child: Image.asset(
                                  img,
                                  height: 74,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                tgl,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: C2.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (tgl != '23 Nov') const SizedBox(width: 9),
                      ],
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Micro('Berikutnya'),
                  const SizedBox(height: 4),
                  _fact(context, 'Tugas terdekat', bed.nextTask),
                  _fact(context, 'Pola siram', '2× sehari · 12 L tetes'),
                  _fact(context, 'Target panen', '± 21 hari lagi'),
                  const SizedBox(height: 20),
                  const Micro('Riwayat pertumbuhan'),
                  const SizedBox(height: 10),
                  _log(
                    context,
                    '21 Des',
                    '57 cm',
                    'Buah mulai memerah. Ajir terpasang.',
                  ),
                  _log(context, '7 Des', '38 cm', 'Bunga pertama muncul.'),
                  _log(context, '23 Nov', '24 cm', 'Daun sejati 6 helai.'),
                  _log(
                    context,
                    '12 Nov',
                    '12 cm',
                    'Pindah tanam ke bed ini.',
                    last: true,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              decoration: const BoxDecoration(
                color: C2.paper,
                border: Border(top: BorderSide(color: C2.line)),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: OutlinedButton(
                      onPressed: onSchedule,
                      child: const Text('Jadwalkan'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: ElevatedButton.icon(
                      onPressed: onQuickLog,
                      icon: const Icon(Icons.edit_note, size: 20),
                      label: const Text('Catat pertumbuhan'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fact(BuildContext context, String k, String v) => Container(
    padding: const EdgeInsets.symmetric(vertical: 11),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: C2.line)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            k,
            style: const TextStyle(fontSize: 13.5, color: C2.muted),
          ),
        ),
        Text(
          v,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: C2.ink,
          ),
        ),
      ],
    ),
  );

  Widget _log(
    BuildContext context,
    String date,
    String height,
    String note, {
    bool last = false,
  }) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 52,
          child: Text(
            date,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: C2.muted,
            ),
          ),
        ),
        Column(
          children: [
            Container(
              width: 9,
              height: 9,
              margin: const EdgeInsets.only(top: 4),
              decoration: const BoxDecoration(
                color: C2.forest,
                shape: BoxShape.circle,
              ),
            ),
            if (!last) Expanded(child: Container(width: 1.5, color: C2.line)),
          ],
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  height,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: C2.ink,
                  ),
                ),
                const SizedBox(height: 1),
                Text(note, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

// ── Pindai: kamera full-bleed ────────────────────────────────────────────────
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, this.onResult});
  final VoidCallback? onResult;
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  int mode = 0; // 0 identifikasi · 1 foto catatan
  bool flash = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/leaf.jpg', fit: BoxFit.cover),
          // Scrim fungsional untuk keterbacaan kontrol, bukan dekorasi.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black54, Colors.transparent, Colors.black87],
                stops: [0, 0.35, 1],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 12, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          if (Navigator.canPop(context)) Navigator.pop(context);
                        },
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                      const Expanded(
                        child: Text(
                          'Pindai tanaman',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => setState(() => flash = !flash),
                        icon: Icon(
                          flash ? Icons.flash_on : Icons.flash_off_outlined,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                // Bingkai bidik: sudut tipis saja.
                SizedBox(
                  width: 264,
                  height: 264,
                  child: Stack(
                    children: [
                      for (final a in const [
                        Alignment.topLeft,
                        Alignment.topRight,
                        Alignment.bottomLeft,
                        Alignment.bottomRight,
                      ])
                        Align(
                          alignment: a,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              border: Border(
                                top: a.y < 0
                                    ? const BorderSide(
                                        color: Colors.white,
                                        width: 2.5,
                                      )
                                    : BorderSide.none,
                                bottom: a.y > 0
                                    ? const BorderSide(
                                        color: Colors.white,
                                        width: 2.5,
                                      )
                                    : BorderSide.none,
                                left: a.x < 0
                                    ? const BorderSide(
                                        color: Colors.white,
                                        width: 2.5,
                                      )
                                    : BorderSide.none,
                                right: a.x > 0
                                    ? const BorderSide(
                                        color: Colors.white,
                                        width: 2.5,
                                      )
                                    : BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Dekatkan satu daun atau buah ke bingkai',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                // Mode: teks, bukan chip warna-warni.
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _modeText(0, 'Identifikasi'),
                    const SizedBox(width: 28),
                    _modeText(1, 'Foto catatan'),
                  ],
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.fromLTRB(36, 0, 36, 26),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(
                          'assets/images/tomato.jpg',
                          width: 46,
                          height: 46,
                          fit: BoxFit.cover,
                        ),
                      ),
                      InkWell(
                        onTap: widget.onResult,
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 74,
                          height: 74,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                          ),
                          child: Center(
                            child: Container(
                              width: 58,
                              height: 58,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(
                        width: 46,
                        child: Icon(
                          Icons.flip_camera_ios_outlined,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeText(int i, String label) => InkWell(
    onTap: () => setState(() => mode = i),
    child: Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: mode == i ? Colors.white : Colors.white60,
          ),
        ),
        const SizedBox(height: 5),
        Container(
          width: 22,
          height: 2.5,
          color: mode == i ? Colors.white : Colors.transparent,
        ),
      ],
    ),
  );
}

// ── Hasil pindai: kandidat, bukan vonis ──────────────────────────────────────
class ScanResultScreen extends StatefulWidget {
  const ScanResultScreen({super.key, this.onSave});
  final VoidCallback? onSave;
  @override
  State<ScanResultScreen> createState() => _ScanResultScreenState();
}

class _ScanResultScreenState extends State<ScanResultScreen> {
  int chosen = 0;
  static const candidates = [
    ('Tomat Ceri', 'Solanum lycopersicum var. cerasiforme', 0.94),
    ('Tomat Beef', 'Solanum lycopersicum', 0.41),
    ('Leunca', 'Solanum nigrum', 0.18),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      if (Navigator.canPop(context)) Navigator.pop(context);
                    },
                    icon: const Icon(Icons.arrow_back, color: C2.ink),
                  ),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Micro('Hasil pindai'),
                        SizedBox(height: 3),
                        Text(
                          'Pilih yang paling cocok',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            color: C2.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/images/tomato.jpg',
                      height: 168,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (var i = 0; i < candidates.length; i++) ...[
                    InkWell(
                      onTap: () => setState(() => chosen = i),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: C2.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: chosen == i ? C2.ink : C2.line,
                            width: chosen == i ? 1.6 : 1,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              margin: const EdgeInsets.only(top: 2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: chosen == i
                                      ? C2.ink
                                      : const Color(0xFFC4C2B4),
                                  width: chosen == i ? 6 : 1.6,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          candidates[i].$1,
                                          style: const TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w700,
                                            color: C2.ink,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${(candidates[i].$3 * 100).round()}%',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: C2.ink,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    candidates[i].$2,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontStyle: FontStyle.italic,
                                      color: C2.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 9),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: LinearProgressIndicator(
                                      value: candidates[i].$3,
                                      minHeight: 4,
                                      backgroundColor: C2.fill,
                                      valueColor: const AlwaysStoppedAnimation(
                                        C2.forest,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline, size: 17, color: C2.muted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Skor adalah kemiripan visual, bukan kepastian. '
                          'Periksa bentuk daun dan buah sebelum menyimpan.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Micro('Perawatan awal · tomat ceri'),
                  const SizedBox(height: 4),
                  _row(context, 'Siram', '2× sehari, 12 L per bed'),
                  _row(context, 'Cahaya', '6–8 jam langsung'),
                  _row(context, 'Suhu / RH', '24–30° · 65–75%'),
                  _row(context, 'Ajir', 'Saat tinggi > 40 cm'),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              decoration: const BoxDecoration(
                color: C2.paper,
                border: Border(top: BorderSide(color: C2.line)),
              ),
              child: Column(
                children: [
                  ElevatedButton(
                    onPressed: widget.onSave,
                    child: Text('Simpan sebagai ${candidates[chosen].$1}'),
                  ),
                  TextButton(
                    onPressed: () {},
                    style: TextButton.styleFrom(foregroundColor: C2.muted),
                    child: const Text(
                      'Bukan ini — cari manual',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String k, String v) => Container(
    padding: const EdgeInsets.symmetric(vertical: 11),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: C2.line)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            k,
            style: const TextStyle(fontSize: 13.5, color: C2.muted),
          ),
        ),
        Text(
          v,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: C2.ink,
          ),
        ),
      ],
    ),
  );
}

// ── Catat cepat: < 30 detik, satu ibu jari ───────────────────────────────────
class QuickLogScreen extends StatefulWidget {
  const QuickLogScreen({super.key, this.bedCode = 'A1', this.onSave});
  final String bedCode;
  final VoidCallback? onSave;
  @override
  State<QuickLogScreen> createState() => _QuickLogScreenState();
}

class _QuickLogScreenState extends State<QuickLogScreen> {
  int height = 57;
  final conditions = <String>{'Sehat'};
  static const options = [
    'Sehat',
    'Berbunga',
    'Berbuah',
    'Daun kuning',
    'Hama',
    'Layu',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD8D5C8),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Micro('Catat pertumbuhan'),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            BedCode(widget.bedCode, dark: true),
                            const SizedBox(width: 9),
                            const Text(
                              'Tomat Ceri',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.4,
                                color: C2.ink,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      if (Navigator.canPop(context)) Navigator.pop(context);
                    },
                    icon: const Icon(Icons.close, color: C2.ink),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                children: [
                  const Micro('Tinggi tanaman'),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _stepBtn(
                        Icons.remove,
                        () =>
                            setState(() => height = (height - 1).clamp(0, 400)),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$height',
                            style: const TextStyle(
                              fontSize: 56,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -2,
                              color: C2.ink,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'cm',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: C2.muted,
                            ),
                          ),
                        ],
                      ),
                      _stepBtn(
                        Icons.add,
                        () =>
                            setState(() => height = (height + 1).clamp(0, 400)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Center(
                    child: Text(
                      'Catatan terakhir 57 cm · 21 Des',
                      style: TextStyle(fontSize: 12.5, color: C2.muted),
                    ),
                  ),
                  const SizedBox(height: 26),
                  const Micro('Kondisi yang terlihat'),
                  const SizedBox(height: 11),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final o in options)
                        InkWell(
                          onTap: () => setState(() {
                            conditions.contains(o)
                                ? conditions.remove(o)
                                : conditions.add(o);
                          }),
                          borderRadius: BorderRadius.circular(99),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: conditions.contains(o)
                                  ? C2.ink
                                  : C2.surface,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: conditions.contains(o)
                                    ? C2.ink
                                    : const Color(0xFFCFCDBF),
                              ),
                            ),
                            child: Text(
                              o,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: conditions.contains(o)
                                    ? Colors.white
                                    : C2.ink,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  const Micro('Foto & catatan · opsional'),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      InkWell(
                        onTap: () {},
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            color: C2.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: C2.line),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.photo_camera_outlined,
                                color: C2.muted,
                                size: 24,
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Foto',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: C2.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: TextField(
                          maxLines: 3,
                          decoration: InputDecoration(
                            hintText: 'Catatan singkat, bila perlu…',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: ElevatedButton(
                onPressed: widget.onSave,
                child: const Text('Simpan catatan'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) => Material(
    color: C2.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: Color(0xFFCFCDBF)),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 58,
        height: 58,
        child: Icon(icon, color: C2.ink, size: 26),
      ),
    ),
  );
}

// ── Tanaman: indeks padat ────────────────────────────────────────────────────
class PlantsScreen extends StatefulWidget {
  const PlantsScreen({super.key, this.onOpenBed});
  final ValueChanged<Bed>? onOpenBed;
  @override
  State<PlantsScreen> createState() => _PlantsScreenState();
}

class _PlantsScreenState extends State<PlantsScreen> {
  String query = '';
  String filter = 'Semua';
  static const filters = ['Semua', 'Perlu dicek', 'Siap panen'];

  @override
  Widget build(BuildContext context) {
    final visible = beds.where((b) {
      final q = query.toLowerCase();
      final matchQ =
          q.isEmpty ||
          b.crop.toLowerCase().contains(q) ||
          b.code.toLowerCase().contains(q);
      final matchF = filter == 'Semua' || b.status.label == filter;
      return matchQ && matchF;
    }).toList();

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHead(
            '12 bed · 3 blok',
            'Tanaman',
            trailing: IconButton(
              onPressed: () {},
              style: IconButton.styleFrom(
                backgroundColor: C2.ink,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.add),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: TextField(
              onChanged: (v) => setState(() => query = v),
              decoration: const InputDecoration(
                hintText: 'Cari nama atau kode bed, mis. C1',
                prefixIcon: Icon(Icons.search, color: C2.muted),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
            child: Row(
              children: [
                for (final f in filters)
                  Padding(
                    padding: const EdgeInsets.only(right: 20),
                    child: InkWell(
                      onTap: () => setState(() => filter = f),
                      child: Column(
                        children: [
                          Text(
                            f,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: filter == f ? C2.ink : C2.faint,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            width: 26,
                            height: 2.5,
                            color: filter == f ? C2.ink : Colors.transparent,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: C2.line),
          Expanded(
            child: visible.isEmpty
                ? const Center(
                    child: Text(
                      'Tidak ada bed yang cocok.',
                      style: TextStyle(color: C2.muted),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                    children: [
                      for (final block in ['A', 'B', 'C'])
                        if (visible.any((b) => b.block == block)) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(0, 16, 0, 2),
                            child: Micro('Blok $block'),
                          ),
                          for (final bed in visible.where(
                            (b) => b.block == block,
                          ))
                            InkWell(
                              onTap: () => widget.onOpenBed?.call(bed),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(color: C2.line),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    BedCode(bed.code),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            bed.crop,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: C2.ink,
                                            ),
                                          ),
                                          const SizedBox(height: 1),
                                          Text(
                                            '${bed.ageDays} hari · ${bed.population} tanaman · ${bed.nextTask}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    StatusDot(bed.status),
                                  ],
                                ),
                              ),
                            ),
                        ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Rencana seminggu ─────────────────────────────────────────────────────────
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});
  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  int day = 0;
  static const days = [
    ('Sen', '21', 7),
    ('Sel', '22', 5),
    ('Rab', '23', 6),
    ('Kam', '24', 8),
    ('Jum', '25', 4),
    ('Sab', '26', 3),
    ('Min', '27', 2),
  ];
  static const agenda = {
    0: [
      ('07.00', 'Siram', 'A1', '12 L · berulang harian'),
      ('09.30', 'Cek daun menguning', 'C1', 'Prioritas'),
      ('10.00', 'Cek EC & pH', 'B1', 'Target EC 1,4'),
      ('13.00', 'Pupuk NPK', 'A2', '200 g'),
      ('16.00', 'Siram', 'A1', '12 L · berulang harian'),
    ],
    1: [
      ('07.00', 'Siram', 'A1', '12 L'),
      ('08.00', 'Pasang ajir', 'A3', '36 batang'),
      ('10.00', 'Cek EC & pH', 'B1', 'Target EC 1,4'),
      ('16.00', 'Siram', 'A1', '12 L'),
    ],
    3: [
      ('06.30', 'Panen pakcoy', 'B3', '± 40 kg · siapkan keranjang'),
      ('09.00', 'Sortir & timbang', 'B3', 'Catat hasil panen'),
      ('13.00', 'Siram', 'C2', '10 L'),
    ],
  };

  @override
  Widget build(BuildContext context) {
    final items = agenda[day] ?? agenda[1]!;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          const PageHead(
            '21–27 Desember',
            'Rencana',
            subtitle: '35 tugas minggu ini · perkiraan 9 jam kerja',
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                for (var i = 0; i < days.length; i++) ...[
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => day = i),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: day == i ? C2.ink : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          children: [
                            Text(
                              days[i].$1,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: day == i ? Colors.white70 : C2.muted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              days[i].$2,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: day == i ? Colors.white : C2.ink,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (
                                  var d = 0;
                                  d < (days[i].$3 > 6 ? 3 : 2);
                                  d++
                                )
                                  Container(
                                    width: 4,
                                    height: 4,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: day == i
                                          ? Colors.white70
                                          : C2.faint,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (i < days.length - 1) const SizedBox(width: 4),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Micro(
              day == 0
                  ? 'Hari ini'
                  : '${days[day].$1} ${days[day].$2} Desember',
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 46,
                          child: Text(
                            items[i].$1,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: C2.muted,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                items[i].$2,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: C2.ink,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                items[i].$4,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        BedCode(items[i].$3),
                      ],
                    ),
                  ),
                  if (i < items.length - 1)
                    const Divider(height: 1, color: C2.line, indent: 46),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.add, size: 19),
              label: const Text('Tambah tugas terjadwal'),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Profil & pengaturan greenhouse ───────────────────────────────────────────
class ProfileV2Screen extends StatefulWidget {
  const ProfileV2Screen({super.key});
  @override
  State<ProfileV2Screen> createState() => _ProfileV2ScreenState();
}

class _ProfileV2ScreenState extends State<ProfileV2Screen> {
  bool notif = true;
  bool offline = true;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: C2.forest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'A',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ayyasy',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: C2.ink,
                        ),
                      ),
                      SizedBox(height: 1),
                      Text(
                        'Staff operasional · ayyasy@agrops.id',
                        style: TextStyle(fontSize: 13, color: C2.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          _section(context, 'Greenhouse', [
            _row(
              Icons.location_on_outlined,
              'Lokasi GPS greenhouse',
              'Bogor · -6.5971, 106.8060',
            ),
            _row(Icons.grid_view_outlined, 'Blok & bed', '3 blok · 12 bed'),
            _row(
              Icons.sensors_outlined,
              'Sensor kondisi',
              'Suhu & RH per blok aktif',
            ),
          ]),
          _section(context, 'Pekerjaan', [
            _row(
              Icons.notifications_outlined,
              'Pengingat tugas',
              '15 menit sebelum jadwal',
              trailing: Switch(
                value: notif,
                activeThumbColor: Colors.white,
                activeTrackColor: C2.forest,
                onChanged: (v) => setState(() => notif = v),
              ),
            ),
            _row(
              Icons.cloud_off_outlined,
              'Mode offline',
              'Catatan tersimpan di perangkat',
              trailing: Switch(
                value: offline,
                activeThumbColor: Colors.white,
                activeTrackColor: C2.forest,
                onChanged: (v) => setState(() => offline = v),
              ),
            ),
            _row(Icons.straighten_outlined, 'Satuan', 'cm · liter · °C'),
          ]),
          _section(context, 'Lainnya', [
            _row(Icons.help_outline, 'Panduan staf', ''),
            _row(Icons.info_outline, 'Tentang Agrops', 'Versi 2.0'),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: OutlinedButton(
              onPressed: () {},
              style: OutlinedButton.styleFrom(
                foregroundColor: C2.red,
                side: const BorderSide(color: Color(0xFFE5C4C0)),
              ),
              child: const Text('Keluar'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, String title, List<Widget> rows) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Micro(title),
            const SizedBox(height: 6),
            for (var i = 0; i < rows.length; i++) ...[
              rows[i],
              if (i < rows.length - 1)
                const Divider(height: 1, color: C2.line, indent: 36),
            ],
          ],
        ),
      );

  Widget _row(
    IconData icon,
    String title,
    String subtitle, {
    Widget? trailing,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      children: [
        Icon(icon, size: 21, color: C2.muted),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: C2.ink,
                ),
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12.5, color: C2.muted),
                ),
              ],
            ],
          ),
        ),
        trailing ?? const Icon(Icons.chevron_right, size: 19, color: C2.faint),
      ],
    ),
  );
}

// ── Root ─────────────────────────────────────────────────────────────────────
class AgropsV2App extends StatefulWidget {
  const AgropsV2App({super.key});
  @override
  State<AgropsV2App> createState() => _AgropsV2AppState();
}

class _AgropsV2AppState extends State<AgropsV2App> {
  final tasks = sampleTasks2();
  final navKey = GlobalKey<NavigatorState>();
  final messengerKey = GlobalKey<ScaffoldMessengerState>();
  int tab = 0;

  void snack(String msg) => messengerKey.currentState?.showSnackBar(
    SnackBar(
      content: Text(msg),
      behavior: SnackBarBehavior.floating,
      backgroundColor: C2.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );

  void openBed(Bed bed) {
    navKey.currentState!.push(
      MaterialPageRoute(
        builder: (_) => BedDetailScreen(
          bed,
          onQuickLog: () => navKey.currentState!.push(
            MaterialPageRoute(
              builder: (_) => QuickLogScreen(
                bedCode: bed.code,
                onSave: () {
                  navKey.currentState!.pop();
                  snack('Catatan ${bed.code} tersimpan.');
                },
              ),
            ),
          ),
          onSchedule: () {
            navKey.currentState!.pop();
            setState(() => tab = 3);
          },
        ),
      ),
    );
  }

  void openScan() {
    navKey.currentState!.push(
      MaterialPageRoute(
        builder: (_) => ScanScreen(
          onResult: () => navKey.currentState!.push(
            MaterialPageRoute(
              builder: (_) => ScanResultScreen(
                onSave: () {
                  navKey.currentState!.popUntil((r) => r.isFirst);
                  setState(() => tab = 2);
                  snack('Tanaman tersimpan ke daftar bed.');
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget today() => TodayScreen(
    tasks: tasks,
    onToggle: (t) => setState(() => t.done = !t.done),
    onProfile: () => navKey.currentState!.push(
      MaterialPageRoute(
        builder: (_) => const Scaffold(body: ProfileV2Screen()),
      ),
    ),
    onOpenBed: (code) => openBed(beds.firstWhere((b) => b.code == code)),
  );

  Widget shell() {
    final pages = [
      today(),
      BlockScreen(onOpenBed: openBed),
      PlantsScreen(onOpenBed: openBed),
      const PlanScreen(),
    ];
    return Scaffold(
      body: pages[tab],
      bottomNavigationBar: BottomBarV2(
        tab,
        onTap: (i) => setState(() => tab = i),
        onScan: openScan,
      ),
    );
  }

  Widget single(String name) => switch (name) {
    'blok' => withBar(BlockScreen(onOpenBed: openBed), 1),
    'detail' => BedDetailScreen(
      beds.first,
      onQuickLog: () {},
      onSchedule: () {},
    ),
    'pindai' => const ScanScreen(),
    'hasil' => ScanResultScreen(onSave: () {}),
    'catat' => QuickLogScreen(onSave: () {}),
    'tanaman' => withBar(PlantsScreen(onOpenBed: openBed), 2),
    'rencana' => withBar(const PlanScreen(), 3),
    'profil' => const Scaffold(body: ProfileV2Screen()),
    _ => withBar(today(), 0),
  };

  Widget board() {
    final boards = <(String, Widget)>[
      ('Hari Ini — antrean rute', withBar(today(), 0)),
      ('Blok — denah bed', withBar(BlockScreen(onOpenBed: openBed), 1)),
      (
        'Detail bed',
        BedDetailScreen(beds.first, onQuickLog: () {}, onSchedule: () {}),
      ),
      ('Pindai', const ScanScreen()),
      ('Hasil pindai — kandidat', ScanResultScreen(onSave: () {})),
      ('Catat cepat', QuickLogScreen(onSave: () {})),
      ('Tanaman — indeks', withBar(PlantsScreen(onOpenBed: openBed), 2)),
      ('Rencana seminggu', withBar(const PlanScreen(), 3)),
      ('Profil & greenhouse', const Scaffold(body: ProfileV2Screen())),
    ];
    return Scaffold(
      backgroundColor: const Color(0xFFECEAE2),
      body: Center(
        child: SizedBox(
          width: 3 * 300 + 2 * 22,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AGROPS v2',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                            color: C2.ink,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Dirancang dari kebutuhan staf greenhouse · antrean rute, denah blok, pindai primer, catat cepat',
                          style: TextStyle(fontSize: 13.5, color: C2.muted),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: C2.ink,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Text(
                      'Flutter · render asli',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 22,
                runSpacing: 18,
                children: [
                  for (final (label, screen) in boards)
                    SizedBox(
                      width: 300,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: C2.ink,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.14),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(28),
                              child: SizedBox(
                                width: 300,
                                height: 300 * 844 / 390,
                                child: FittedBox(
                                  fit: BoxFit.contain,
                                  child: SizedBox(
                                    width: 390,
                                    height: 844,
                                    child: screen,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final params = Uri.base.queryParameters;
    return MaterialApp(
      title: 'Agrops v2',
      debugShowCheckedModeBanner: false,
      theme: themeV2(),
      navigatorKey: navKey,
      scaffoldMessengerKey: messengerKey,
      home: params.containsKey('board')
          ? board()
          : params.containsKey('screen')
          ? single(params['screen']!)
          : shell(),
    );
  }
}
