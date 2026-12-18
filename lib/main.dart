import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'avatar_image.dart';

const ink = Color(0xFF101118);
const panel = Color(0xFF1A1B24);
const gold = Color(0xFFD8B568);
const coral = Color(0xFFE55761);
const muted = Color(0xFF9B9BA8);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  runApp(WansaApp(preferences: preferences));
}

class WansaApp extends StatefulWidget {
  const WansaApp({super.key, required this.preferences});
  final SharedPreferences preferences;

  @override
  State<WansaApp> createState() => _WansaAppState();
}

class _WansaAppState extends State<WansaApp> {
  late final AppState appState = AppState(widget.preferences);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: appState,
        builder: (context, _) => MaterialApp(
          title: 'ونسة',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: ink,
            colorScheme: const ColorScheme.dark(
              primary: gold,
              secondary: coral,
              surface: panel,
            ),
            fontFamily: 'Roboto',
            useMaterial3: true,
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: panel,
              hintStyle: const TextStyle(color: muted),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: .06)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: gold),
              ),
            ),
          ),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: appState.isSignedIn
                ? HomeScreen(state: appState)
                : AuthScreen(state: appState),
          ),
        ),
      );
}

class AppState extends ChangeNotifier {
  AppState(this.preferences) {
    displayName = preferences.getString('displayName') ?? '';
    contact = preferences.getString('contact') ?? '';
    birthDate = preferences.getString('birthDate') ?? '';
    country = preferences.getString('country') ?? '';
    province = preferences.getString('province') ?? '';
    avatarPath = preferences.getString('avatarPath');
    isSignedIn = preferences.getBool('isSignedIn') ?? false;
    coins = preferences.getInt('coins') ?? 0;
    dailyReward = preferences.getInt('dailyReward') ?? 500;
    nextRewardAt = DateTime.tryParse(
          preferences.getString('nextRewardAt') ?? '',
        ) ??
        DateTime.now();
    _restoreRooms();
  }

  final SharedPreferences preferences;
  String displayName = '';
  String contact = '';
  String birthDate = '';
  String country = '';
  String province = '';
  String? avatarPath;
  bool isSignedIn = false;
  int coins = 0;
  int dailyReward = 500;
  DateTime nextRewardAt = DateTime.now();
  int activeTab = 1;
  final List<ChatRoom> rooms = [];

  void setActiveTab(int index) {
    activeTab = index;
    notifyListeners();
  }

  static const roomSeed = <ChatRoom>[
    ChatRoom(name: 'ليالي بغداد', id: '10524', owner: 'سارة', listeners: 28),
    ChatRoom(name: 'قهوة وموسيقى', id: '23871', owner: 'حيدر', listeners: 16),
    ChatRoom(name: 'أصدقاء ونسة', id: '64103', owner: 'نور', listeners: 9),
  ];

  void _restoreRooms() {
    final saved = preferences.getStringList('rooms');
    if (saved == null) {
      rooms.addAll(roomSeed);
      return;
    }
    rooms.addAll(saved.map(ChatRoom.decode));
  }

  Future<void> _saveRooms() async {
    await preferences.setStringList(
      'rooms',
      rooms.map((room) => room.encode()).toList(),
    );
  }

  Future<void> signIn({
    required String name,
    required String contactValue,
    required String dob,
    required String countryValue,
    required String provinceValue,
    String? imagePath,
  }) async {
    displayName = name.trim().isEmpty ? 'مستخدم ونسة' : name.trim();
    contact = contactValue.trim();
    birthDate = dob;
    country = countryValue;
    province = provinceValue;
    avatarPath = imagePath;
    isSignedIn = true;
    if (coins == 0) coins = 500;
    if (nextRewardAt.isBefore(DateTime.now())) {
      nextRewardAt = DateTime.now();
    }
    await _saveProfile();
    notifyListeners();
  }

  Future<void> _saveProfile() async {
    await preferences.setString('displayName', displayName);
    await preferences.setString('contact', contact);
    await preferences.setString('birthDate', birthDate);
    await preferences.setString('country', country);
    await preferences.setString('province', province);
    if (avatarPath != null) {
      await preferences.setString('avatarPath', avatarPath!);
    }
    await preferences.setBool('isSignedIn', isSignedIn);
    await preferences.setInt('coins', coins);
    await preferences.setInt('dailyReward', dailyReward);
    await preferences.setString('nextRewardAt', nextRewardAt.toIso8601String());
  }

  Future<void> updateProfile({
    required String name,
    required String dob,
    required String countryValue,
    required String provinceValue,
    String? imagePath,
  }) async {
    displayName = name;
    birthDate = dob;
    country = countryValue;
    province = provinceValue;
    avatarPath = imagePath ?? avatarPath;
    await _saveProfile();
    notifyListeners();
  }

  Future<void> signOut() async {
    isSignedIn = false;
    await preferences.setBool('isSignedIn', false);
    notifyListeners();
  }

  Future<void> deleteAccount() async {
    await preferences.clear();
    isSignedIn = false;
    displayName = '';
    contact = '';
    birthDate = '';
    country = '';
    province = '';
    avatarPath = null;
    coins = 0;
    dailyReward = 500;
    nextRewardAt = DateTime.now();
    rooms
      ..clear()
      ..addAll(roomSeed);
    notifyListeners();
  }

  Future<void> collectReward() async {
    if (DateTime.now().isBefore(nextRewardAt)) return;
    coins += dailyReward;
    nextRewardAt = DateTime.now().add(const Duration(hours: 24));
    await _saveProfile();
    notifyListeners();
  }

  Future<bool> buyUpgrade(int amount, int cost) async {
    if (coins < cost) return false;
    coins -= cost;
    dailyReward = amount;
    await _saveProfile();
    notifyListeners();
    return true;
  }

  Future<void> createRoom(ChatRoom room) async {
    rooms.insert(0, room);
    await _saveRooms();
    notifyListeners();
  }
}

class ChatRoom {
  const ChatRoom({
    required this.name,
    required this.id,
    required this.owner,
    this.listeners = 0,
    this.imagePath,
    this.isFavorite = false,
  });

  final String name;
  final String id;
  final String owner;
  final int listeners;
  final String? imagePath;
  final bool isFavorite;

  String encode() =>
      [name, id, owner, '$listeners', imagePath ?? '', '$isFavorite'].join('|');

  factory ChatRoom.decode(String value) {
    final parts = value.split('|');
    if (parts.length < 6) return AppState.roomSeed.first;
    return ChatRoom(
      name: parts[0],
      id: parts[1],
      owner: parts[2],
      listeners: int.tryParse(parts[3]) ?? 0,
      imagePath: parts[4].isEmpty ? null : parts[4],
      isFavorite: parts[5] == 'true',
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.state});
  final AppState state;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final contactController = TextEditingController();
  final passwordController = TextEditingController();
  final provinceController = TextEditingController();
  String country = 'العراق';
  String dob = '';
  String? avatarPath;
  bool register = true;
  bool phoneLogin = false;
  bool obscurePassword = true;

  @override
  void dispose() {
    nameController.dispose();
    contactController.dispose();
    passwordController.dispose();
    provinceController.dispose();
    super.dispose();
  }

  Future<void> pickAvatar() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 900,
    );
    if (file != null && mounted) setState(() => avatarPath = file.path);
  }

  Future<void> pickBirthday() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
      helpText: 'اختر تاريخ الميلاد',
    );
    if (selected != null) {
      setState(
          () => dob = '${selected.year}/${selected.month}/${selected.day}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
              children: [
                const BrandMark(size: 72),
                const SizedBox(height: 18),
                const Text(
                  'ونسة',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'مساحتك للحديث واللقاء',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted),
                ),
                const SizedBox(height: 28),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('إنشاء حساب')),
                    ButtonSegment(value: false, label: Text('تسجيل الدخول')),
                  ],
                  selected: {register},
                  onSelectionChanged: (value) =>
                      setState(() => register = value.first),
                ),
                const SizedBox(height: 22),
                if (register) ...[
                  Center(
                    child: InkWell(
                      onTap: pickAvatar,
                      borderRadius: BorderRadius.circular(50),
                      child: UserAvatar(
                          path: avatarPath,
                          name: nameController.text,
                          size: 78),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'إضافة صورة شخصية',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                  const SizedBox(height: 18),
                ],
                Form(
                  key: formKey,
                  child: Column(
                    children: [
                      if (register) ...[
                        TextFormField(
                          controller: nameController,
                          decoration: const InputDecoration(
                            labelText: 'الاسم',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                                  ? 'أدخل اسمك'
                                  : null,
                        ),
                        const SizedBox(height: 12),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: contactController,
                              keyboardType: phoneLogin
                                  ? TextInputType.phone
                                  : TextInputType.emailAddress,
                              decoration: InputDecoration(
                                labelText: phoneLogin
                                    ? 'رقم الهاتف'
                                    : 'البريد الإلكتروني',
                                prefixIcon: Icon(
                                  phoneLogin
                                      ? Icons.phone_outlined
                                      : Icons.email_outlined,
                                ),
                              ),
                              validator: (value) => value == null ||
                                      value.trim().isEmpty
                                  ? 'أدخل ${phoneLogin ? 'رقم الهاتف' : 'البريد الإلكتروني'}'
                                  : null,
                            ),
                          ),
                          if (!register) ...[
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              tooltip: 'التبديل بين البريد والهاتف',
                              onPressed: () =>
                                  setState(() => phoneLogin = !phoneLogin),
                              icon: Icon(phoneLogin
                                  ? Icons.email_outlined
                                  : Icons.phone),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: passwordController,
                        obscureText: obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'كلمة المرور',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                                () => obscurePassword = !obscurePassword),
                            icon: Icon(obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined),
                          ),
                        ),
                        validator: (value) => value == null || value.length < 8
                            ? 'كلمة المرور يجب ألا تقل عن 8 أحرف'
                            : null,
                      ),
                      if (register) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: pickBirthday,
                          icon: const Icon(Icons.cake_outlined),
                          label: Text(dob.isEmpty ? 'تاريخ الميلاد' : dob),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            alignment: Alignment.centerRight,
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: country,
                          decoration: const InputDecoration(
                            labelText: 'البلد',
                            prefixIcon: Icon(Icons.public),
                          ),
                          items: const [
                            'العراق',
                            'السعودية',
                            'الأردن',
                            'الكويت',
                            'مصر'
                          ]
                              .map((item) => DropdownMenuItem(
                                  value: item, child: Text(item)))
                              .toList(),
                          onChanged: (value) =>
                              setState(() => country = value ?? country),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: provinceController,
                          decoration: const InputDecoration(
                            labelText: 'المحافظة',
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                        ),
                      ],
                      if (!register)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: () => showMessage(
                              context,
                              'استعادة كلمة المرور تحتاج إلى ربط خدمة البريد أو الرسائل.',
                            ),
                            child: const Text('نسيت كلمة المرور؟'),
                          ),
                        ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: () async {
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          if (register && dob.isEmpty) {
                            showMessage(context, 'يرجى اختيار تاريخ الميلاد.');
                            return;
                          }
                          await widget.state.signIn(
                            name: register
                                ? nameController.text
                                : contactController.text.split('@').first,
                            contactValue: contactController.text,
                            dob: dob,
                            countryValue: country,
                            provinceValue: provinceController.text,
                            imagePath: avatarPath,
                          );
                        },
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(54),
                          backgroundColor: gold,
                          foregroundColor: ink,
                        ),
                        child: Text(register ? 'إنشاء حساب' : 'دخول إلى ونسة'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'نسخة واجهات تجريبية: يلزم ربط خادم آمن للمصادقة واستعادة الحساب.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.state});
  final AppState state;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final pages = [
      RoomsScreen(state: state),
      DiscoverScreen(state: state),
      StoreScreen(state: state),
      WalletScreen(state: state),
      ProfileScreen(state: state),
    ];
    return Scaffold(
      body: SafeArea(child: pages[state.activeTab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: state.activeTab,
        onDestinationSelected: state.setActiveTab,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.meeting_room_outlined), label: 'الغرف'),
          NavigationDestination(
              icon: Icon(Icons.explore_outlined), label: 'الرئيسية'),
          NavigationDestination(
              icon: Icon(Icons.storefront_outlined), label: 'المتجر'),
          NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              label: 'المحفظة'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'حسابي'),
        ],
      ),
    );
  }
}

class DiscoverScreen extends StatelessWidget {
  const DiscoverScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('أهلًا بك في ونسة',
                    style:
                        TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
              ),
              CoinPill(coins: state.coins),
            ],
          ),
          const SizedBox(height: 6),
          const Text('اكتشف غرفًا جديدة وابدأ حديثك',
              style: TextStyle(color: muted)),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF403322),
                  Color(0xFF1C1B22),
                  Color(0xFF28191E)
                ],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              border: Border.all(color: gold.withValues(alpha: .35)),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('مساحة تجمعنا',
                          style: TextStyle(
                              fontSize: 21, fontWeight: FontWeight.bold)),
                      SizedBox(height: 8),
                      Text('دردشة كتابية وصوتية مع أصدقاء جدد.',
                          style: TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
                const BrandMark(size: 66),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionHeading(title: 'استكشف ونسة'),
          const SizedBox(height: 14),
          Row(
            children: [
              _FeatureCard(
                icon: Icons.mic_none,
                title: 'الغرف',
                color: const Color(0xFF6047A5),
                onTap: () => _selectTab(state, 0),
              ),
              _FeatureCard(
                icon: Icons.storefront_outlined,
                title: 'المتجر',
                color: const Color(0xFFB36B39),
                onTap: () => _selectTab(state, 2),
              ),
              _FeatureCard(
                icon: Icons.account_balance_wallet_outlined,
                title: 'المحفظة',
                color: const Color(0xFF25856E),
                onTap: () => _selectTab(state, 3),
              ),
              _FeatureCard(
                icon: Icons.person_outline,
                title: 'الملف',
                color: const Color(0xFF386FA0),
                onTap: () => _selectTab(state, 4),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const SectionHeading(title: 'غرف نشطة', action: 'عرض الكل'),
          const SizedBox(height: 12),
          ...state.rooms.take(2).map(
                (room) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: RoomTile(
                      room: room, onTap: () => openRoom(context, room)),
                ),
              ),
        ],
      );

  void _selectTab(AppState state, int index) {
    state.setActiveTab(index);
  }
}

class RoomsScreen extends StatelessWidget {
  const RoomsScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
            child: Row(
              children: [
                const Expanded(
                  child: Text('الغرف الصوتية',
                      style:
                          TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                ),
                IconButton.filledTonal(
                  tooltip: 'إنشاء غرفة',
                  onPressed: () => showCreateRoom(context, state),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ),
          Expanded(
            child: state.rooms.isEmpty
                ? const Center(
                    child:
                        Text('لا توجد غرف بعد', style: TextStyle(color: muted)))
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: state.rooms.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final room = state.rooms[index];
                      return RoomTile(
                          room: room, onTap: () => openRoom(context, room));
                    },
                  ),
          ),
        ],
      );
}

Future<void> showCreateRoom(BuildContext context, AppState state) async {
  if (state.rooms.any((room) => room.owner == state.displayName)) {
    showMessage(context, 'يمكن لكل مستخدم امتلاك غرفة واحدة في هذه النسخة.');
    return;
  }
  final nameController = TextEditingController();
  final priceController = TextEditingController();
  String? imagePath;
  final picker = ImagePicker();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: panel,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setModalState) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          24,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('إنشاء غرفة',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () async {
                final file =
                    await picker.pickImage(source: ImageSource.gallery);
                if (file != null) setModalState(() => imagePath = file.path);
              },
              icon: Icon(imagePath == null
                  ? Icons.add_photo_alternate_outlined
                  : Icons.check_circle_outline),
              label: Text(
                  imagePath == null ? 'اختر صورة للغرفة' : 'تم اختيار صورة'),
            ),
            const SizedBox(height: 12),
            TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'اسم الغرفة')),
            const SizedBox(height: 12),
            TextField(
              controller: priceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'السعر بالعملات'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                final price = int.tryParse(priceController.text);
                if (imagePath == null ||
                    nameController.text.trim().isEmpty ||
                    price == null ||
                    price <= 0) {
                  showMessage(context, 'الصورة والاسم والسعر حقول إلزامية.');
                  return;
                }
                if (state.coins < price) {
                  showMessage(context, 'رصيدك غير كافٍ لشراء هذه الغرفة.');
                  return;
                }
                state.coins -= price;
                final id =
                    (10000 + DateTime.now().microsecondsSinceEpoch % 90000)
                        .toString();
                await state.createRoom(
                  ChatRoom(
                    name: nameController.text.trim(),
                    id: id,
                    owner: state.displayName,
                    imagePath: imagePath,
                  ),
                );
                await state.preferences.setInt('coins', state.coins);
                if (context.mounted) Navigator.pop(sheetContext);
              },
              child: const Text('شراء وإنشاء الغرفة'),
            ),
          ],
        ),
      ),
    ),
  );
  nameController.dispose();
  priceController.dispose();
}

class RoomTile extends StatelessWidget {
  const RoomTile({super.key, required this.room, required this.onTap});
  final ChatRoom room;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        color: panel,
        margin: EdgeInsets.zero,
        child: ListTile(
          onTap: onTap,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          leading: UserAvatar(path: room.imagePath, name: room.name, size: 52),
          title: Text(room.name,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('ID ${room.id}  •  ${room.listeners} مستمعًا',
              style: const TextStyle(color: muted)),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: gold),
        ),
      );
}

Future<void> openRoom(BuildContext context, ChatRoom room) {
  return Navigator.push<void>(
    context,
    MaterialPageRoute(builder: (_) => RoomScreen(room: room)),
  );
}

class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key, required this.room});
  final ChatRoom room;

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  final messageController = TextEditingController();
  final messages = <String>['أهلًا بالجميع 👋', 'نورتوا الغرفة'];
  final mics = List<String?>.filled(4, null);
  final mutedMics = <int>{};
  bool joined = false;
  bool musicPlaying = false;
  bool chatLocked = false;

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.room.name, style: const TextStyle(fontSize: 17)),
              Text('ID ${widget.room.id}',
                  style: const TextStyle(fontSize: 11, color: muted)),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'معلومات الغرفة',
              onPressed: () =>
                  showMessage(context, 'مالك الغرفة: ${widget.room.owner}'),
              icon: const Icon(Icons.info_outline),
            ),
            IconButton(
              tooltip: 'إعدادات الغرفة',
              onPressed: () => showRoomSettings(context),
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: gold.withValues(alpha: .45)),
              ),
              child: Row(
                children: [
                  UserAvatar(
                      path: widget.room.imagePath,
                      name: widget.room.name,
                      size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Text(widget.room.name,
                          style: const TextStyle(fontWeight: FontWeight.bold))),
                  IconButton(
                    tooltip: joined ? 'إلغاء الانضمام' : 'انضم إلى الغرفة',
                    onPressed: () => setState(() => joined = !joined),
                    icon: Icon(joined ? Icons.favorite : Icons.favorite_border,
                        color: joined ? coral : muted),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: List.generate(
                  4,
                  (index) => Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        mics[index] = mics[index] == null ? 'أنت' : null;
                      }),
                      child: Column(
                        children: [
                          Stack(
                            children: [
                              CircleAvatar(
                                radius: 27,
                                backgroundColor: mics[index] == null
                                    ? const Color(0xFF343541)
                                    : const Color(0xFF3B725B),
                                child: Icon(
                                    mics[index] == null
                                        ? Icons.mic_none
                                        : Icons.person,
                                    color: Colors.white),
                              ),
                              Positioned(
                                bottom: -3,
                                left: -4,
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () => setState(() {
                                    if (mutedMics.contains(index)) {
                                      mutedMics.remove(index);
                                    } else {
                                      mutedMics.add(index);
                                    }
                                  }),
                                  icon: Icon(
                                    mutedMics.contains(index)
                                        ? Icons.mic_off
                                        : Icons.mic,
                                    size: 15,
                                    color: mutedMics.contains(index)
                                        ? coral
                                        : gold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text('${index + 1} ${mics[index] ?? 'المايك'}',
                              style: const TextStyle(fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  tooltip: 'الموسيقى',
                  onPressed: () => setState(() => musicPlaying = !musicPlaying),
                  icon: Icon(musicPlaying ? Icons.pause : Icons.music_note),
                ),
                const SizedBox(width: 18),
                Text(
                    musicPlaying ? 'الموسيقى تعمل (محاكاة)' : 'الموسيقى متوقفة',
                    style: const TextStyle(color: muted, fontSize: 12)),
                const SizedBox(width: 18),
                IconButton.filledTonal(
                  tooltip: 'المتصدرون',
                  onPressed: () => showMessage(
                      context, 'قائمة المتصدرين ستظهر بعد ربط بيانات الهدايا.'),
                  icon: const Icon(Icons.leaderboard_outlined),
                ),
              ],
            ),
            const Divider(height: 24),
            Expanded(
              child: ListView.builder(
                reverse: true,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                itemCount: messages.length,
                itemBuilder: (context, index) => Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 9),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                        color: panel, borderRadius: BorderRadius.circular(16)),
                    child: Text(messages[messages.length - index - 1]),
                  ),
                ),
              ),
            ),
            if (chatLocked)
              const Padding(
                padding: EdgeInsets.all(14),
                child: Text('الدردشة متوقفة من قبل إدارة الغرفة',
                    style: TextStyle(color: muted)),
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'الهدايا',
                      onPressed: () => showMessage(
                          context, 'الهدايا ستُفعّل بعد ربط المتجر والخادم.'),
                      icon: const Icon(Icons.card_giftcard, color: gold),
                    ),
                    Expanded(
                      child: TextField(
                        controller: messageController,
                        onSubmitted: (_) => sendMessage(),
                        decoration: InputDecoration(
                          hintText: 'اكتب رسالة...',
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 15, vertical: 12),
                          suffixIcon: IconButton(
                            onPressed: sendMessage,
                            icon: const Icon(Icons.send_rounded, color: gold),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );

  void sendMessage() {
    final text = messageController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      messages.add(text);
      messageController.clear();
    });
  }

  Future<void> showRoomSettings(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: panel,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
                title: Text('إعدادات الغرفة',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            ListTile(
              leading:
                  Icon(chatLocked ? Icons.chat : Icons.chat_bubble_outline),
              title: Text(chatLocked ? 'تشغيل الدردشة' : 'إيقاف الدردشة'),
              onTap: () {
                setState(() => chatLocked = !chatLocked);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: coral),
              title: const Text('حذف الدردشة (محليًا)'),
              onTap: () {
                setState(messages.clear);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.music_note),
              title: const Text('تشغيل / إيقاف الموسيقى'),
              onTap: () {
                setState(() => musicPlaying = !musicPlaying);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class StoreScreen extends StatelessWidget {
  const StoreScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              const Expanded(
                  child: Text('المتجر',
                      style: TextStyle(
                          fontSize: 24, fontWeight: FontWeight.bold))),
              CoinPill(coins: state.coins),
            ],
          ),
          const SizedBox(height: 8),
          const Text('طوّر مكافأتك اليومية أو تصفح عناصر ونسة.',
              style: TextStyle(color: muted)),
          const SizedBox(height: 22),
          const SectionHeading(title: 'ترقية العداد اليومي'),
          const SizedBox(height: 12),
          _UpgradeTile(amount: 750, cost: 9000, state: state),
          _UpgradeTile(amount: 1000, cost: 18000, state: state),
          _UpgradeTile(amount: 1500, cost: 36000, state: state),
          const SizedBox(height: 22),
          const SectionHeading(title: 'قريبًا في المتجر'),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _StoreCard(icon: Icons.card_giftcard, title: 'الهدايا'),
              _StoreCard(icon: Icons.crop_square, title: 'الإطارات'),
              _StoreCard(icon: Icons.wallpaper_outlined, title: 'الخلفيات'),
              _StoreCard(icon: Icons.diamond_outlined, title: 'الدخوليات'),
              _StoreCard(icon: Icons.tag, title: 'معرّفات ID'),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'الشراء والهدايا معروضة كواجهات تجريبية فقط؛ لا توجد معاملات مالية حقيقية.',
            style: TextStyle(color: muted, fontSize: 11),
          ),
        ],
      );
}

class _UpgradeTile extends StatelessWidget {
  const _UpgradeTile(
      {required this.amount, required this.cost, required this.state});
  final int amount;
  final int cost;
  final AppState state;

  @override
  Widget build(BuildContext context) => Card(
        color: panel,
        margin: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          leading: const Icon(Icons.speed, color: gold),
          title: Text('$amount عملة يوميًا'),
          subtitle: Text('الترقية الدائمة • $cost عملة'),
          trailing: FilledButton.tonal(
            onPressed: () async {
              final success = await state.buyUpgrade(amount, cost);
              if (context.mounted) {
                showMessage(context,
                    success ? 'تم تحديث المكافأة اليومية.' : 'رصيدك غير كافٍ.');
              }
            },
            child: const Text('شراء'),
          ),
        ),
      );
}

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key, required this.state});
  final AppState state;

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  Timer? timer;
  Duration remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    updateRemaining();
    timer =
        Timer.periodic(const Duration(seconds: 1), (_) => updateRemaining());
  }

  void updateRemaining() {
    if (!mounted) return;
    setState(() {
      remaining = widget.state.nextRewardAt.difference(DateTime.now());
      if (remaining.isNegative) remaining = Duration.zero;
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = remaining == Duration.zero;
    final hours = remaining.inHours.toString().padLeft(2, '0');
    final minutes = (remaining.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (remaining.inSeconds % 60).toString().padLeft(2, '0');
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 30),
      children: [
        const Text('المحفظة',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 5),
        const Text('اجمع مكافأتك اليومية في كل 24 ساعة',
            style: TextStyle(color: muted)),
        const SizedBox(height: 28),
        Center(
          child: Container(
            width: 252,
            height: 252,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF0D302A),
              border: Border.all(color: gold, width: 1),
              boxShadow: [
                BoxShadow(color: gold.withValues(alpha: .14), blurRadius: 24)
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.public, size: 98, color: Color(0xFF5BA58E)),
                Container(
                  width: 192,
                  height: 192,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: gold.withValues(alpha: .65), width: 1),
                  ),
                ),
                Positioned(
                  top: 24,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF9BC7A5),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.greenAccent.withValues(alpha: .5),
                            blurRadius: 12)
                      ],
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_awesome, color: gold, size: 20),
                    const SizedBox(height: 7),
                    Text(ready ? 'جاهز للاستلام' : '$hours:$minutes:$seconds',
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold)),
                    Text('+${widget.state.dailyReward} عملة',
                        style: const TextStyle(color: gold)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Center(child: CoinPill(coins: widget.state.coins, large: true)),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: ready
              ? () async {
                  await widget.state.collectReward();
                  updateRemaining();
                  if (context.mounted) {
                    showMessage(
                        context, 'تم استلام ${widget.state.dailyReward} عملة.');
                  }
                }
              : null,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            backgroundColor: gold,
            foregroundColor: ink,
          ),
          child: const Text('استلام المكافأة'),
        ),
        const SizedBox(height: 18),
        const Text(
          'العداد محلي على هذا الجهاز. المزامنة الآمنة بين الأجهزة تحتاج إلى حساب وخادم.',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted, fontSize: 11),
        ),
      ],
    );
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.state});
  final AppState state;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('حسابي',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        Card(
          color: panel,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                UserAvatar(
                    path: state.avatarPath, name: state.displayName, size: 84),
                const SizedBox(height: 12),
                Text(state.displayName,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(state.contact, style: const TextStyle(color: muted)),
                const Divider(height: 26),
                _ProfileRow(label: 'تاريخ الميلاد', value: state.birthDate),
                _ProfileRow(label: 'البلد', value: state.country),
                _ProfileRow(label: 'المحافظة', value: state.province),
                _ProfileRow(label: 'رصيد العملات', value: '${state.coins}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () => showEditProfile(context, state),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('تعديل المعلومات'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            await state.signOut();
          },
          icon: const Icon(Icons.logout),
          label: const Text('تسجيل الخروج'),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: coral.withValues(alpha: .5)),
            color: coral.withValues(alpha: .06),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('منطقة الخطر',
                  style: TextStyle(color: coral, fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              const Text('حذف الحساب نهائي ولا يمكن التراجع عنه.',
                  style: TextStyle(color: muted, fontSize: 12)),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: () => confirmDelete(context, state),
                icon: const Icon(Icons.delete_forever_outlined, color: coral),
                label: const Text('حذف الحساب نهائيًا',
                    style: TextStyle(color: coral)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'معلومات الحساب محفوظة محليًا على الجهاز. لا تحفظ كلمة المرور في هذا النموذج.',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted, fontSize: 11),
        ),
      ],
    );
  }
}

Future<void> showEditProfile(BuildContext context, AppState state) async {
  final name = TextEditingController(text: state.displayName);
  final province = TextEditingController(text: state.province);
  String dob = state.birthDate;
  String country = state.country.isEmpty ? 'العراق' : state.country;
  String? avatarPath = state.avatarPath;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: panel,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setModalState) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 24, 20, MediaQuery.of(context).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () async {
                final file =
                    await ImagePicker().pickImage(source: ImageSource.gallery);
                if (file != null) setModalState(() => avatarPath = file.path);
              },
              child: UserAvatar(path: avatarPath, name: name.text, size: 70),
            ),
            const SizedBox(height: 12),
            TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'الاسم')),
            const SizedBox(height: 10),
            TextField(
                controller: province,
                decoration: const InputDecoration(labelText: 'المحافظة')),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: country,
              decoration: const InputDecoration(labelText: 'البلد'),
              items: const ['العراق', 'السعودية', 'الأردن', 'الكويت', 'مصر']
                  .map((item) =>
                      DropdownMenuItem(value: item, child: Text(item)))
                  .toList(),
              onChanged: (value) => country = value ?? country,
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () async {
                final selected = await showDatePicker(
                  context: context,
                  initialDate: DateTime.tryParse(dob.replaceAll('/', '-')) ??
                      DateTime(2000),
                  firstDate: DateTime(1920),
                  lastDate: DateTime.now(),
                );
                if (selected != null) {
                  setModalState(() => dob =
                      '${selected.year}/${selected.month}/${selected.day}');
                }
              },
              child: Text(dob.isEmpty ? 'تاريخ الميلاد' : dob),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                await state.updateProfile(
                  name: name.text.trim(),
                  dob: dob,
                  countryValue: country,
                  provinceValue: province.text.trim(),
                  imagePath: avatarPath,
                );
                if (context.mounted) Navigator.pop(sheetContext);
              },
              child: const Text('حفظ المعلومات'),
            ),
          ],
        ),
      ),
    ),
  );
  name.dispose();
  province.dispose();
}

Future<void> confirmDelete(BuildContext context, AppState state) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('حذف الحساب نهائيًا؟'),
      content: const Text(
          'هل أنت متأكد أنك تريد حذف حسابك نهائيًا؟ سيتم حذف البيانات المحفوظة على هذا الجهاز.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء')),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(backgroundColor: coral),
          child: const Text('حذف نهائي'),
        ),
      ],
    ),
  );
  if (confirmed == true) await state.deleteAccount();
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(color: muted))),
            Text(value.isEmpty ? '—' : value),
          ],
        ),
      );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({super.key, required this.title, this.action});
  final String title;
  final String? action;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold))),
          if (action != null)
            Text(action!, style: const TextStyle(color: gold, fontSize: 12)),
        ],
      );
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard(
      {required this.icon,
      required this.title,
      required this.color,
      required this.onTap});
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(17),
          child: Column(
            children: [
              Container(
                width: 57,
                height: 57,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: .2),
                    border: Border.all(color: color)),
                child: Icon(icon, color: color),
              ),
              const SizedBox(height: 7),
              Text(title, style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
      );
}

class _StoreCard extends StatelessWidget {
  const _StoreCard({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Container(
        width: (MediaQuery.sizeOf(context).width - 50) / 2,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
            color: panel, borderRadius: BorderRadius.circular(17)),
        child: Row(
          children: [
            Icon(icon, color: gold),
            const SizedBox(width: 9),
            Text(title, style: const TextStyle(fontSize: 13)),
          ],
        ),
      );
}

class CoinPill extends StatelessWidget {
  const CoinPill({super.key, required this.coins, this.large = false});
  final int coins;
  final bool large;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(
            horizontal: large ? 20 : 12, vertical: large ? 12 : 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          color: gold.withValues(alpha: .12),
          border: Border.all(color: gold.withValues(alpha: .55)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.monetization_on, size: large ? 22 : 17, color: gold),
            const SizedBox(width: 6),
            Text('$coins',
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: large ? 19 : 13)),
          ],
        ),
      );
}

class UserAvatar extends StatelessWidget {
  const UserAvatar(
      {super.key, required this.path, required this.name, required this.size});
  final String? path;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final image = path == null ? null : avatarImage(path!);
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: gold.withValues(alpha: .16),
      backgroundImage: image,
      child: image != null
          ? null
          : Text(
              name.isEmpty ? 'و' : String.fromCharCode(name.runes.first),
              style: TextStyle(
                  color: gold,
                  fontSize: size * .4,
                  fontWeight: FontWeight.bold),
            ),
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
              colors: [Color(0xFF64502F), Color(0xFF281D1F)]),
          border: Border.all(color: gold, width: 1),
          boxShadow: [
            BoxShadow(color: gold.withValues(alpha: .15), blurRadius: 20)
          ],
        ),
        child: Icon(Icons.graphic_eq_rounded, size: size * .48, color: gold),
      );
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
