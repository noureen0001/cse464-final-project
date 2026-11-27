import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart' hide FirebaseService;
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'models/models.dart';
import 'providers/providers.dart';
import 'services/firebase_service.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'widgets/app_widgets.dart';

final dateFmt = DateFormat('EEE, d MMM yyyy');
final timeFmt = DateFormat('h:mm a');
bool firebaseConfigured = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
    firebaseConfigured = true;
  } on UnsupportedError {
    firebaseConfigured = false;
  }
  runApp(const EventNestApp());
}

class EventNestApp extends StatelessWidget {
  const EventNestApp({super.key});
  @override
  Widget build(BuildContext context) {
    final service = FirebaseService();
    return MultiProvider(
        providers: [
          Provider.value(value: service),
          ChangeNotifierProvider(create: (_) => AuthProvider(service)),
          ChangeNotifierProvider(create: (_) => EventProvider()),
          ChangeNotifierProvider(create: (_) => RsvpProvider(service)),
          ChangeNotifierProvider(create: (_) => OrganizerProvider(service)),
        ],
        child: MaterialApp(
            title: 'EventNest',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            home:
                firebaseConfigured ? const AuthGate() : const FirebaseSetup()));
  }
}

class FirebaseSetup extends StatelessWidget {
  const FirebaseSetup({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
      body: Center(
          child: Padding(
              padding: EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.event_available, size: 64, color: Color(0xff4054b2)),
                SizedBox(height: 12),
                Text('Welcome to EventNest',
                    style:
                        TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
                SizedBox(height: 10),
                Text(
                    'Firebase setup is required before the app can connect. Run `flutterfire configure` in this project, then launch again.',
                    textAlign: TextAlign.center)
              ]))));
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
      stream: context.read<AuthProvider>().authChanges,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting)
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        return snap.data == null ? const LoginScreen() : const MainScreen();
      });
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController(), password = TextEditingController();
  bool busy = false, register = false;
  final name = TextEditingController(), confirm = TextEditingController();
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    confirm.dispose();
    super.dispose();
  }

  String? required(String? x) =>
      x == null || x.trim().isEmpty ? 'This field is required' : null;
  String? emailRule(String? x) =>
      required(x) ??
      (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(x!)
          ? 'Enter a valid email address'
          : null);
  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      final auth = context.read<AuthProvider>();
      if (register) {
        await auth.register(name.text, email.text, password.text);
      } else {
        await auth.login(email.text, password.text);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message ?? e.code)));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Form(
                  key: form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: BrandMark()),
                      const SizedBox(height: 34),
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.xLarge),
                          border: Border.all(color: AppColors.border),
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0x0A20243A),
                                blurRadius: 28,
                                offset: Offset(0, 12))
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                                register
                                    ? 'Create your account'
                                    : 'Welcome back',
                                style:
                                    Theme.of(context).textTheme.headlineMedium),
                            const SizedBox(height: 7),
                            Text(
                                register
                                    ? 'Join your campus community and find your next event.'
                                    : 'Sign in to discover what’s happening on campus.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(color: AppColors.secondaryText)),
                            const SizedBox(height: 25),
                            if (register) ...[
                              TextFormField(
                                controller: name,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                    labelText: 'Full name',
                                    hintText: 'Your name',
                                    prefixIcon:
                                        Icon(Icons.person_outline_rounded)),
                                validator: required,
                              ),
                              const SizedBox(height: 15),
                            ],
                            TextFormField(
                              controller: email,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              decoration: const InputDecoration(
                                  labelText: 'Email address',
                                  hintText: 'you@example.com',
                                  prefixIcon:
                                      Icon(Icons.alternate_email_rounded)),
                              validator: emailRule,
                            ),
                            const SizedBox(height: 15),
                            TextFormField(
                              controller: password,
                              obscureText: true,
                              textInputAction: register
                                  ? TextInputAction.next
                                  : TextInputAction.done,
                              autofillHints: [
                                register
                                    ? AutofillHints.newPassword
                                    : AutofillHints.password
                              ],
                              decoration: const InputDecoration(
                                  labelText: 'Password',
                                  hintText: 'At least 6 characters',
                                  prefixIcon: Icon(Icons.lock_outline_rounded)),
                              validator: (x) =>
                                  required(x) ??
                                  (x!.length < 6
                                      ? 'Use at least 6 characters'
                                      : null),
                            ),
                            if (register) ...[
                              const SizedBox(height: 15),
                              TextFormField(
                                controller: confirm,
                                obscureText: true,
                                textInputAction: TextInputAction.done,
                                decoration: const InputDecoration(
                                    labelText: 'Confirm password',
                                    hintText: 'Enter your password again',
                                    prefixIcon: Icon(Icons.lock_reset_rounded)),
                                validator: (x) => x != password.text
                                    ? 'Passwords do not match'
                                    : null,
                              ),
                            ],
                            const SizedBox(height: 22),
                            FilledButton.icon(
                              onPressed: busy ? null : submit,
                              icon: busy
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white))
                                  : Icon(register
                                      ? Icons.person_add_alt_1_rounded
                                      : Icons.login_rounded),
                              label: Text(busy
                                  ? (register
                                      ? 'Creating account…'
                                      : 'Signing in…')
                                  : (register ? 'Create account' : 'Sign in')),
                            ),
                            const SizedBox(height: 10),
                            Center(
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                      register
                                          ? 'Already have an account?'
                                          : 'New to EventNest?',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall),
                                  TextButton(
                                    onPressed: busy
                                        ? null
                                        : () => setState(
                                            () => register = !register),
                                    child: Text(register
                                        ? 'Sign in'
                                        : 'Create an account'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text('Made for your campus community',
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: AppColors.mutedText)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int tab = 0;
  final pages = const [
    DiscoverScreen(),
    MyEventsScreen(),
    CreateEventScreen(),
    ProfileScreen()
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
      body: SafeArea(child: IndexedStack(index: tab, children: pages)),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
          child: Container(
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x101C2340),
                    blurRadius: 20,
                    offset: Offset(0, 7))
              ],
            ),
            child: Row(children: [
              Expanded(
                  child: _NavigationItem(
                      icon: Icons.explore_outlined,
                      activeIcon: Icons.explore_rounded,
                      label: 'Discover',
                      selected: tab == 0,
                      onTap: () => setState(() => tab = 0))),
              Expanded(
                  child: _NavigationItem(
                      icon: Icons.event_note_outlined,
                      activeIcon: Icons.event_note_rounded,
                      label: 'My Events',
                      selected: tab == 1,
                      onTap: () => setState(() => tab = 1))),
              Expanded(
                  child: _NavigationItem(
                      icon: Icons.add_rounded,
                      activeIcon: Icons.add_rounded,
                      label: 'Create',
                      selected: tab == 2,
                      prominent: true,
                      onTap: () => setState(() => tab = 2))),
              Expanded(
                  child: _NavigationItem(
                      icon: Icons.person_outline_rounded,
                      activeIcon: Icons.person_rounded,
                      label: 'Profile',
                      selected: tab == 3,
                      onTap: () => setState(() => tab = 3))),
            ]),
          ),
        ),
      ));
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem(
      {required this.icon,
      required this.activeIcon,
      required this.label,
      required this.selected,
      required this.onTap,
      this.prominent = false});
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final bool prominent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primaryDark : AppColors.secondaryText;
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox.expand(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: prominent ? 34 : 42,
              height: prominent ? 30 : 30,
              decoration: BoxDecoration(
                  color: prominent
                      ? AppColors.primary
                      : (selected
                          ? AppColors.primaryLight
                          : Colors.transparent),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(selected ? activeIcon : icon,
                  size: prominent ? 21 : 20,
                  color: prominent ? Colors.white : color),
            ),
            const SizedBox(height: 3),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: 10.5,
                    color: color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
          ]),
        ),
      ),
    );
  }
}

class DiscoverScreen extends StatelessWidget {
  const DiscoverScreen({super.key});
  @override
  Widget build(BuildContext context) => Consumer<EventProvider>(
      builder: (context, p, _) => Scaffold(
              body: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 15),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Discover',
                            style: Theme.of(context).textTheme.headlineMedium),
                        const SizedBox(height: 4),
                        Text('Find your next campus moment.',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: AppColors.secondaryText)),
                      ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                  child: TextField(
                    onChanged: p.setSearch,
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search_rounded),
                      hintText: 'Search events',
                    ),
                  ),
                ),
                SizedBox(
                  height: 43,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    children: [
                      'All',
                      'Tech',
                      'Sports',
                      'Cultural',
                      'Academic',
                      'Social'
                    ].map((category) {
                      final selected = p.category == category;
                      final background = category == 'All'
                          ? AppColors.primaryLight
                          : AppColors.category(category);
                      final ink = category == 'All'
                          ? AppColors.primaryDark
                          : AppColors.categoryInk(category);
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(category),
                          selected: selected,
                          selectedColor: background,
                          backgroundColor: AppColors.surface,
                          side: BorderSide(
                              color: selected ? background : AppColors.border),
                          labelStyle: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(
                                  color:
                                      selected ? ink : AppColors.secondaryText),
                          onSelected: (_) => p.setCategory(category),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 15, 18, 7),
                  child: Row(children: [
                    Expanded(
                        child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                            value: 'Upcoming', label: Text('Upcoming')),
                        ButtonSegment(value: 'Past', label: Text('Past')),
                      ],
                      selected: {p.period},
                      onSelectionChanged: (selection) =>
                          p.setPeriod(selection.first),
                    )),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 2, 18, 7),
                  child: Row(children: [
                    Text('Events',
                        style: Theme.of(context).textTheme.titleMedium),
                    const Spacer(),
                    SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment<bool>(
                            value: false,
                            icon: Icon(Icons.view_agenda_outlined),
                            label: Text('List')),
                        ButtonSegment<bool>(
                            value: true,
                            icon: Icon(Icons.calendar_month_rounded),
                            label: Text('Calendar')),
                      ],
                      selected: {p.agenda},
                      onSelectionChanged: (selection) =>
                          p.setAgenda(selection.first),
                    ),
                  ]),
                ),
                Expanded(
                  child: StreamBuilder<List<EventModel>>(
                    stream: p.discover(context.read<FirebaseService>()),
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return const EmptyState(
                            icon: Icons.cloud_off_outlined,
                            title: 'Events are unavailable',
                            message: 'Check your connection and try again.');
                      }
                      if (!snap.hasData)
                        return const Center(child: CircularProgressIndicator());
                      final events = snap.data!;
                      if (events.isEmpty) {
                        final searching = p.search.isNotEmpty;
                        return EmptyState(
                          icon: searching
                              ? Icons.search_off_rounded
                              : (p.period == 'Past'
                                  ? Icons.history_rounded
                                  : Icons.event_busy_outlined),
                          title: searching
                              ? 'No matching events'
                              : (p.period == 'Past'
                                  ? 'No past events yet'
                                  : 'Nothing on the calendar yet'),
                          message: searching
                              ? 'Try a different event title or category.'
                              : (p.period == 'Past'
                                  ? 'Past events will appear here.'
                                  : 'Check back soon for campus events.'),
                        );
                      }
                      if (!p.agenda) {
                        return ListView.builder(
                          padding: const EdgeInsets.only(top: 4, bottom: 18),
                          itemCount: events.length,
                          itemBuilder: (_, i) => EventCard(
                              event: events[i],
                              onTap: () => openDetails(context, events[i])),
                        );
                      }
                      final groups = <String, List<EventModel>>{};
                      for (final event in events) {
                        groups
                            .putIfAbsent(
                                dateFmt.format(event.startAt), () => [])
                            .add(event);
                      }
                      return ListView(
                        padding: const EdgeInsets.only(top: 3, bottom: 18),
                        children: groups.entries
                            .expand((group) => [
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        20, 17, 20, 4),
                                    child: Row(children: [
                                      const Icon(Icons.calendar_today_rounded,
                                          size: 16, color: AppColors.primary),
                                      const SizedBox(width: 9),
                                      Text(group.key,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall
                                              ?.copyWith(
                                                  color:
                                                      AppColors.primaryDark)),
                                    ]),
                                  ),
                                  ...group.value.map((event) => EventCard(
                                      event: event,
                                      onTap: () =>
                                          openDetails(context, event))),
                                ])
                            .toList(),
                      );
                    },
                  ),
                ),
              ])));
}

class EventCard extends StatelessWidget {
  const EventCard({super.key, required this.event, required this.onTap});
  final EventModel event;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final seats = (event.capacity - event.goingCount).clamp(0, event.capacity);
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.large),
        child: Padding(
          padding: const EdgeInsets.all(17),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CategoryBadge(category: event.category, compact: true),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                    color: seats > 0
                        ? const Color(0xFFEAF6F0)
                        : const Color(0xFFFFF2E0),
                    borderRadius: BorderRadius.circular(100)),
                child: Text(seats > 0 ? '$seats seats left' : 'Fully booked',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color:
                            seats > 0 ? AppColors.success : AppColors.warning)),
              ),
            ]),
            const SizedBox(height: 13),
            Text(event.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 13),
            Row(children: [
              const Icon(Icons.calendar_today_rounded,
                  size: 16, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(dateFmt.format(event.startAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppColors.text))),
              const SizedBox(width: 10),
              const Icon(Icons.schedule_rounded,
                  size: 16, color: AppColors.secondaryText),
              const SizedBox(width: 6),
              Text(timeFmt.format(event.startAt),
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.secondaryText)),
            ]),
            const SizedBox(height: 9),
            Row(children: [
              const Icon(Icons.place_outlined,
                  size: 17, color: AppColors.secondaryText),
              const SizedBox(width: 7),
              Expanded(
                  child: Text(event.venue,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppColors.secondaryText))),
              const Icon(Icons.arrow_forward_rounded,
                  size: 18, color: AppColors.mutedText),
            ]),
          ]),
        ),
      ),
    );
  }
}

void openDetails(BuildContext context, EventModel event) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => EventDetailsScreen(eventId: event.id)));

class _MyEventCard extends StatelessWidget {
  const _MyEventCard(
      {required this.event,
      required this.state,
      required this.detail,
      required this.onTap});
  final EventModel event;
  final String state;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.large),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                CategoryBadge(category: event.category, compact: true),
                const Spacer(),
                StatusBadge(label: state)
              ]),
              const SizedBox(height: 11),
              Text(event.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 11),
              Row(children: [
                const Icon(Icons.calendar_today_rounded,
                    size: 16, color: AppColors.secondaryText),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(dateFmt.format(event.startAt),
                        style: Theme.of(context).textTheme.bodySmall)),
                const Icon(Icons.place_outlined,
                    size: 16, color: AppColors.secondaryText),
                const SizedBox(width: 6),
                Flexible(
                    child: Text(event.venue,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall)),
              ]),
              if (detail.isNotEmpty) ...[
                const SizedBox(height: 9),
                Text(detail,
                    style: Theme.of(context)
                        .textTheme
                        .labelMedium
                        ?.copyWith(color: AppColors.primaryDark)),
              ],
            ]),
          ),
        ),
      );
}

class EventDetailsScreen extends StatelessWidget {
  const EventDetailsScreen({super.key, required this.eventId});
  final String eventId;
  @override
  Widget build(BuildContext context) => StreamBuilder<
          DocumentSnapshot<Map<String, dynamic>>>(
      stream: context
          .read<EventProvider>()
          .event(context.read<FirebaseService>(), eventId),
      builder: (context, snap) {
        if (!snap.hasData)
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        if (!snap.data!.exists)
          return const Scaffold(body: Center(child: Text('Event unavailable')));
        final event = EventModel.fromDoc(snap.data!);
        final user = context.read<AuthProvider>().user!;
        final seats =
            (event.capacity - event.goingCount).clamp(0, event.capacity);
        final progress = event.capacity == 0
            ? 0.0
            : (event.goingCount / event.capacity).clamp(0.0, 1.0);
        final status = event.status == 'cancelled'
            ? 'Cancelled'
            : (event.endAt.isBefore(DateTime.now()) ? 'Ended' : 'Active');
        return Scaffold(
          appBar: AppBar(
            title: const Text('Event details'),
            actions: [
              if (event.organizerId == user.uid)
                IconButton(
                  tooltip: 'Manage event',
                  icon: const Icon(Icons.manage_accounts_rounded),
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => OrganizerScreen(event: event))),
                ),
            ],
          ),
          body: Column(children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 5, 18, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(21),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [Color(0xFFF1F3FF), Color(0xFFE9EDFF)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(AppRadius.xLarge),
                      border: Border.all(color: const Color(0xFFDDE3FF)),
                    ),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            CategoryBadge(category: event.category),
                            const Spacer(),
                            StatusBadge(label: status)
                          ]),
                          const SizedBox(height: 18),
                          Text(event.title,
                              style:
                                  Theme.of(context).textTheme.headlineMedium),
                          const SizedBox(height: 14),
                          Row(children: [
                            const Icon(Icons.calendar_today_rounded,
                                size: 17, color: AppColors.primaryDark),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Text(dateFmt.format(event.startAt),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                            fontWeight: FontWeight.w600))),
                          ]),
                          const SizedBox(height: 8),
                          Row(children: [
                            const Icon(Icons.schedule_rounded,
                                size: 17, color: AppColors.primaryDark),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Text(
                                    '${timeFmt.format(event.startAt)} – ${timeFmt.format(event.endAt)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                            fontWeight: FontWeight.w600))),
                          ]),
                        ]),
                  ),
                  const SizedBox(height: 15),
                  Card(
                      child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Your event',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 17),
                          IconDetail(
                              icon: Icons.place_outlined, label: event.venue),
                          const SizedBox(height: 14),
                          IconDetail(
                              icon: Icons.person_outline_rounded,
                              label: 'Organized by ${event.organizerName}'),
                        ]),
                  )),
                  const SizedBox(height: 15),
                  Card(
                      child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(
                                child: Text('Seat availability',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium)),
                            Text('$seats seats left',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(
                                        color: seats > 0
                                            ? AppColors.success
                                            : AppColors.warning))
                          ]),
                          const SizedBox(height: 15),
                          ClipRRect(
                              borderRadius: BorderRadius.circular(100),
                              child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 8,
                                  backgroundColor: AppColors.secondarySurface)),
                          const SizedBox(height: 18),
                          Row(children: [
                            Expanded(
                                child: _EventMetric(
                                    label: 'Going',
                                    value:
                                        '${event.goingCount} / ${event.capacity}',
                                    color: AppColors.primary)),
                            Expanded(
                                child: _EventMetric(
                                    label: 'Available',
                                    value: '$seats',
                                    color: AppColors.success)),
                            Expanded(
                                child: _EventMetric(
                                    label: 'Waiting',
                                    value: '${event.waitingCount}',
                                    color: AppColors.warning)),
                          ]),
                        ]),
                  )),
                  const SizedBox(height: 15),
                  Card(
                      child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('About this event',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 10),
                          Text(event.description,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: AppColors.secondaryText)),
                        ]),
                  )),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(top: BorderSide(color: AppColors.border))),
                child: _RsvpButton(event: event),
              ),
            ),
          ]),
        );
      });
}

class _EventMetric extends StatelessWidget {
  const _EventMetric(
      {required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: color)),
        const SizedBox(height: 3),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ]);
}

class _RsvpButton extends StatelessWidget {
  const _RsvpButton({required this.event});
  final EventModel event;
  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().user!.uid;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: context
            .read<FirebaseService>()
            .events
            .doc(event.id)
            .collection('attendees')
            .doc(uid)
            .snapshots(),
        builder: (context, snap) {
          if (!snap.hasData)
            return const Center(child: CircularProgressIndicator());
          final attendee = snap.data!;
          final state = attendee.data()?['state'];
          final ended = event.endAt.isBefore(DateTime.now());
          final label = event.status == 'cancelled'
              ? 'Cancelled'
              : ended
                  ? 'Event Ended'
                  : state == 'going'
                      ? 'Leave Event'
                      : state == 'waiting'
                          ? 'Leave Waiting List'
                          : event.goingCount < event.capacity
                              ? 'Join'
                              : 'Join Waiting List';
          final buttonIcon = event.status == 'cancelled'
              ? Icons.event_busy_rounded
              : ended
                  ? Icons.event_available_rounded
                  : state == 'going'
                      ? Icons.event_busy_outlined
                      : state == 'waiting'
                          ? Icons.remove_circle_outline_rounded
                          : event.goingCount < event.capacity
                              ? Icons.check_circle_outline_rounded
                              : Icons.hourglass_bottom_rounded;
          return SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: state != null
                  ? FilledButton.styleFrom(
                      backgroundColor: AppColors.secondarySurface,
                      foregroundColor: AppColors.text)
                  : null,
              onPressed: ended || event.status == 'cancelled'
                  ? null
                  : () async {
                      try {
                        final rsvp = context.read<RsvpProvider>();
                        final auth = context.read<AuthProvider>();
                        final service = context.read<FirebaseService>();
                        if (state != null) {
                          await rsvp.leave(event, uid);
                        } else {
                          if (await rsvp.overlaps(
                                  uid, event.startAt, event.endAt, event.id) &&
                              context.mounted) {
                            final ok = await showDialog<bool>(
                                context: context,
                                builder: (c) => AlertDialog(
                                        title: const Text('Schedule overlap'),
                                        content: const Text(
                                            'You are already going to an event during this time. Join anyway?'),
                                        actions: [
                                          TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(c, false),
                                              child: const Text('Cancel')),
                                          FilledButton(
                                              onPressed: () =>
                                                  Navigator.pop(c, true),
                                              child: const Text('Continue'))
                                        ]));
                            if (ok != true) return;
                          }
                          if (!context.mounted) return;
                          final profile = await service.me(uid).get();
                          final result = await rsvp.join(
                              event,
                              uid,
                              profile.data()?['name'] ??
                                  auth.user!.email ??
                                  'Student');
                          if (context.mounted)
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(result == 'going'
                                    ? 'You joined the event.'
                                    : 'Event full. You joined the waiting list.')));
                          return;
                        }
                        if (context.mounted)
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Your RSVP was removed.')));
                      } catch (e) {
                        if (context.mounted)
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(e
                                  .toString()
                                  .replaceFirst('Exception: ', ''))));
                      }
                    },
              icon: Icon(buttonIcon),
              label: Text(label),
            ),
          );
        });
  }
}

class MyEventsScreen extends StatelessWidget {
  const MyEventsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().user!.uid;
    return DefaultTabController(
        length: 2,
        child: Scaffold(
            appBar: AppBar(
                title: const Text('My Events'),
                bottom: const TabBar(tabs: [
                  Tab(text: 'Going / Waiting'),
                  Tab(text: 'Organizing')
                ])),
            body: TabBarView(children: [
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: context.read<RsvpProvider>().mine(uid),
                  builder: (context, s) {
                    if (!s.hasData)
                      return const Center(child: CircularProgressIndicator());
                    final docs = s.data!.docs
                        .where((d) => d.data()['state'] != 'organizing')
                        .toList();
                    if (docs.isEmpty)
                      return const EmptyState(
                          icon: Icons.event_available_rounded,
                          title: 'Your plans start here',
                          message:
                              'Join an event and it will appear in this list.');
                    return ListView(
                        padding: const EdgeInsets.fromLTRB(0, 10, 0, 18),
                        children: docs.map((d) {
                          final service = context.read<FirebaseService>();
                          return StreamBuilder<
                              DocumentSnapshot<Map<String, dynamic>>>(
                            stream: service.events.doc(d.id).snapshots(),
                            builder: (context, e) {
                              if (!e.hasData || !e.data!.exists)
                                return const SizedBox.shrink();
                              final event = EventModel.fromDoc(e.data!);
                              return StreamBuilder<
                                  DocumentSnapshot<Map<String, dynamic>>>(
                                stream: service.events
                                    .doc(d.id)
                                    .collection('attendees')
                                    .doc(uid)
                                    .snapshots(),
                                builder: (context, attendee) {
                                  final state = d.data()['state'];
                                  final pos =
                                      attendee.data?.data()?['waitPosition'];
                                  return _MyEventCard(
                                    event: event,
                                    state: state == 'waiting'
                                        ? 'Waiting'
                                        : 'Going',
                                    detail: state == 'waiting'
                                        ? 'Waiting position #${pos ?? '…'}'
                                        : 'You’re on the attendee list',
                                    onTap: () => openDetails(context, event),
                                  );
                                },
                              );
                            },
                          );
                        }).toList());
                  }),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: context.read<OrganizerProvider>().organizing(uid),
                  builder: (context, s) {
                    if (!s.hasData)
                      return const Center(child: CircularProgressIndicator());
                    final docs = s.data!.docs;
                    if (docs.isEmpty)
                      return const EmptyState(
                          icon: Icons.event_note_rounded,
                          title: 'No events to manage',
                          message: 'Events you create will appear here.');
                    return ListView(
                        padding: const EdgeInsets.fromLTRB(0, 10, 0, 18),
                        children: docs.map((d) {
                          final e = EventModel.fromDoc(d);
                          return _MyEventCard(
                              event: e,
                              state: e.status == 'cancelled'
                                  ? 'Cancelled'
                                  : 'Active',
                              detail:
                                  '${e.goingCount} of ${e.capacity} seats filled',
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          OrganizerScreen(event: e))));
                        }).toList());
                  })
            ])));
  }
}

class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key});
  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController(),
      desc = TextEditingController(),
      venue = TextEditingController(),
      capacity = TextEditingController();
  String category = 'Tech';
  DateTime? start, end;
  bool busy = false;
  Future<DateTime?> pick(DateTime? current) async {
    final now = DateTime.now();
    final d = await showDatePicker(
        context: context,
        initialDate: current ?? now.add(const Duration(days: 1)),
        firstDate: now,
        lastDate: now.add(const Duration(days: 730)));
    if (d == null || !mounted) return null;
    final t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(
            current ?? now.add(const Duration(hours: 1))));
    if (!mounted || t == null) return null;
    return DateTime(d.year, d.month, d.day, t.hour, t.minute);
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    if (start == null || end == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Choose a start and end date/time.')));
      return;
    }
    if (!start!.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Start time must be in the future.')));
      return;
    }
    if (!end!.isAfter(start!)) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('End time must be after start time.')));
      return;
    }
    setState(() => busy = true);
    final auth = context.read<AuthProvider>();
    final service = context.read<FirebaseService>();
    final organizer = context.read<OrganizerProvider>();
    try {
      final uid = auth.user!.uid;
      final profile = await service.me(uid).get();
      await organizer.create({
        'title': title.text.trim(),
        'titleLower': title.text.trim().toLowerCase(),
        'description': desc.text.trim(),
        'venue': venue.text.trim(),
        'category': category,
        'startAt': Timestamp.fromDate(start!),
        'endAt': Timestamp.fromDate(end!),
        'capacity': int.parse(capacity.text),
        'organizerName': profile.data()?['name'] ?? auth.user!.email
      }, uid);
      if (mounted) {
        form.currentState!.reset();
        title.clear();
        desc.clear();
        venue.clear();
        capacity.clear();
        setState(() => start = null);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Event created.')));
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Create event')),
        body: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
            children: [
              Text('Bring people together',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 5),
              Text('Add the details and make it easy for your campus to join.',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: AppColors.secondaryText)),
              const SizedBox(height: 22),
              Card(
                  child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionLabel('Basic information'),
                      const SizedBox(height: 15),
                      TextFormField(
                          controller: title,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                              labelText: 'Event title',
                              hintText: 'e.g. Campus tech meetup',
                              prefixIcon: Icon(Icons.title_rounded)),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Required'
                              : null),
                      const SizedBox(height: 13),
                      TextFormField(
                          controller: desc,
                          minLines: 3,
                          maxLines: 5,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                              labelText: 'Description',
                              hintText: 'What should attendees know?',
                              alignLabelWithHint: true,
                              prefixIcon: Icon(Icons.notes_rounded)),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Required'
                              : null),
                      const SizedBox(height: 13),
                      DropdownButtonFormField<String>(
                        initialValue: category,
                        decoration: const InputDecoration(
                            labelText: 'Category',
                            prefixIcon: Icon(Icons.category_outlined)),
                        items: [
                          'Tech',
                          'Sports',
                          'Cultural',
                          'Academic',
                          'Social'
                        ]
                            .map((x) =>
                                DropdownMenuItem(value: x, child: Text(x)))
                            .toList(),
                        onChanged: (v) => setState(() => category = v!),
                      ),
                      const SizedBox(height: 13),
                      TextFormField(
                          controller: venue,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                              labelText: 'Venue',
                              hintText: 'Building, room, or outdoor space',
                              prefixIcon: Icon(Icons.place_outlined)),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Required'
                              : null),
                    ]),
              )),
              const SizedBox(height: 10),
              Card(
                  child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionLabel('Schedule'),
                      const SizedBox(height: 5),
                      Text('Choose when your event starts and ends.',
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 13),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final d = await pick(start);
                          if (d != null) setState(() => start = d);
                        },
                        icon: const Icon(Icons.calendar_today_rounded),
                        label: Text(start == null
                            ? 'Choose start date & time'
                            : '${dateFmt.format(start!)} · ${timeFmt.format(start!)}'),
                      ),
                      const SizedBox(height: 9),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final d = await pick(end ?? start);
                          if (d != null) setState(() => end = d);
                        },
                        icon: const Icon(Icons.event_available_rounded),
                        label: Text(end == null
                            ? 'Choose end date & time'
                            : '${dateFmt.format(end!)} · ${timeFmt.format(end!)}'),
                      ),
                    ]),
              )),
              const SizedBox(height: 10),
              Card(
                  child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionLabel('Capacity'),
                      const SizedBox(height: 5),
                      Text('Set the number of attendees who can join.',
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 13),
                      TextFormField(
                        controller: capacity,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Seat capacity',
                            hintText: 'Maximum 200',
                            prefixIcon: Icon(Icons.people_outline_rounded),
                            suffixText: 'seats'),
                        validator: (v) {
                          final value = int.tryParse(v ?? '');
                          if (value == null || value <= 0)
                            return 'Enter a number greater than zero';
                          return value > 200 ? 'Maximum capacity is 200' : null;
                        },
                      ),
                    ]),
              )),
              const SizedBox(height: 12),
              FilledButton.icon(
                  onPressed: busy ? null : save,
                  icon: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.add_circle_outline_rounded),
                  label: Text(busy ? 'Creating event…' : 'Create event')),
            ],
          ),
        ),
      );
}

class OrganizerScreen extends StatelessWidget {
  const OrganizerScreen({super.key, required this.event});
  final EventModel event;
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Manage event'), actions: [
        IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit event',
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => EditEventScreen(event: event)))),
        if (event.status == 'active')
          IconButton(
              icon: const Icon(Icons.cancel_outlined),
              tooltip: 'Cancel event',
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                          title: const Text('Cancel this event?'),
                          content: const Text(
                              'The event will remain visible to attendees as cancelled.'),
                          actions: [
                            TextButton(
                                onPressed: () =>
                                    Navigator.pop(dialogContext, false),
                                child: const Text('Keep event')),
                            FilledButton(
                                onPressed: () =>
                                    Navigator.pop(dialogContext, true),
                                child: const Text('Cancel event')),
                          ],
                        ));
                if (confirmed != true || !context.mounted) return;
                try {
                  await context.read<OrganizerProvider>().cancel(event);
                  if (context.mounted) Navigator.pop(context);
                } catch (e) {
                  if (context.mounted)
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(e.toString())));
                }
              })
      ]),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: context
            .read<EventProvider>()
            .event(context.read<FirebaseService>(), event.id),
        builder: (context, eventSnapshot) {
          final current = eventSnapshot.hasData && eventSnapshot.data!.exists
              ? EventModel.fromDoc(eventSnapshot.data!)
              : event;
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: context.read<OrganizerProvider>().attendees(event.id),
            builder: (context, snapshot) {
              if (!snapshot.hasData)
                return const Center(child: CircularProgressIndicator());
              final attendees = snapshot.data!.docs;
              final going =
                  attendees.where((d) => d.data()['state'] == 'going').toList();
              final waiting = attendees
                  .where((d) => d.data()['state'] == 'waiting')
                  .toList()
                ..sort((a, b) => ((a.data()['waitPosition'] as num?) ?? 0)
                    .compareTo((b.data()['waitPosition'] as num?) ?? 0));
              final checkedIn =
                  going.where((d) => d.data()['checkedIn'] == true).length;
              final width = MediaQuery.sizeOf(context).width;
              final statWidth = (width - 52) / 2;
              return ListView(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
                children: [
                  Card(
                      child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            CategoryBadge(
                                category: current.category, compact: true),
                            const Spacer(),
                            StatusBadge(
                                label: current.status == 'cancelled'
                                    ? 'Cancelled'
                                    : 'Active')
                          ]),
                          const SizedBox(height: 13),
                          Text(current.title,
                              style: Theme.of(context).textTheme.headlineSmall),
                          const SizedBox(height: 12),
                          IconDetail(
                              icon: Icons.calendar_today_rounded,
                              label:
                                  '${dateFmt.format(current.startAt)} · ${timeFmt.format(current.startAt)}'),
                          const SizedBox(height: 9),
                          IconDetail(
                              icon: Icons.place_outlined, label: current.venue),
                        ]),
                  )),
                  const Padding(
                      padding: EdgeInsets.fromLTRB(3, 18, 3, 10),
                      child: SectionLabel('Event overview')),
                  Wrap(spacing: 10, runSpacing: 10, children: [
                    SizedBox(
                        width: statWidth,
                        child: _OrganizerStat(
                            icon: Icons.people_alt_outlined,
                            label: 'Going',
                            value: '${going.length}',
                            color: AppColors.primary)),
                    SizedBox(
                        width: statWidth,
                        child: _OrganizerStat(
                            icon: Icons.event_seat_outlined,
                            label: 'Capacity',
                            value: '${current.capacity}',
                            color: AppColors.information)),
                    SizedBox(
                        width: statWidth,
                        child: _OrganizerStat(
                            icon: Icons.hourglass_bottom_rounded,
                            label: 'Waiting',
                            value: '${waiting.length}',
                            color: AppColors.warning)),
                    SizedBox(
                        width: statWidth,
                        child: _OrganizerStat(
                            icon: Icons.how_to_reg_rounded,
                            label: 'Checked in',
                            value: '$checkedIn / ${going.length}',
                            color: AppColors.success)),
                  ]),
                  const Padding(
                      padding: EdgeInsets.fromLTRB(3, 23, 3, 7),
                      child: SectionLabel('Attendees')),
                  if (going.isEmpty)
                    const _OrganizerEmptyRow(message: 'No attendees yet.')
                  else
                    ...going.map((doc) {
                      final attendee = AttendeeModel.fromDoc(doc);
                      final initial = attendee.name.trim().isEmpty
                          ? '?'
                          : attendee.name.trim()[0].toUpperCase();
                      return Card(
                          child: CheckboxListTile(
                        value: attendee.checkedIn,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 4),
                        controlAffinity: ListTileControlAffinity.trailing,
                        secondary: CircleAvatar(
                            backgroundColor: AppColors.primaryLight,
                            child: Text(initial,
                                style: const TextStyle(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.w700))),
                        title: Text(attendee.name,
                            style: Theme.of(context).textTheme.titleSmall),
                        subtitle: Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: StatusBadge(
                                label: attendee.checkedIn
                                    ? 'Checked in'
                                    : 'Going')),
                        onChanged: (value) async {
                          try {
                            await context
                                .read<OrganizerProvider>()
                                .checkIn(event.id, attendee.id, value ?? false);
                          } catch (e) {
                            if (context.mounted)
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.toString())));
                          }
                        },
                      ));
                    }),
                  const Padding(
                      padding: EdgeInsets.fromLTRB(3, 18, 3, 7),
                      child: SectionLabel('Waiting list')),
                  if (waiting.isEmpty)
                    const _OrganizerEmptyRow(
                        message: 'No one is waiting for a seat.')
                  else
                    ...waiting.map((doc) {
                      final attendee = AttendeeModel.fromDoc(doc);
                      final initial = attendee.name.trim().isEmpty
                          ? '?'
                          : attendee.name.trim()[0].toUpperCase();
                      return Card(
                          child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 15, vertical: 4),
                        leading: CircleAvatar(
                            backgroundColor: const Color(0xFFFFF2D8),
                            child: Text('${attendee.waitPosition}',
                                style: const TextStyle(
                                    color: Color(0xFFAB7418),
                                    fontWeight: FontWeight.w700))),
                        title: Text(attendee.name,
                            style: Theme.of(context).textTheme.titleSmall),
                        subtitle: Text(
                            'Waiting position #${attendee.waitPosition}',
                            style: Theme.of(context).textTheme.bodySmall),
                        trailing: Text(initial,
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(color: AppColors.mutedText)),
                      ));
                    }),
                ],
              );
            },
          );
        },
      ));
}

class _OrganizerStat extends StatelessWidget {
  const _OrganizerStat(
      {required this.icon,
      required this.label,
      required this.value,
      required this.color});
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  @override
  Widget build(BuildContext context) => Card(
          child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(height: 11),
          Text(value,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(color: AppColors.text)),
          const SizedBox(height: 2),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ]),
      ));
}

class _OrganizerEmptyRow extends StatelessWidget {
  const _OrganizerEmptyRow({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(3, 7, 3, 10),
      child: Text(message,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: AppColors.secondaryText)));
}

class EditEventScreen extends StatefulWidget {
  const EditEventScreen({super.key, required this.event});
  final EventModel event;
  @override
  State<EditEventScreen> createState() => _EditEventScreenState();
}

class _EditEventScreenState extends State<EditEventScreen> {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.event.title),
      desc = TextEditingController(text: widget.event.description),
      venue = TextEditingController(text: widget.event.venue),
      capacity = TextEditingController(text: '${widget.event.capacity}');
  late String category = widget.event.category;
  late DateTime start = widget.event.startAt, end = widget.event.endAt;
  bool busy = false;
  Future<DateTime?> choose(DateTime current) async {
    final d = await showDatePicker(
        context: context,
        initialDate: current,
        firstDate: DateTime(2000),
        lastDate: DateTime.now().add(const Duration(days: 730)));
    if (d == null || !mounted) return null;
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(current));
    if (!mounted || t == null) return null;
    return DateTime(d.year, d.month, d.day, t.hour, t.minute);
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    if (!end.isAfter(start)) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('End time must be after start time.')));
      return;
    }
    setState(() => busy = true);
    try {
      await context
          .read<OrganizerProvider>()
          .edit(widget.event, context.read<AuthProvider>().user!.uid, {
        'title': title.text.trim(),
        'description': desc.text.trim(),
        'venue': venue.text.trim(),
        'category': category,
        'startAt': Timestamp.fromDate(start),
        'endAt': Timestamp.fromDate(end),
        'capacity': int.parse(capacity.text)
      });
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Event updated.')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', ''))));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Edit event')),
      body: Form(
          key: form,
          child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
              children: [
                Text('Update event details',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 5),
                Text('Keep the event information up to date for attendees.',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: AppColors.secondaryText)),
                const SizedBox(height: 22),
                Card(
                    child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionLabel('Basic information'),
                        const SizedBox(height: 15),
                        TextFormField(
                            controller: title,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                                labelText: 'Event title',
                                prefixIcon: Icon(Icons.title_rounded)),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Required'
                                : null),
                        const SizedBox(height: 13),
                        TextFormField(
                            controller: desc,
                            minLines: 3,
                            maxLines: 5,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                                labelText: 'Description',
                                alignLabelWithHint: true,
                                prefixIcon: Icon(Icons.notes_rounded)),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Required'
                                : null),
                        const SizedBox(height: 13),
                        DropdownButtonFormField<String>(
                            initialValue: category,
                            decoration: const InputDecoration(
                                labelText: 'Category',
                                prefixIcon: Icon(Icons.category_outlined)),
                            items: [
                              'Tech',
                              'Sports',
                              'Cultural',
                              'Academic',
                              'Social'
                            ]
                                .map((x) =>
                                    DropdownMenuItem(value: x, child: Text(x)))
                                .toList(),
                            onChanged: (v) => setState(() => category = v!)),
                        const SizedBox(height: 13),
                        TextFormField(
                            controller: venue,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                                labelText: 'Venue',
                                prefixIcon: Icon(Icons.place_outlined)),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Required'
                                : null),
                      ]),
                )),
                const SizedBox(height: 10),
                Card(
                    child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionLabel('Schedule'),
                        const SizedBox(height: 13),
                        OutlinedButton.icon(
                            onPressed: () async {
                              final d = await choose(start);
                              if (d != null) setState(() => start = d);
                            },
                            icon: const Icon(Icons.calendar_today_rounded),
                            label: Text(
                                '${dateFmt.format(start)} · ${timeFmt.format(start)}')),
                        const SizedBox(height: 9),
                        OutlinedButton.icon(
                            onPressed: () async {
                              final d = await choose(end);
                              if (d != null) setState(() => end = d);
                            },
                            icon: const Icon(Icons.event_available_rounded),
                            label: Text(
                                '${dateFmt.format(end)} · ${timeFmt.format(end)}')),
                      ]),
                )),
                const SizedBox(height: 10),
                Card(
                    child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionLabel('Capacity'),
                        const SizedBox(height: 13),
                        TextFormField(
                            controller: capacity,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Seat capacity',
                                hintText: 'Maximum 200',
                                prefixIcon: Icon(Icons.people_outline_rounded),
                                suffixText: 'seats'),
                            validator: (v) {
                              final value = int.tryParse(v ?? '');
                              if (value == null || value <= 0)
                                return 'Enter a number greater than zero';
                              return value > 200
                                  ? 'Maximum capacity is 200'
                                  : null;
                            }),
                      ]),
                )),
                const SizedBox(height: 14),
                FilledButton.icon(
                    onPressed: busy ? null : save,
                    icon: busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.check_rounded),
                    label: Text(busy ? 'Saving changes…' : 'Save changes')),
              ])));
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: auth.profile,
            builder: (context, s) {
              final d = s.data?.data() ?? {};
              final name = (d['name'] ?? 'Student').toString();
              final initial =
                  name.trim().isEmpty ? 'S' : name.trim()[0].toUpperCase();
              return ListView(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
                children: [
                  Text('Your profile',
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 5),
                  Text('Your EventNest account and attendance.',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: AppColors.secondaryText)),
                  const SizedBox(height: 20),
                  Card(
                      child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                    child: Column(children: [
                      CircleAvatar(
                          radius: 38,
                          backgroundColor: AppColors.primaryLight,
                          child: Text(initial,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(color: AppColors.primaryDark))),
                      const SizedBox(height: 14),
                      Text(name,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 5),
                      Text(d['email'] ?? auth.user?.email ?? '',
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: AppColors.secondaryText)),
                    ]),
                  )),
                  const SizedBox(height: 10),
                  Card(
                      child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(children: [
                      Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                              color: const Color(0xFFE4F5EC),
                              borderRadius: BorderRadius.circular(15)),
                          child: const Icon(Icons.verified_outlined,
                              color: AppColors.success)),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text('Events attended',
                                style: Theme.of(context).textTheme.titleSmall),
                            const SizedBox(height: 3),
                            Text('Completed check-ins',
                                style: Theme.of(context).textTheme.bodySmall)
                          ])),
                      Text('${d['attendedCount'] ?? 0}',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(color: AppColors.success)),
                    ]),
                  )),
                  const SizedBox(height: 25),
                  Text('ACCOUNT',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: AppColors.mutedText, letterSpacing: 1.1)),
                  const SizedBox(height: 9),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: Color(0xFFF2CDD1))),
                    onPressed: () => auth.logout(),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Log out'),
                  ),
                ],
              );
            }));
  }
}
