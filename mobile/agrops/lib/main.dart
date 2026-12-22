import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────────────────────
// AGROPS — Smart Agriculture & Greenhouse Operations Management
// Material 3 · 390×844 · Plus Jakarta Sans · Bahasa Indonesia
// Satu sumber data (plants/tasks) di root → Dashboard, Daftar, Detail,
// Jadwal, Riwayat selalu sinkron. Mode board (?board=1) me-render 10
// artboard sekaligus untuk mockup dari render asli Flutter.
// ─────────────────────────────────────────────────────────────────────────────

void main() => runApp(const AgropsApp());

// ── Design tokens (M01) ──────────────────────────────────────────────────────
class AgroColors {
  static const primary = Color(0xFF1B6B46);
  static const primaryDark = Color(0xFF124D31);
  static const primaryContainer = Color(0xFFE6F4EC);
  static const secondary = Color(0xFF2F9E66);
  static const ai = Color(0xFF0E9F9F);
  static const aiDark = Color(0xFF0B7C7C);
  static const aiContainer = Color(0xFFE0F5F5);
  static const background = Color(0xFFF5F7F6);
  static const card = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF121F18);
  static const textSecondary = Color(0xFF52665B);
  static const warning = Color(0xFFD97706);
  static const warningContainer = Color(0xFFFEF3E2);
  static const error = Color(0xFFDC2626);
  static const border = Color(0xFFE2EAE5);
}

const imgTomato = 'assets/images/tomato.jpg';
const imgLettuce = 'assets/images/lettuce.jpg';
const imgChili = 'assets/images/chili.jpg';
const imgPaprika = 'assets/images/paprika.jpg';
const imgSpinach = 'assets/images/spinach.jpg';
const imgStrawberry = 'assets/images/strawberry.jpg';
const imgGreenhouse = 'assets/images/greenhouse.jpg';
const imgLeaf = 'assets/images/leaf.jpg';
const imgSeedling = 'assets/images/seedling.jpg';
const imgSprout = 'assets/images/sprout.jpg';
const imgHands = 'assets/images/hands.jpg';
const imgRows = 'assets/images/rows.jpg';

// ── Models ───────────────────────────────────────────────────────────────────
enum PlantStatus { sehat, perhatian }

extension PlantStatusX on PlantStatus {
  String get label => this == PlantStatus.sehat ? 'Sehat' : 'Perlu Perhatian';
}

class Plant {
  Plant({
    required this.id,
    required this.name,
    required this.latin,
    required this.block,
    required this.plantedAt,
    required this.status,
    required this.photo,
    required this.qty,
    required this.notes,
    this.lat = -6.5971,
    this.lng = 106.8060,
  });
  final String id;
  String name, latin, block, plantedAt, photo, notes;
  PlantStatus status;
  int qty;
  double lat, lng;
}

class CareTask {
  CareTask({
    required this.id,
    required this.activity,
    required this.plantName,
    required this.block,
    required this.time,
    required this.when, // 'today' | 'upcoming'
    this.done = false,
    this.notif = true,
  });
  final String id, activity, plantName, block, time, when;
  bool done, notif;
  IconData get icon => switch (activity) {
    'Penyiraman' => Icons.water_drop_outlined,
    'Pemupukan' => Icons.eco_outlined,
    _ => Icons.search_outlined,
  };
  Color get color => switch (activity) {
    'Penyiraman' => const Color(0xFF0284C7),
    'Pemupukan' => AgroColors.secondary,
    _ => AgroColors.warning,
  };
}

class GrowthLog {
  const GrowthLog(this.date, this.heightCm, this.note, this.photo);
  final String date, note, photo;
  final double heightCm;
}

List<Plant> samplePlants() => [
  Plant(
    id: 'p1',
    name: 'Tomat Ceri',
    latin: 'Solanum lycopersicum',
    block: 'A',
    plantedAt: '12 Nov 2026',
    status: PlantStatus.sehat,
    photo: imgTomato,
    qty: 48,
    notes: 'Siram 2× sehari pagi & sore. Beri ajir saat tinggi > 40 cm, pangkas tunas air tiap minggu.',
  ),
  Plant(
    id: 'p2',
    name: 'Selada Hidroponik',
    latin: 'Lactuca sativa',
    block: 'B',
    plantedAt: '28 Nov 2026',
    status: PlantStatus.sehat,
    photo: imgLettuce,
    qty: 120,
    notes: 'Jaga EC 1,2–1,6 dan pH 5,5–6,5. Panen umur 30–35 hari.',
  ),
  Plant(
    id: 'p3',
    name: 'Cabai Rawit',
    latin: 'Capsicum frutescens',
    block: 'C',
    plantedAt: '5 Nov 2026',
    status: PlantStatus.perhatian,
    photo: imgChili,
    qty: 36,
    notes: 'Daun menguning di bed C2. Cek drainase & kurangi siram, jadwalkan pengecekan hama.',
  ),
  Plant(
    id: 'p4',
    name: 'Paprika Merah',
    latin: 'Capsicum annuum',
    block: 'A',
    plantedAt: '18 Nov 2026',
    status: PlantStatus.sehat,
    photo: imgPaprika,
    qty: 24,
    notes: 'Butuh cahaya penuh 6–8 jam. Pupuk NPK tiap 10 hari.',
  ),
  Plant(
    id: 'p5',
    name: 'Bayam Hijau',
    latin: 'Amaranthus tricolor',
    block: 'B',
    plantedAt: '2 Des 2026',
    status: PlantStatus.sehat,
    photo: imgSpinach,
    qty: 60,
    notes: 'Siram ringan tiap pagi. Panen bertahap mulai umur 25 hari.',
  ),
  Plant(
    id: 'p6',
    name: 'Stroberi',
    latin: 'Fragaria × ananassa',
    block: 'C',
    plantedAt: '20 Okt 2026',
    status: PlantStatus.perhatian,
    photo: imgStrawberry,
    qty: 45,
    notes: 'Beberapa buah busuk karena kelembapan tinggi. Perbaiki sirkulasi udara blok C.',
  ),
];

List<CareTask> sampleTasks() => [
  CareTask(
    id: 't1',
    activity: 'Penyiraman',
    plantName: 'Tomat Ceri',
    block: 'A',
    time: '07.00',
    when: 'today',
    done: true,
  ),
  CareTask(
    id: 't2',
    activity: 'Pengecekan',
    plantName: 'Cabai Rawit',
    block: 'C',
    time: '09.30',
    when: 'today',
  ),
  CareTask(
    id: 't3',
    activity: 'Penyiraman',
    plantName: 'Selada Hidroponik',
    block: 'B',
    time: '10.00',
    when: 'today',
  ),
  CareTask(
    id: 't4',
    activity: 'Pemupukan',
    plantName: 'Paprika Merah',
    block: 'A',
    time: '13.00',
    when: 'today',
  ),
  CareTask(
    id: 't5',
    activity: 'Penyiraman',
    plantName: 'Tomat Ceri',
    block: 'A',
    time: '16.00',
    when: 'today',
  ),
  CareTask(
    id: 't6',
    activity: 'Pemupukan',
    plantName: 'Tomat Ceri',
    block: 'A',
    time: 'Besok · 08.00',
    when: 'upcoming',
  ),
  CareTask(
    id: 't7',
    activity: 'Pengecekan',
    plantName: 'Stroberi',
    block: 'C',
    time: 'Besok · 09.00',
    when: 'upcoming',
  ),
  CareTask(
    id: 't8',
    activity: 'Penyiraman',
    plantName: 'Bayam Hijau',
    block: 'B',
    time: 'Kamis · 07.00',
    when: 'upcoming',
    notif: false,
  ),
  CareTask(
    id: 't9',
    activity: 'Pengecekan',
    plantName: 'Selada Hidroponik',
    block: 'B',
    time: 'Kemarin · 09.00',
    when: 'done',
    done: true,
  ),
];

const sampleGrowth = [
  GrowthLog(
    '21 Des 2026',
    57,
    'Buah mulai memerah, daun sehat. Ajir sudah terpasang.',
    imgTomato,
  ),
  GrowthLog(
    '7 Des 2026',
    38,
    'Bunga pertama muncul. Pemupukan susulan diberikan.',
    imgSprout,
  ),
  GrowthLog('23 Nov 2026', 24, 'Daun sejati 6 helai, batang kokoh.', imgHands),
  GrowthLog(
    '12 Nov 2026',
    12,
    'Pindah tanam dari persemaian ke bed A1.',
    imgSeedling,
  ),
];

const galleryPhotos = [
  imgTomato,
  imgGreenhouse,
  imgSprout,
  imgRows,
  imgHands,
  imgSeedling,
];

// ── Theme ────────────────────────────────────────────────────────────────────
ThemeData agroTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AgroColors.primary,
    primary: AgroColors.primary,
    secondary: AgroColors.ai,
    surface: AgroColors.card,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AgroColors.background,
    fontFamily: 'PlusJakartaSans',
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w800,
        color: AgroColors.textPrimary,
        letterSpacing: -0.3,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: AgroColors.textPrimary,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AgroColors.textPrimary,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AgroColors.textPrimary,
      ),
      bodyMedium: TextStyle(fontSize: 14, color: AgroColors.textPrimary),
      bodySmall: TextStyle(fontSize: 12.5, color: AgroColors.textSecondary),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(color: Color(0xFF8AA295), fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AgroColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AgroColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AgroColors.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AgroColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AgroColors.error, width: 1.6),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AgroColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AgroColors.primary,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: AgroColors.primary, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: AgroColors.primary,
      side: const BorderSide(color: AgroColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
      labelStyle: const TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      showCheckmark: false,
    ),
  );
}

// ── Shared components ────────────────────────────────────────────────────────
class PlantThumb extends StatelessWidget {
  const PlantThumb(
    this.photo, {
    super.key,
    this.width,
    this.height,
    this.radius = 16,
  });
  final String photo;
  final double? width, height, radius;
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius ?? 16),
      child: Image.asset(
        photo,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: width,
          height: height,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AgroColors.secondary, AgroColors.primaryDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: const Icon(Icons.eco, color: Colors.white70, size: 36),
        ),
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});
  final PlantStatus status;
  @override
  Widget build(BuildContext context) {
    final sehat = status == PlantStatus.sehat;
    final fg = sehat ? AgroColors.primary : AgroColors.warning;
    final bg = sehat
        ? AgroColors.primaryContainer
        : AgroColors.warningContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            sehat ? Icons.check_circle : Icons.warning_amber_rounded,
            size: 13,
            color: fg,
          ),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class AgroCard extends StatelessWidget {
  const AgroCard({super.key, required this.child, this.padding, this.onTap});
  final Widget child;
  final EdgeInsets? padding;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: AgroColors.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AgroColors.border),
          ),
          child: child,
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: AgroColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              action!,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
      ],
    );
  }
}

class BackHeader extends StatelessWidget {
  const BackHeader(
    this.title, {
    super.key,
    this.subtitle,
    this.actions,
    this.onBack,
  });
  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
      child: Row(
        children: [
          IconButton(
            onPressed:
                onBack ??
                () {
                  if (Navigator.canPop(context)) Navigator.pop(context);
                },
            icon: const Icon(Icons.arrow_back, color: AgroColors.textPrimary),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                if (subtitle != null)
                  Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          ...?actions,
        ],
      ),
    );
  }
}

class TaskTile extends StatelessWidget {
  const TaskTile(this.task, {super.key, this.onToggle, this.compact = false});
  final CareTask task;
  final VoidCallback? onToggle;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 6 : 8),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: task.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(task.icon, color: task.color, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.activity,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: task.done
                        ? AgroColors.textSecondary
                        : AgroColors.textPrimary,
                    decoration: task.done ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  '${task.plantName} · Blok ${task.block}',
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                task.time,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AgroColors.textSecondary,
                ),
              ),
              if (task.notif)
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.notifications_active_outlined,
                    size: 14,
                    color: AgroColors.ai,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(99),
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: task.done ? AgroColors.primary : Colors.transparent,
                border: Border.all(
                  color: task.done
                      ? AgroColors.primary
                      : const Color(0xFFB9CBC0),
                  width: 1.8,
                ),
              ),
              child: task.done
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

class AgroBottomNav extends StatelessWidget {
  const AgroBottomNav(this.index, {super.key, this.onTap});
  final int index;
  final ValueChanged<int>? onTap;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AgroColors.border)),
      ),
      child: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: onTap,
        backgroundColor: Colors.white,
        indicatorColor: AgroColors.primaryContainer,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: AgroColors.primary),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.eco_outlined),
            selectedIcon: Icon(Icons.eco, color: AgroColors.primary),
            label: 'Tanaman',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month, color: AgroColors.primary),
            label: 'Jadwal',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: AgroColors.primary),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

Widget withNav(Widget body, int index, {Widget? fab}) => Scaffold(
  body: body,
  floatingActionButton: fab,
  bottomNavigationBar: AgroBottomNav(index),
);

// ── M02 · Authentication ─────────────────────────────────────────────────────
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.onLogin});
  final VoidCallback? onLogin;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool register = false;
  bool obscure = true;
  String? error;
  final name = TextEditingController();
  final email = TextEditingController(text: 'ayyasy@agrops.id');
  final password = TextEditingController(text: 'greenhouse');

  void submit() {
    final e = email.text.trim();
    final emailOk = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e);
    setState(() {
      if (register && name.text.trim().isEmpty) {
        error = 'Nama wajib diisi.';
      } else if (!emailOk) {
        error = 'Format email tidak valid.';
      } else if (password.text.length < 6) {
        error = 'Password minimal 6 karakter.';
      } else {
        error = null;
      }
    });
    if (error == null) widget.onLogin?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          children: [
            Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AgroColors.secondary, AgroColors.primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.eco, color: Colors.white, size: 34),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Agrops',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: AgroColors.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Smart Agriculture & Greenhouse\nOperations Management',
              style: TextStyle(
                fontSize: 14.5,
                height: 1.45,
                color: AgroColors.textSecondary,
              ),
            ),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFE9F0EB),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  _authTab(
                    'Masuk',
                    !register,
                    () => setState(() => register = false),
                  ),
                  _authTab(
                    'Daftar',
                    register,
                    () => setState(() => register = true),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (register) ...[
              _label('Nama lengkap'),
              TextField(
                controller: name,
                decoration: const InputDecoration(
                  hintText: 'Nama staf greenhouse',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 14),
            ],
            _label('Email'),
            TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                hintText: 'nama@agrops.id',
                prefixIcon: Icon(Icons.mail_outline),
              ),
            ),
            const SizedBox(height: 14),
            _label('Password'),
            TextField(
              controller: password,
              obscureText: obscure,
              decoration: InputDecoration(
                hintText: 'Minimal 6 karakter',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => obscure = !obscure),
                  icon: Icon(
                    obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDECEC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 18,
                      color: AgroColors.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        error!,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AgroColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (!register)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {},
                  style: TextButton.styleFrom(
                    foregroundColor: AgroColors.primary,
                  ),
                  child: const Text(
                    'Lupa password?',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              )
            else
              const SizedBox(height: 16),
            ElevatedButton(
              onPressed: submit,
              child: Text(register ? 'Buat Akun' : 'Masuk'),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AgroColors.aiContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, size: 17, color: AgroColors.aiDark),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Akun demo sudah terisi — ketuk Masuk untuk mencoba.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AgroColors.aiDark,
                      ),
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

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(
      t,
      style: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: AgroColors.textPrimary,
      ),
    ),
  );

  Widget _authTab(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: active ? AgroColors.primary : AgroColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

// ── M03 · Dashboard ──────────────────────────────────────────────────────────
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.plants,
    required this.tasks,
    this.onToggleTask,
    this.onOpenAi,
    this.onSeeSchedule,
    this.onSeeAttention,
    this.onOpenPlant,
  });
  final List<Plant> plants;
  final List<CareTask> tasks;
  final ValueChanged<CareTask>? onToggleTask;
  final VoidCallback? onOpenAi, onSeeSchedule, onSeeAttention;
  final ValueChanged<Plant>? onOpenPlant;

  @override
  Widget build(BuildContext context) {
    final totalQty = plants.fold<int>(0, (s, p) => s + p.qty);
    final today = tasks.where((t) => t.when == 'today').toList();
    final todayPending = today.where((t) => !t.done).length;
    final attention = plants
        .where((p) => p.status == PlantStatus.perhatian)
        .toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 23,
                backgroundColor: AgroColors.primaryContainer,
                child: Text(
                  'A',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AgroColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Halo, Ayyasy',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AgroColors.textPrimary,
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 13,
                          color: AgroColors.secondary,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          'Greenhouse Bogor · Blok A–C',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Stack(
                children: [
                  IconButton(
                    onPressed: () {},
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AgroColors.border),
                    ),
                    icon: const Icon(
                      Icons.notifications_none,
                      color: AgroColors.textPrimary,
                    ),
                  ),
                  Positioned(
                    right: 11,
                    top: 11,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AgroColors.error,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          // GPS Weather Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AgroColors.primary, AgroColors.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '28°C',
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              height: 1.05,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Cerah berawan · ideal untuk fotosintesis',
                            style: TextStyle(fontSize: 13, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.wb_sunny,
                        color: Color(0xFFFFD54F),
                        size: 32,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _weatherChip(Icons.water_drop_outlined, 'Kelembapan 72%'),
                    _weatherChip(Icons.my_location, '-6.5971, 106.8060'),
                    _weatherChip(Icons.schedule, 'Diperbarui 17.45 WIB'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _kpi(
                context,
                Icons.eco_outlined,
                '$totalQty',
                'Total Tanaman',
                AgroColors.primary,
                null,
              ),
              const SizedBox(width: 10),
              _kpi(
                context,
                Icons.calendar_month_outlined,
                '$todayPending',
                'Jadwal Hari Ini',
                const Color(0xFF0284C7),
                onSeeSchedule,
              ),
              const SizedBox(width: 10),
              _kpi(
                context,
                Icons.warning_amber_rounded,
                '${attention.length}',
                'Perlu Perhatian',
                AgroColors.warning,
                onSeeAttention,
              ),
            ],
          ),
          const SizedBox(height: 14),
          // AI banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AgroColors.aiDark, AgroColors.ai],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: AgroColors.aiDark,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 13),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Identifikasi Tanaman AI',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Foto tanaman, dapatkan nama & rekomendasi rawat.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.white,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: onOpenAi,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AgroColors.aiDark,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: const Text('Scan'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionHeader(
            'Perawatan Hari Ini',
            action: 'Lihat semua',
            onAction: onSeeSchedule,
          ),
          const SizedBox(height: 6),
          AgroCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                for (var i = 0; i < today.length; i++) ...[
                  TaskTile(
                    today[i],
                    compact: true,
                    onToggle: () => onToggleTask?.call(today[i]),
                  ),
                  if (i < today.length - 1)
                    const Divider(height: 1, color: AgroColors.border),
                ],
              ],
            ),
          ),
          if (attention.isNotEmpty) ...[
            const SizedBox(height: 20),
            SectionHeader(
              'Perlu Perhatian',
              action: 'Lihat tanaman',
              onAction: onSeeAttention,
            ),
            const SizedBox(height: 8),
            for (final p in attention)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AgroCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () => onOpenPlant?.call(p),
                  child: Row(
                    children: [
                      PlantThumb(p.photo, width: 52, height: 52, radius: 13),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.name,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Blok ${p.block} · ${p.qty} tanaman',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(p.status),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _weatherChip(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.white),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    ),
  );

  Widget _kpi(
    BuildContext context,
    IconData icon,
    String value,
    String label,
    Color color,
    VoidCallback? onTap,
  ) {
    return Expanded(
      child: AgroCard(
        padding: const EdgeInsets.all(13),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(height: 9),
            Text(
              value,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: AgroColors.textPrimary,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AgroColors.textSecondary,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── M04 · Daftar Tanaman ─────────────────────────────────────────────────────
class PlantListScreen extends StatefulWidget {
  const PlantListScreen({
    super.key,
    required this.plants,
    required this.tasks,
    this.initialFilter = 'Semua',
    this.onOpenPlant,
    this.onAddPlant,
  });
  final List<Plant> plants;
  final List<CareTask> tasks;
  final String initialFilter;
  final ValueChanged<Plant>? onOpenPlant;
  final VoidCallback? onAddPlant;
  @override
  State<PlantListScreen> createState() => _PlantListScreenState();
}

class _PlantListScreenState extends State<PlantListScreen> {
  String query = '';
  late String filter = widget.initialFilter;
  static const filters = [
    'Semua',
    'Blok A',
    'Blok B',
    'Blok C',
    'Sehat',
    'Perlu Perhatian',
  ];

  List<Plant> get visible => widget.plants.where((p) {
    final q = query.toLowerCase();
    final matchQ =
        q.isEmpty ||
        p.name.toLowerCase().contains(q) ||
        p.latin.toLowerCase().contains(q);
    final matchF = switch (filter) {
      'Semua' => true,
      'Sehat' => p.status == PlantStatus.sehat,
      'Perlu Perhatian' => p.status == PlantStatus.perhatian,
      _ => 'Blok ${p.block}' == filter,
    };
    return matchQ && matchF;
  }).toList();

  String nextSchedule(Plant p) {
    final t = widget.tasks
        .where((t) => t.plantName == p.name && !t.done)
        .firstOrNull;
    if (t == null) return 'Tidak ada jadwal terdekat';
    final when = t.when == 'today' ? 'Hari ini' : t.time.split(' · ').first;
    final time = t.when == 'today' ? t.time : t.time.split(' · ').last;
    return '${t.activity} · $when $time';
  }

  @override
  Widget build(BuildContext context) {
    final list = visible;
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tanaman',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.plants.length} bed aktif · 3 blok greenhouse',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: widget.onAddPlant,
                      style: IconButton.styleFrom(
                        backgroundColor: AgroColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  onChanged: (v) => setState(() => query = v),
                  decoration: const InputDecoration(
                    hintText: 'Cari tanaman…',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final f in filters)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              f,
                              style: TextStyle(
                                color: filter == f
                                    ? Colors.white
                                    : AgroColors.textSecondary,
                              ),
                            ),
                            selected: filter == f,
                            onSelected: (_) => setState(() => filter = f),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: list.isEmpty
                ? _emptyState(context)
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 96),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _plantCard(context, list[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _plantCard(BuildContext context, Plant p) {
    return AgroCard(
      padding: const EdgeInsets.all(12),
      onTap: () => widget.onOpenPlant?.call(p),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PlantThumb(p.photo, width: 82, height: 96, radius: 14),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AgroColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      color: AgroColors.textSecondary,
                      size: 20,
                    ),
                  ],
                ),
                Text(
                  p.latin,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontStyle: FontStyle.italic,
                    color: AgroColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusBadge(p.status),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF4F1),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'Blok ${p.block} · ${p.qty} tanaman',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AgroColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule,
                      size: 15,
                      color: AgroColors.secondary,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        nextSchedule(p),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AgroColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(
                color: AgroColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off,
                size: 36,
                color: AgroColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Tanaman tidak ditemukan',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            const Text(
              'Coba ubah kata kunci atau filter yang dipilih.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AgroColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => setState(() {
                query = '';
                filter = 'Semua';
              }),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              child: const Text('Reset Filter'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── M05 · Detail Tanaman ─────────────────────────────────────────────────────
class PlantDetailScreen extends StatefulWidget {
  const PlantDetailScreen({
    super.key,
    required this.plant,
    required this.tasks,
    this.onToggleTask,
    this.onEdit,
    this.onDelete,
    this.onOpenGrowth,
  });
  final Plant plant;
  final List<CareTask> tasks;
  final ValueChanged<CareTask>? onToggleTask;
  final Future<Plant?> Function()? onEdit;
  final VoidCallback? onDelete, onOpenGrowth;
  @override
  State<PlantDetailScreen> createState() => _PlantDetailScreenState();
}

class _PlantDetailScreenState extends State<PlantDetailScreen> {
  late Plant _plant = widget.plant;
  int tab = 0; // 0 Jadwal · 1 Riwayat · 2 Galeri

  Future<void> confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(
          Icons.delete_outline,
          color: AgroColors.error,
          size: 32,
        ),
        title: const Text('Hapus tanaman?'),
        content: Text(
          '${_plant.name} beserta jadwal dan riwayatnya akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AgroColors.error,
              minimumSize: const Size(0, 44),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true) widget.onDelete?.call();
  }

  @override
  Widget build(BuildContext context) {
    final p = _plant;
    final plantTasks = widget.tasks
        .where((t) => t.plantName == p.name)
        .toList();
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Stack(
            children: [
              PlantThumb(
                p.photo,
                width: double.infinity,
                height: 272,
                radius: 0,
              ),
              Container(
                height: 272,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.35),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.25),
                    ],
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      _glassBtn(Icons.arrow_back, () {
                        if (Navigator.canPop(context)) Navigator.pop(context);
                      }),
                      const Spacer(),
                      _glassBtn(Icons.edit_outlined, () async {
                        final edited = await widget.onEdit?.call();
                        if (edited != null && mounted) {
                          setState(() => _plant = edited);
                        }
                      }),
                      const SizedBox(width: 8),
                      _glassBtn(Icons.delete_outline, confirmDelete),
                    ],
                  ),
                ),
              ),
              Positioned(left: 20, bottom: 16, child: StatusBadge(p.status)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            p.latin,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontStyle: FontStyle.italic,
                              color: AgroColors.textSecondary,
                            ),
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
                        color: AgroColors.primaryContainer,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'Blok ${p.block}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AgroColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _info(
                      context,
                      Icons.calendar_month_outlined,
                      'Tanggal Tanam',
                      p.plantedAt,
                    ),
                    const SizedBox(width: 10),
                    _info(
                      context,
                      Icons.eco_outlined,
                      'Jumlah',
                      '${p.qty} tanaman',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _info(
                      context,
                      Icons.my_location,
                      'Koordinat GPS',
                      '${p.lat.toStringAsFixed(4)}, ${p.lng.toStringAsFixed(4)}',
                    ),
                    const SizedBox(width: 10),
                    _info(
                      context,
                      Icons.thermostat_outlined,
                      'Kondisi Ideal',
                      '24–30°C · 70%',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AgroColors.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.tips_and_updates_outlined,
                        color: AgroColors.primary,
                        size: 21,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Rekomendasi Perawatan Awal',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: AgroColors.primaryDark,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              p.notes,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.45,
                                color: AgroColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F0EB),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => tab = i),
                            borderRadius: BorderRadius.circular(11),
                            child: Container(
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: tab == i
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Text(
                                ['Jadwal', 'Riwayat', 'Galeri'][i],
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: tab == i
                                      ? AgroColors.primary
                                      : AgroColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (tab == 0)
                  AgroCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: plantTasks.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: Text(
                              'Belum ada jadwal untuk tanaman ini.',
                              style: TextStyle(color: AgroColors.textSecondary),
                            ),
                          )
                        : Column(
                            children: [
                              for (var i = 0; i < plantTasks.length; i++) ...[
                                TaskTile(
                                  plantTasks[i],
                                  compact: true,
                                  onToggle: () => setState(
                                    () => widget.onToggleTask?.call(
                                      plantTasks[i],
                                    ),
                                  ),
                                ),
                                if (i < plantTasks.length - 1)
                                  const Divider(
                                    height: 1,
                                    color: AgroColors.border,
                                  ),
                              ],
                            ],
                          ),
                  )
                else if (tab == 1) ...[
                  for (final log in sampleGrowth.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AgroCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            PlantThumb(
                              log.photo,
                              width: 54,
                              height: 54,
                              radius: 12,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    log.date,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    log.note,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            _heightChip(log.heightCm),
                          ],
                        ),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: widget.onOpenGrowth,
                    icon: const Icon(Icons.timeline, size: 19),
                    label: const Text('Lihat Riwayat Lengkap'),
                  ),
                ] else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: galleryPhotos.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                    itemBuilder: (_, i) =>
                        PlantThumb(galleryPhotos[i], radius: 14),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassBtn(IconData icon, VoidCallback? onTap) => Material(
    color: Colors.white.withValues(alpha: 0.92),
    shape: const CircleBorder(),
    child: IconButton(
      onPressed: onTap,
      icon: Icon(icon, color: AgroColors.textPrimary, size: 21),
    ),
  );

  Widget _heightChip(double cm) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: AgroColors.primaryContainer,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      '${cm.toStringAsFixed(0)} cm',
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        color: AgroColors.primary,
      ),
    ),
  );

  Widget _info(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Expanded(
      child: AgroCard(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: AgroColors.secondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AgroColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AgroColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ── M06 · Form Tanaman ───────────────────────────────────────────────────────
class PlantFormScreen extends StatefulWidget {
  const PlantFormScreen({super.key, this.initial, this.fromAi = false});
  final Plant? initial;
  final bool fromAi;
  @override
  State<PlantFormScreen> createState() => _PlantFormScreenState();
}

class _PlantFormScreenState extends State<PlantFormScreen> {
  late final name = TextEditingController(text: widget.initial?.name ?? '');
  late final qty = TextEditingController(text: '${widget.initial?.qty ?? 24}');
  late final notes = TextEditingController(text: widget.initial?.notes ?? '');
  late String block = widget.initial?.block ?? 'A';
  late PlantStatus status = widget.initial?.status ?? PlantStatus.sehat;
  late String photo = widget.initial?.photo ?? imgSeedling;
  String plantedAt = '21 Des 2026';
  int photoIdx = 0;
  static const photoOptions = [imgSeedling, imgLeaf, imgRows, imgGreenhouse];

  bool get valid => name.text.trim().isNotEmpty;

  Future<void> pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime(2026, 12, 21),
      firstDate: DateTime(2024),
      lastDate: DateTime(2027),
    );
    if (d != null) {
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'Mei',
        'Jun',
        'Jul',
        'Agu',
        'Sep',
        'Okt',
        'Nov',
        'Des',
      ];
      setState(() => plantedAt = '${d.day} ${months[d.month - 1]} ${d.year}');
    }
  }

  void save() {
    final base = widget.initial;
    Navigator.pop(
      context,
      Plant(
        id: base?.id ?? 'p${DateTime.now().millisecondsSinceEpoch}',
        name: name.text.trim(),
        latin: base?.latin ?? 'Spesies belum teridentifikasi',
        block: block,
        plantedAt: base?.plantedAt ?? plantedAt,
        status: status,
        photo: photo,
        qty: int.tryParse(qty.text) ?? 1,
        notes: notes.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.initial != null && !widget.fromAi;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BackHeader(
              editing ? 'Edit Tanaman' : 'Tambah Tanaman',
              subtitle: widget.fromAi
                  ? 'Terisi dari hasil AI — periksa sebelum simpan'
                  : 'Lengkapi data tanaman greenhouse',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  Stack(
                    children: [
                      PlantThumb(
                        photo,
                        width: double.infinity,
                        height: 148,
                        radius: 20,
                      ),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: Row(
                          children: [
                            _photoBtn(Icons.photo_camera_outlined, 'Kamera'),
                            const SizedBox(width: 8),
                            _photoBtn(Icons.photo_library_outlined, 'Galeri'),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _label('Nama tanaman *'),
                  TextField(
                    controller: name,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'cth. Tomat Ceri',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Blok greenhouse *'),
                            DropdownButtonFormField<String>(
                              initialValue: block,
                              decoration: const InputDecoration(),
                              items: const [
                                DropdownMenuItem(
                                  value: 'A',
                                  child: Text('Blok A'),
                                ),
                                DropdownMenuItem(
                                  value: 'B',
                                  child: Text('Blok B'),
                                ),
                                DropdownMenuItem(
                                  value: 'C',
                                  child: Text('Blok C'),
                                ),
                              ],
                              onChanged: (v) =>
                                  setState(() => block = v ?? 'A'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Jumlah tanaman'),
                            TextField(
                              controller: qty,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                suffixText: 'tanaman',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _label('Tanggal tanam'),
                  InkWell(
                    onTap: pickDate,
                    borderRadius: BorderRadius.circular(14),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.calendar_month_outlined),
                        suffixIcon: Icon(Icons.arrow_drop_down),
                      ),
                      child: Text(
                        plantedAt,
                        style: const TextStyle(fontSize: 14.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _label('Status tanaman'),
                  Row(
                    children: [
                      _statusOption(PlantStatus.sehat),
                      const SizedBox(width: 10),
                      _statusOption(PlantStatus.perhatian),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _label('Catatan perawatan awal'),
                  TextField(
                    controller: notes,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'cth. Siram 2× sehari, beri ajir saat > 40 cm…',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AgroColors.aiContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.my_location, color: AgroColors.aiDark),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Koordinat GPS terdeteksi otomatis',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: AgroColors.aiDark,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                '-6.5971, 106.8060 · akurasi ±5 m',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AgroColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.check_circle, color: AgroColors.ai),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: ElevatedButton.icon(
                onPressed: valid ? save : null,
                icon: const Icon(Icons.save_outlined, size: 20),
                label: Text(editing ? 'Simpan Perubahan' : 'Simpan Tanaman'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _photoBtn(IconData icon, String label) => Expanded(
    child: ElevatedButton.icon(
      onPressed: () => setState(() {
        photoIdx = (photoIdx + 1) % photoOptions.length;
        photo = photoOptions[photoIdx];
      }),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.94),
        foregroundColor: AgroColors.primaryDark,
        minimumSize: const Size(0, 42),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(icon, size: 18),
      label: Text(label),
    ),
  );

  Widget _statusOption(PlantStatus s) {
    final active = status == s;
    final color = s == PlantStatus.sehat
        ? AgroColors.primary
        : AgroColors.warning;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => status = s),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? color.withValues(alpha: 0.12) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active ? color : AgroColors.border,
              width: active ? 1.6 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                s == PlantStatus.sehat
                    ? Icons.check_circle
                    : Icons.warning_amber_rounded,
                size: 18,
                color: color,
              ),
              const SizedBox(width: 7),
              Text(
                s.label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: active ? color : AgroColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(
      t,
      style: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: AgroColors.textPrimary,
      ),
    ),
  );
}

// ── M07 · Jadwal Perawatan ───────────────────────────────────────────────────
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key, required this.tasks, this.onToggleTask});
  final List<CareTask> tasks;
  final ValueChanged<CareTask>? onToggleTask;
  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  int tab = 0; // 0 Hari Ini · 1 Mendatang · 2 Selesai

  @override
  Widget build(BuildContext context) {
    final today = widget.tasks.where((t) => t.when == 'today').toList();
    final upcoming = widget.tasks
        .where((t) => t.when == 'upcoming' && !t.done)
        .toList();
    final done = widget.tasks.where((t) => t.done).toList();
    final lists = [today, upcoming, done];
    final counts = [today.length, upcoming.length, done.length];
    final doneToday = today.where((t) => t.done).length;
    final progress = today.isEmpty ? 0.0 : doneToday / today.length;

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jadwal Perawatan',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  'Senin, 21 Desember 2026',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AgroColors.primaryDark, AgroColors.primary],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Progres hari ini',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Text(
                            '$doneToday/${today.length} selesai',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 9,
                          backgroundColor: Colors.white.withValues(alpha: 0.25),
                          valueColor: const AlwaysStoppedAnimation(
                            Color(0xFF7BE3A8),
                          ),
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        today.length - doneToday == 0
                            ? 'Semua perawatan hari ini beres. Kerja bagus!'
                            : '${today.length - doneToday} tugas lagi — berikutnya ${today.where((t) => !t.done).firstOrNull?.activity ?? ''} pukul ${today.where((t) => !t.done).firstOrNull?.time ?? ''}.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F0EB),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => tab = i),
                            borderRadius: BorderRadius.circular(11),
                            child: Container(
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: tab == i
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Text(
                                '${['Hari Ini', 'Mendatang', 'Selesai'][i]} (${counts[i]})',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: tab == i
                                      ? AgroColors.primary
                                      : AgroColors.textSecondary,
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
          ),
          const SizedBox(height: 12),
          Expanded(
            child: lists[tab].isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: const BoxDecoration(
                            color: AgroColors.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.event_available,
                            size: 34,
                            color: AgroColors.primary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Tidak ada jadwal di sini',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Jadwal baru akan muncul otomatis.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AgroColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                    itemCount: lists[tab].length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final t = lists[tab][i];
                      return AgroCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        child: TaskTile(
                          t,
                          onToggle: () =>
                              setState(() => widget.onToggleTask?.call(t)),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ── M08 · Riwayat Pertumbuhan ────────────────────────────────────────────────
class GrowthScreen extends StatefulWidget {
  const GrowthScreen({super.key, this.plantName = 'Tomat Ceri'});
  final String plantName;
  @override
  State<GrowthScreen> createState() => _GrowthScreenState();
}

class _GrowthScreenState extends State<GrowthScreen> {
  final logs = List<GrowthLog>.of(sampleGrowth);

  Future<void> addLog() async {
    final height = TextEditingController();
    final note = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Tambah Log Pertumbuhan',
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: height,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Tinggi tanaman',
                suffixText: 'cm',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: note,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Catatan kondisi'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan Log'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && height.text.trim().isNotEmpty) {
      setState(
        () => logs.insert(
          0,
          GrowthLog(
            '21 Des 2026',
            double.tryParse(height.text) ?? 0,
            note.text.trim().isEmpty
                ? 'Dokumentasi pertumbuhan terbaru.'
                : note.text.trim(),
            imgSprout,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxH = logs.map((l) => l.heightCm).reduce((a, b) => a > b ? a : b);
    final chronological = logs.reversed.toList();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BackHeader(
              'Riwayat Pertumbuhan',
              subtitle: '${widget.plantName} · Blok A',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  AgroCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Pertumbuhan Tinggi',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '+${(logs.first.heightCm - logs.last.heightCm).toStringAsFixed(0)} cm dalam 6 minggu',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AgroColors.secondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AgroColors.primaryContainer,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                '${logs.first.heightCm.toStringAsFixed(0)} cm',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AgroColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 104,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (final log in chronological)
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${log.heightCm.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: AgroColors.primary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        width: 34,
                                        height: 14 + 62 * (log.heightCm / maxH),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              AgroColors.secondary,
                                              AgroColors.primary,
                                            ],
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                          ),
                                          borderRadius:
                                              const BorderRadius.vertical(
                                                top: Radius.circular(8),
                                              ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        log.date.substring(0, 6),
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          color: AgroColors.textSecondary,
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
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader('Linimasa Dokumentasi'),
                  const SizedBox(height: 10),
                  for (var i = 0; i < logs.length; i++)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Column(
                            children: [
                              Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: i == 0
                                      ? AgroColors.primary
                                      : Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AgroColors.primary,
                                    width: 2.4,
                                  ),
                                ),
                              ),
                              if (i < logs.length - 1)
                                Expanded(
                                  child: Container(
                                    width: 2,
                                    color: AgroColors.border,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: AgroCard(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    PlantThumb(
                                      logs[i].photo,
                                      width: 62,
                                      height: 62,
                                      radius: 13,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  logs[i].date,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleSmall,
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 9,
                                                      vertical: 4,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: AgroColors
                                                      .primaryContainer,
                                                  borderRadius:
                                                      BorderRadius.circular(99),
                                                ),
                                                child: Text(
                                                  '${logs[i].heightCm.toStringAsFixed(0)} cm',
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: AgroColors.primary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            logs[i].note,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              height: 1.4,
                                              color: AgroColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
              child: ElevatedButton.icon(
                onPressed: addLog,
                icon: const Icon(Icons.add, size: 20),
                label: const Text('Tambah Log Pertumbuhan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── M09 · AI Identification ──────────────────────────────────────────────────
class AiCaptureScreen extends StatefulWidget {
  const AiCaptureScreen({super.key, this.onSavePlant});
  final ValueChanged<Plant>? onSavePlant;
  @override
  State<AiCaptureScreen> createState() => _AiCaptureScreenState();
}

class _AiCaptureScreenState extends State<AiCaptureScreen> {
  String photo = imgLeaf;
  int idx = 0;
  bool analyzing = false;
  static const options = [imgLeaf, imgTomato, imgLettuce, imgStrawberry];

  Future<void> identify() async {
    setState(() => analyzing = true);
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    setState(() => analyzing = false);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            AiResultScreen(photo: photo, onSavePlant: widget.onSavePlant),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const BackHeader(
              'Identifikasi AI',
              subtitle: 'Kenali tanaman dari foto daun atau buah',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  Stack(
                    children: [
                      PlantThumb(
                        photo,
                        width: double.infinity,
                        height: 348,
                        radius: 24,
                      ),
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.all(22),
                          child: Stack(
                            children: [
                              for (final align in const [
                                Alignment.topLeft,
                                Alignment.topRight,
                                Alignment.bottomLeft,
                                Alignment.bottomRight,
                              ])
                                Align(
                                  alignment: align,
                                  child: Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      border: Border(
                                        top: align.y < 0
                                            ? const BorderSide(
                                                color: Colors.white,
                                                width: 3.4,
                                              )
                                            : BorderSide.none,
                                        bottom: align.y > 0
                                            ? const BorderSide(
                                                color: Colors.white,
                                                width: 3.4,
                                              )
                                            : BorderSide.none,
                                        left: align.x < 0
                                            ? const BorderSide(
                                                color: Colors.white,
                                                width: 3.4,
                                              )
                                            : BorderSide.none,
                                        right: align.x > 0
                                            ? const BorderSide(
                                                color: Colors.white,
                                                width: 3.4,
                                              )
                                            : BorderSide.none,
                                      ),
                                    ),
                                  ),
                                ),
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.center_focus_strong,
                                        size: 15,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Posisikan daun di dalam bingkai',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => setState(() {
                            idx = (idx + 1) % options.length;
                            photo = options[idx];
                          }),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AgroColors.aiDark,
                            side: const BorderSide(
                              color: AgroColors.ai,
                              width: 1.4,
                            ),
                          ),
                          icon: const Icon(
                            Icons.photo_camera_outlined,
                            size: 19,
                          ),
                          label: const Text('Kamera'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => setState(() {
                            idx = (idx + 1) % options.length;
                            photo = options[idx];
                          }),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AgroColors.aiDark,
                            side: const BorderSide(
                              color: AgroColors.ai,
                              width: 1.4,
                            ),
                          ),
                          icon: const Icon(
                            Icons.photo_library_outlined,
                            size: 19,
                          ),
                          label: const Text('Galeri'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AgroColors.aiContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          color: AgroColors.aiDark,
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Tips: foto daun dari dekat dengan cahaya cukup. Hindari bayangan dan latar yang ramai agar hasil lebih akurat.',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: AgroColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
              child: ElevatedButton.icon(
                onPressed: analyzing ? null : identify,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AgroColors.ai,
                  disabledBackgroundColor: AgroColors.aiContainer,
                ),
                icon: analyzing
                    ? const SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AgroColors.aiDark,
                        ),
                      )
                    : const Icon(Icons.auto_awesome, size: 20),
                label: Text(
                  analyzing ? 'Menganalisis…' : 'Identifikasi Tanaman',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AiResultScreen extends StatelessWidget {
  const AiResultScreen({super.key, this.photo = imgTomato, this.onSavePlant});
  final String photo;
  final ValueChanged<Plant>? onSavePlant;

  Future<void> saveToPlants(BuildContext context) async {
    final result = await Navigator.push<Plant>(
      context,
      MaterialPageRoute(
        builder: (_) => PlantFormScreen(
          fromAi: true,
          initial: Plant(
            id: 'ai-${DateTime.now().millisecondsSinceEpoch}',
            name: 'Tomat Ceri',
            latin: 'Solanum lycopersicum var. cerasiforme',
            block: 'A',
            plantedAt: '21 Des 2026',
            status: PlantStatus.sehat,
            photo: imgTomato,
            qty: 24,
            notes: 'Rekomendasi AI: siram 2× sehari, cahaya 6–8 jam, suhu 24–30°C, kelembapan 65–75%. Beri ajir saat tinggi > 40 cm.',
          ),
        ),
      ),
    );
    if (result != null && context.mounted) {
      onSavePlant?.call(result);
      Navigator.popUntil(context, (r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const BackHeader(
              'Hasil Identifikasi',
              subtitle: 'Dianalisis dari foto yang kamu unggah',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  Stack(
                    children: [
                      PlantThumb(
                        photo,
                        width: double.infinity,
                        height: 196,
                        radius: 22,
                      ),
                      Positioned(
                        right: 12,
                        top: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AgroColors.ai,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.auto_awesome,
                                size: 14,
                                color: Colors.white,
                              ),
                              SizedBox(width: 5),
                              Text(
                                'Keyakinan 94%',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: AgroColors.warningContainer,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AgroColors.warning.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: AgroColors.warning,
                          size: 21,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Hasil Identifikasi AI — Harap verifikasi kembali',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Tomat Ceri',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Solanum lycopersicum var. cerasiforme',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontStyle: FontStyle.italic,
                      color: AgroColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const SectionHeader('Rekomendasi Perawatan Awal'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _rec(
                        context,
                        Icons.water_drop_outlined,
                        'Penyiraman',
                        '2× sehari, pagi & sore',
                      ),
                      const SizedBox(width: 10),
                      _rec(
                        context,
                        Icons.wb_sunny_outlined,
                        'Cahaya',
                        '6–8 jam sinar langsung',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _rec(
                        context,
                        Icons.thermostat_outlined,
                        'Suhu',
                        '24–30°C optimal',
                      ),
                      const SizedBox(width: 10),
                      _rec(
                        context,
                        Icons.opacity_outlined,
                        'Kelembapan',
                        '65–75% di greenhouse',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AgroCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tips Perawatan',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 10),
                        for (final tip in const [
                          'Beri ajir saat tinggi melewati 40 cm.',
                          'Pangkas tunas air setiap minggu.',
                          'Pupuk NPK tiap 10–14 hari, dosis ringan.',
                        ])
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.check_circle,
                                  size: 18,
                                  color: AgroColors.ai,
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    tip,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      height: 1.4,
                                    ),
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
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
              child: Column(
                children: [
                  ElevatedButton.icon(
                    onPressed: () => saveToPlants(context),
                    icon: const Icon(Icons.save_outlined, size: 20),
                    label: const Text('Simpan ke Data Tanaman'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      if (Navigator.canPop(context)) Navigator.pop(context);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AgroColors.aiDark,
                      side: const BorderSide(color: AgroColors.ai, width: 1.4),
                    ),
                    icon: const Icon(Icons.refresh, size: 19),
                    label: const Text('Scan Ulang'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rec(BuildContext context, IconData icon, String label, String value) {
    return Expanded(
      child: AgroCard(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AgroColors.aiContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AgroColors.aiDark, size: 19),
            ),
            const SizedBox(height: 9),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AgroColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AgroColors.textPrimary,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── M10 · Profile & Settings ─────────────────────────────────────────────────
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.onLogout});
  final VoidCallback? onLogout;
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool notif = true;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        children: [
          Text('Profil', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AgroColors.primaryDark, AgroColors.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'A',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AgroColors.primary,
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
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Staff Operasional Greenhouse',
                        style: TextStyle(fontSize: 13, color: Colors.white),
                      ),
                      Text(
                        'ayyasy@agrops.id',
                        style: TextStyle(fontSize: 12.5, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {},
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.18),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 19),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader('Pengaturan'),
          const SizedBox(height: 8),
          AgroCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                _row(
                  Icons.location_on_outlined,
                  'Lokasi Greenhouse',
                  'Bogor · -6.5971, 106.8060',
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AgroColors.textSecondary,
                  ),
                ),
                const Divider(height: 1, color: AgroColors.border),
                _row(
                  Icons.notifications_outlined,
                  'Notifikasi Pengingat',
                  'Pengingat jadwal perawatan',
                  trailing: Switch(
                    value: notif,
                    activeThumbColor: Colors.white,
                    activeTrackColor: AgroColors.primary,
                    onChanged: (v) => setState(() => notif = v),
                  ),
                ),
                const Divider(height: 1, color: AgroColors.border),
                _row(
                  Icons.language_outlined,
                  'Bahasa',
                  'Bahasa Indonesia',
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AgroColors.textSecondary,
                  ),
                ),
                const Divider(height: 1, color: AgroColors.border),
                _row(
                  Icons.palette_outlined,
                  'Tema',
                  'Terang · Material 3',
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AgroColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader('Tentang'),
          const SizedBox(height: 8),
          AgroCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                _row(Icons.info_outline, 'Versi Aplikasi', 'Agrops v1.0.0'),
                const Divider(height: 1, color: AgroColors.border),
                _row(
                  Icons.help_outline,
                  'Bantuan',
                  'Panduan staf greenhouse',
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AgroColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            onPressed: widget.onLogout,
            style: OutlinedButton.styleFrom(
              foregroundColor: AgroColors.error,
              side: const BorderSide(color: AgroColors.error, width: 1.4),
            ),
            icon: const Icon(Icons.logout, size: 19),
            label: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  Widget _row(
    IconData icon,
    String title,
    String subtitle, {
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AgroColors.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AgroColors.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AgroColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AgroColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }
}

// ── M01 · Design System ──────────────────────────────────────────────────────
class DesignSystemScreen extends StatelessWidget {
  const DesignSystemScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const swatches = [
      ('Primary', AgroColors.primary, '#1B6B46'),
      ('Secondary', AgroColors.secondary, '#2F9E66'),
      ('AI Accent', AgroColors.ai, '#0E9F9F'),
      ('Container', AgroColors.primaryContainer, '#E6F4EC'),
      ('Background', AgroColors.background, '#F5F7F6'),
      ('Warning', AgroColors.warning, '#D97706'),
      ('Error', AgroColors.error, '#DC2626'),
      ('Text', AgroColors.textPrimary, '#121F18'),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const BackHeader(
              'Design System',
              subtitle: 'M01 · Material 3 · Plus Jakarta Sans',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  const SectionHeader('Warna'),
                  const SizedBox(height: 10),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: swatches.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 0.82,
                        ),
                    itemBuilder: (_, i) {
                      final (name, color, hex) = swatches[i];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 46,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(color: AgroColors.border),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AgroColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            hex,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AgroColors.textSecondary,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader('Tipografi'),
                  const SizedBox(height: 8),
                  AgroCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Display · 32/800',
                          style: TextStyle(
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                            color: AgroColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Headline · 24/800',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: AgroColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Title · 16/700 — Judul kartu & section',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AgroColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Body · 14/400 — Teks isi untuk catatan perawatan tanaman greenhouse.',
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.45,
                            color: AgroColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader('Tombol'),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () {},
                    child: const Text('Tombol Primer'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {},
                          child: const Text('Sekunder'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {},
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AgroColors.ai,
                          ),
                          icon: const Icon(Icons.auto_awesome, size: 18),
                          label: const Text('AI Teal'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const ElevatedButton(
                    onPressed: null,
                    child: Text('Disabled'),
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader('Badge, Chip & Input'),
                  const SizedBox(height: 8),
                  AgroCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            StatusBadge(PlantStatus.sehat),
                            StatusBadge(PlantStatus.perhatian),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const TextField(
                          decoration: InputDecoration(
                            hintText: 'Text input',
                            prefixIcon: Icon(Icons.search),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          initialValue: 'email-tidak-valid',
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            errorText: 'Format email tidak valid.',
                            prefixIcon: Icon(Icons.mail_outline),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader('Empty & Error State'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _stateCard(
                          Icons.inbox_outlined,
                          'Belum ada data',
                          AgroColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _stateCard(
                          Icons.cloud_off_outlined,
                          'Koneksi bermasalah',
                          AgroColors.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader('Ikonografi'),
                  const SizedBox(height: 8),
                  AgroCard(
                    child: Wrap(
                      spacing: 18,
                      runSpacing: 14,
                      children: [
                        for (final icon in const [
                          Icons.home_outlined,
                          Icons.eco_outlined,
                          Icons.calendar_month_outlined,
                          Icons.water_drop_outlined,
                          Icons.auto_awesome,
                          Icons.my_location,
                          Icons.photo_camera_outlined,
                          Icons.notifications_outlined,
                          Icons.person_outline,
                          Icons.timeline,
                        ])
                          Icon(icon, color: AgroColors.primary, size: 25),
                      ],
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

  Widget _stateCard(IconData icon, String label, Color color) => AgroCard(
    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
    child: Column(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 26),
        ),
        const SizedBox(height: 9),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AgroColors.textPrimary,
          ),
        ),
      ],
    ),
  );
}

// ── Root & integrasi antar-modul ─────────────────────────────────────────────
class AgropsApp extends StatefulWidget {
  const AgropsApp({super.key});
  @override
  State<AgropsApp> createState() => _AgropsAppState();
}

class _AgropsAppState extends State<AgropsApp> {
  final plants = samplePlants();
  final tasks = sampleTasks();
  final navKey = GlobalKey<NavigatorState>();
  final messengerKey = GlobalKey<ScaffoldMessengerState>();
  bool loggedIn = false;
  int tab = 0;
  String plantFilter = 'Semua';

  void toggleTask(CareTask t) => setState(() => t.done = !t.done);

  void showSnack(String msg) => messengerKey.currentState?.showSnackBar(
    SnackBar(
      content: Text(msg),
      behavior: SnackBarBehavior.floating,
      backgroundColor: AgroColors.primaryDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );

  Future<void> openPlant(Plant plant) async {
    await navKey.currentState!.push(
      MaterialPageRoute(
        builder: (_) => PlantDetailScreen(
          plant: plant,
          tasks: tasks,
          onToggleTask: toggleTask,
          onEdit: () async {
            final edited = await navKey.currentState!.push<Plant>(
              MaterialPageRoute(
                builder: (_) => PlantFormScreen(initial: plant),
              ),
            );
            if (edited != null) {
              setState(() {
                final i = plants.indexWhere((p) => p.id == plant.id);
                if (i >= 0) plants[i] = edited;
              });
              showSnack('${edited.name} berhasil diperbarui.');
            }
            return edited;
          },
          onDelete: () {
            setState(() => plants.removeWhere((p) => p.id == plant.id));
            navKey.currentState!.pop();
            showSnack('${plant.name} dihapus dari data tanaman.');
          },
          onOpenGrowth: () => navKey.currentState!.push(
            MaterialPageRoute(
              builder: (_) => GrowthScreen(plantName: plant.name),
            ),
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> addPlant() async {
    final result = await navKey.currentState!.push<Plant>(
      MaterialPageRoute(builder: (_) => const PlantFormScreen()),
    );
    if (result != null) {
      setState(() {
        plants.insert(0, result);
        plantFilter = 'Semua';
        tab = 1;
      });
      showSnack('${result.name} ditambahkan ke Blok ${result.block}.');
    }
  }

  void openAi() {
    navKey.currentState!.push(
      MaterialPageRoute(
        builder: (_) => AiCaptureScreen(
          onSavePlant: (plant) {
            setState(() {
              plants.insert(0, plant);
              plantFilter = 'Semua';
              tab = 1;
            });
            showSnack('${plant.name} tersimpan dari hasil AI.');
          },
        ),
      ),
    );
  }

  Widget dashboard() => DashboardScreen(
    plants: plants,
    tasks: tasks,
    onToggleTask: toggleTask,
    onOpenAi: openAi,
    onSeeSchedule: () => setState(() => tab = 2),
    onSeeAttention: () => setState(() {
      plantFilter = 'Perlu Perhatian';
      tab = 1;
    }),
    onOpenPlant: openPlant,
  );

  Widget plantList() => PlantListScreen(
    key: ValueKey('plants-$plantFilter'),
    plants: plants,
    tasks: tasks,
    initialFilter: plantFilter,
    onOpenPlant: openPlant,
    onAddPlant: addPlant,
  );

  Widget schedule() => ScheduleScreen(tasks: tasks, onToggleTask: toggleTask);

  Widget profile() => ProfileScreen(
    onLogout: () => setState(() {
      loggedIn = false;
      tab = 0;
    }),
  );

  Widget shell() {
    final pages = [dashboard(), plantList(), schedule(), profile()];
    return Scaffold(
      body: pages[tab],
      floatingActionButton: tab == 1
          ? FloatingActionButton.extended(
              onPressed: addPlant,
              backgroundColor: AgroColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text(
                'Tanaman',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      bottomNavigationBar: AgroBottomNav(
        tab,
        onTap: (i) => setState(() {
          tab = i;
          if (i == 1 && plantFilter != 'Semua') {
            // Filter dari KPI dashboard hanya sekali pakai.
            Future.microtask(() => plantFilter = 'Semua');
          }
        }),
      ),
    );
  }

  /// Render satu halaman penuh — dipakai screenshot per halaman (?screen=…).
  Widget singleScreen(String name) {
    final p = plants.first;
    return switch (name) {
      'auth' => AuthScreen(onLogin: () => setState(() => loggedIn = true)),
      'plants' => withNav(
        plantList(),
        1,
        fab: FloatingActionButton.extended(
          onPressed: addPlant,
          backgroundColor: AgroColors.primary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text(
            'Tanaman',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
      'detail' => PlantDetailScreen(
        plant: p,
        tasks: tasks,
        onToggleTask: toggleTask,
      ),
      'form' => const PlantFormScreen(),
      'schedule' => withNav(schedule(), 2),
      'growth' => const GrowthScreen(),
      'ai' => AiCaptureScreen(onSavePlant: (_) {}),
      'ai-result' => const AiResultScreen(),
      'profile' => withNav(profile(), 3),
      'design' => const DesignSystemScreen(),
      _ => withNav(dashboard(), 0),
    };
  }

  /// Mockup board: 10 artboard 390×844 dari widget yang sama persis
  /// dengan aplikasi berjalan — bukan gambar tempelan.
  Widget board() {
    final p = plants.first;
    final boards = <(String, Widget)>[
      ('M01 · Design System', const DesignSystemScreen()),
      ('M02 · Authentication', const AuthScreen()),
      ('M03 · Dashboard', withNav(dashboard(), 0)),
      (
        'M04 · Daftar Tanaman',
        withNav(
          PlantListScreen(plants: plants, tasks: tasks),
          1,
          fab: FloatingActionButton.extended(
            onPressed: () {},
            backgroundColor: AgroColors.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text(
              'Tanaman',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
      (
        'M05 · Detail Tanaman',
        PlantDetailScreen(plant: p, tasks: tasks, onToggleTask: toggleTask),
      ),
      ('M06 · Form Tanaman', const PlantFormScreen()),
      ('M07 · Jadwal Perawatan', withNav(schedule(), 2)),
      ('M08 · Riwayat Pertumbuhan', const GrowthScreen()),
      ('M09 · AI Identification', const AiResultScreen()),
      ('M10 · Profile & Settings', withNav(profile(), 3)),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFE4ECE6),
      body: Center(
        child: SizedBox(
          width: 5 * 264 + 4 * 18,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AgroColors.secondary, AgroColors.primaryDark],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.eco, color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AGROPS — Mockup 10 Artboard',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: AgroColors.textPrimary,
                            letterSpacing: -0.4,
                          ),
                        ),
                        Text(
                          'Smart Agriculture & Greenhouse Operations · Material 3 · 390×844 · Plus Jakarta Sans',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AgroColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AgroColors.primary,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Text(
                      'Flutter · render asli',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 18,
                runSpacing: 16,
                children: [
                  for (final (label, screen) in boards)
                    SizedBox(
                      width: 264,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AgroColors.primaryDark,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(26),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.16),
                                  blurRadius: 22,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(26),
                              child: SizedBox(
                                width: 264,
                                height: 264 * 844 / 390,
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
    final home = params.containsKey('board')
        ? board()
        : params.containsKey('screen')
        ? singleScreen(params['screen']!)
        : loggedIn
        ? shell()
        : AuthScreen(onLogin: () => setState(() => loggedIn = true));
    return MaterialApp(
      title: 'Agrops',
      debugShowCheckedModeBanner: false,
      theme: agroTheme(),
      navigatorKey: navKey,
      scaffoldMessengerKey: messengerKey,
      home: home,
    );
  }
}
