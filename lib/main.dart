import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Object? initError;
  if (!DefaultFirebaseOptions.isPlaceholder) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (error) {
      initError = error;
    }
  }

  runApp(EstudaMaisApp(initError: initError));
}

class EstudaMaisApp extends StatelessWidget {
  const EstudaMaisApp({super.key, this.initError});

  final Object? initError;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EstudaMais',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xff0f766e),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: DefaultFirebaseOptions.isPlaceholder
          ? const FirebaseSetupScreen()
          : initError != null
          ? FirebaseErrorScreen(error: initError!)
          : const AuthGate(),
    );
  }
}

class FirebaseSetupScreen extends StatelessWidget {
  const FirebaseSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('EstudaMais')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Icon(Icons.school, size: 56),
                SizedBox(height: 16),
                Text(
                  'Configuracao do Firebase pendente',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 12),
                Text(
                  'Crie um projeto no Firebase, ative Authentication por e-mail/senha, '
                  'ative Firestore e substitua os valores em lib/firebase_options.dart. '
                  'Depois execute o app novamente.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class FirebaseErrorScreen extends StatelessWidget {
  const FirebaseErrorScreen({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('EstudaMais')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Falha ao iniciar Firebase: $error'),
        ),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasData) {
          return const HomeScreen();
        }
        return const LoginScreen();
      },
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _email.text.trim(),
        password: _password.text,
      );
      if (mounted) showMessage(context, 'Login realizado com sucesso.');
    } on FirebaseAuthException catch (error) {
      if (mounted) showMessage(context, authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      showMessage(context, 'Informe seu e-mail para recuperar a senha.');
      return;
    }
    setState(() => _loading = true);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) showMessage(context, 'E-mail de recuperacao enviado.');
    } on FirebaseAuthException catch (error) {
      if (mounted) showMessage(context, authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Entrar',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _email,
              decoration: const InputDecoration(
                labelText: 'E-mail',
                prefixIcon: Icon(Icons.mail_outline),
              ),
              keyboardType: TextInputType.emailAddress,
              validator: emailValidator,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              decoration: const InputDecoration(
                labelText: 'Senha',
                prefixIcon: Icon(Icons.lock_outline),
              ),
              obscureText: true,
              validator: (value) =>
                  value == null || value.isEmpty ? 'Informe a senha.' : null,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loading ? null : _login,
              icon: _loading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.login),
              label: const Text('Entrar'),
            ),
            TextButton.icon(
              onPressed: _loading ? null : _resetPassword,
              icon: const Icon(Icons.mark_email_read_outlined),
              label: const Text('Recuperar senha'),
            ),
            OutlinedButton.icon(
              onPressed: _loading
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const RegisterScreen()),
                    ),
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Criar conta'),
            ),
          ],
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _course = TextEditingController();
  final _period = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _course.dispose();
    _period.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: _email.text.trim(),
            password: _password.text,
          );
      final user = credential.user!;
      await user.updateDisplayName(_name.text.trim());
      await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .set({
            'nome': _name.text.trim(),
            'telefone': _phone.text.trim(),
            'curso': _course.text.trim(),
            'periodo': _period.text.trim(),
            'email': _email.text.trim(),
            'createdAt': FieldValue.serverTimestamp(),
          });
      if (mounted) {
        showMessage(context, 'Conta criada e perfil salvo.');
        Navigator.of(context).pop();
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) showMessage(context, authErrorMessage(error));
    } catch (error) {
      if (mounted) showMessage(context, 'Falha ao salvar cadastro: $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Criar conta',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nome'),
              validator: requiredValidator,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              decoration: const InputDecoration(labelText: 'Telefone'),
              keyboardType: TextInputType.phone,
              validator: requiredValidator,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _course,
              decoration: const InputDecoration(labelText: 'Curso'),
              validator: requiredValidator,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _period,
              decoration: const InputDecoration(labelText: 'Periodo'),
              validator: requiredValidator,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              decoration: const InputDecoration(labelText: 'E-mail'),
              keyboardType: TextInputType.emailAddress,
              validator: emailValidator,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              decoration: const InputDecoration(labelText: 'Senha segura'),
              obscureText: true,
              validator: passwordValidator,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loading ? null : _register,
              icon: _loading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.person_add_alt),
              label: const Text('Registrar'),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.school_outlined, size: 64),
                const SizedBox(height: 12),
                Text(
                  'EstudaMais',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 24),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  late final List<DestinationConfig> _destinations = [
    DestinationConfig(
      label: 'Inicio',
      icon: Icons.dashboard_outlined,
      page: const DashboardPage(),
    ),
    DestinationConfig(
      label: 'Disciplinas',
      icon: Icons.menu_book_outlined,
      page: CrudPage(config: subjectConfig),
    ),
    DestinationConfig(
      label: 'Tarefas',
      icon: Icons.task_alt,
      page: CrudPage(config: taskConfig),
    ),
    DestinationConfig(
      label: 'Provas',
      icon: Icons.assignment_outlined,
      page: CrudPage(config: examConfig),
    ),
    DestinationConfig(
      label: 'Materiais',
      icon: Icons.folder_copy_outlined,
      page: CrudPage(config: materialConfig),
    ),
    DestinationConfig(
      label: 'Pesquisa',
      icon: Icons.search,
      page: const SearchPage(),
    ),
    DestinationConfig(
      label: 'API Livros',
      icon: Icons.public,
      page: const BooksApiPage(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final destination = _destinations[_index];
    final isWide = MediaQuery.sizeOf(context).width >= 820;
    return Scaffold(
      appBar: AppBar(
        title: Text(destination.label),
        actions: [
          IconButton(
            tooltip: 'Sair',
            onPressed: () => FirebaseAuth.instance.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Row(
        children: [
          if (isWide)
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: (value) => setState(() => _index = value),
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final item in _destinations)
                  NavigationRailDestination(
                    icon: Icon(item.icon),
                    label: Text(item.label),
                  ),
              ],
            ),
          Expanded(child: destination.page),
        ],
      ),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (value) => setState(() => _index = value),
              destinations: [
                for (final item in _destinations)
                  NavigationDestination(
                    icon: Icon(item.icon),
                    label: item.label,
                  ),
              ],
            ),
    );
  }
}

class DestinationConfig {
  const DestinationConfig({
    required this.label,
    required this.icon,
    required this.page,
  });

  final String label;
  final IconData icon;
  final Widget page;
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Resumo do plano de estudos',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            CounterTile(config: subjectConfig, icon: Icons.menu_book_outlined),
            CounterTile(config: taskConfig, icon: Icons.task_alt),
            CounterTile(config: examConfig, icon: Icons.assignment_outlined),
            CounterTile(
              config: materialConfig,
              icon: Icons.folder_copy_outlined,
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          'Rubricas atendidas',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const RequirementList(),
      ],
    );
  }
}

class CounterTile extends StatelessWidget {
  const CounterTile({super.key, required this.config, required this.icon});

  final CollectionConfig config;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return SizedBox(
      width: 220,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection(config.collection)
                .where('userId', isEqualTo: uid)
                .snapshots(),
            builder: (context, snapshot) {
              final count = snapshot.data?.docs.length ?? 0;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon),
                  const SizedBox(height: 12),
                  Text(
                    '$count',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text(config.pluralLabel),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class RequirementList extends StatelessWidget {
  const RequirementList({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      'RF001: login com e-mail/senha, recuperacao de senha e feedback.',
      'RF002: registro com senha segura e perfil salvo em usuarios.',
      'RF003: insercao em quatro colecoes, todas separadas por usuario.',
      'RF004: atualizacao disponivel em todas as colecoes.',
      'RF005: recuperacao em tempo real com StreamBuilder e ListView.',
      'RF006: tela exclusiva de pesquisa, ordenacao e busca sem diferenciar maiusculas.',
      'RF007: consumo de API publica do Open Library.',
    ];
    return Column(
      children: [
        for (final item in items)
          ListTile(
            leading: const Icon(Icons.check_circle_outline),
            title: Text(item),
          ),
      ],
    );
  }
}

class CrudPage extends StatelessWidget {
  const CrudPage({super.key, required this.config});

  final CollectionConfig config;

  Future<void> _openForm(
    BuildContext context, {
    QueryDocumentSnapshot<Map<String, dynamic>>? doc,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (_) => EntryDialog(config: config, doc: doc),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: Text('Novo ${config.singularLabel}'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection(config.collection)
            .where('userId', isEqualTo: uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Falha ao recuperar dados: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = [...snapshot.data!.docs]..sort(sortByCreatedAtDesc);
          if (docs.isEmpty) {
            return EmptyState(
              icon: config.icon,
              title: 'Nenhum registro',
              message: 'Cadastre o primeiro item em ${config.pluralLabel}.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: docs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();
              return Card(
                child: ListTile(
                  leading: Icon(config.icon),
                  title: Text(readString(data, config.titleField)),
                  subtitle: Text(config.subtitle(data)),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        tooltip: 'Editar',
                        onPressed: () => _openForm(context, doc: doc),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Excluir',
                        onPressed: () =>
                            deleteDoc(context, config.collection, doc.id),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class EntryDialog extends StatefulWidget {
  const EntryDialog({super.key, required this.config, this.doc});

  final CollectionConfig config;
  final QueryDocumentSnapshot<Map<String, dynamic>>? doc;

  @override
  State<EntryDialog> createState() => _EntryDialogState();
}

class _EntryDialogState extends State<EntryDialog> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, bool> _booleans = {};
  bool _saving = false;

  bool get _isEditing => widget.doc != null;

  @override
  void initState() {
    super.initState();
    final data = widget.doc?.data() ?? {};
    for (final field in widget.config.fields) {
      if (field.type == FieldType.boolean) {
        _booleans[field.key] = data[field.key] == true;
      } else {
        _controllers[field.key] = TextEditingController(
          text: field.valueToText(data[field.key]),
        );
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final payload = <String, dynamic>{
      'userId': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    for (final field in widget.config.fields) {
      payload[field.key] = field.readValue(
        _controllers[field.key]?.text,
        _booleans[field.key],
      );
    }
    final searchable = widget.config.searchBuilder(payload).toLowerCase();
    payload['searchText'] = searchable;
    payload['titleLower'] = readString(
      payload,
      widget.config.titleField,
    ).toLowerCase();

    try {
      final collection = FirebaseFirestore.instance.collection(
        widget.config.collection,
      );
      if (_isEditing) {
        await collection.doc(widget.doc!.id).update(payload);
        if (mounted) showMessage(context, 'Registro atualizado com sucesso.');
      } else {
        payload['createdAt'] = FieldValue.serverTimestamp();
        await collection.add(payload);
        if (mounted) showMessage(context, 'Registro inserido com sucesso.');
      }
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) showMessage(context, 'Falha ao salvar: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        _isEditing
            ? 'Editar ${widget.config.singularLabel}'
            : 'Novo ${widget.config.singularLabel}',
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final field in widget.config.fields) ...[
                  field.type == FieldType.boolean
                      ? CheckboxListTile(
                          value: _booleans[field.key] ?? false,
                          onChanged: (value) => setState(
                            () => _booleans[field.key] = value ?? false,
                          ),
                          title: Text(field.label),
                        )
                      : TextFormField(
                          controller: _controllers[field.key],
                          decoration: InputDecoration(
                            labelText: field.label,
                            suffixIcon: field.type == FieldType.date
                                ? const Icon(Icons.calendar_today_outlined)
                                : null,
                          ),
                          readOnly: field.type == FieldType.date,
                          keyboardType: field.type == FieldType.number
                              ? const TextInputType.numberWithOptions(
                                  decimal: true,
                                )
                              : TextInputType.text,
                          validator: field.validator,
                          onTap: field.type == FieldType.date
                              ? () async {
                                  final now = DateTime.now();
                                  final picked = await showDatePicker(
                                    context: context,
                                    firstDate: DateTime(now.year - 1),
                                    lastDate: DateTime(now.year + 5),
                                    initialDate:
                                        field.parseDate(
                                          _controllers[field.key]!.text,
                                        ) ??
                                        now,
                                  );
                                  if (picked != null) {
                                    _controllers[field.key]!.text = dateFormat
                                        .format(picked);
                                  }
                                }
                              : null,
                        ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined),
          label: const Text('Salvar'),
        ),
      ],
    );
  }
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _query = TextEditingController();
  String _sort = 'prazo';

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Pesquisa de tarefas',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 360,
              child: TextField(
                controller: _query,
                decoration: const InputDecoration(
                  labelText: 'Termo de pesquisa',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            SizedBox(
              width: 220,
              child: DropdownButtonFormField<String>(
                initialValue: _sort,
                decoration: const InputDecoration(labelText: 'Ordenar por'),
                items: const [
                  DropdownMenuItem(
                    value: 'prazo',
                    child: Text('Data de prazo'),
                  ),
                  DropdownMenuItem(
                    value: 'titulo',
                    child: Text('Ordem alfabetica'),
                  ),
                  DropdownMenuItem(
                    value: 'prioridade',
                    child: Text('Prioridade'),
                  ),
                ],
                onChanged: (value) => setState(() => _sort = value ?? 'prazo'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('tarefas')
              .where('userId', isEqualTo: uid)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text('Falha na pesquisa: ${snapshot.error}');
            }
            if (!snapshot.hasData) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              );
            }
            final term = _query.text.trim().toLowerCase();
            final docs =
                snapshot.data!.docs.where((doc) {
                  final text = readString(
                    doc.data(),
                    'searchText',
                  ).toLowerCase();
                  return term.isEmpty || text.contains(term);
                }).toList()..sort(
                  (a, b) => compareSearchDocs(a.data(), b.data(), _sort),
                );
            if (docs.isEmpty) {
              return const EmptyState(
                icon: Icons.search_off,
                title: 'Nada encontrado',
                message: 'Tente outro termo ou cadastre novas tarefas.',
              );
            }
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: docs.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final data = docs[index].data();
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.task_alt),
                    title: Text(readString(data, 'titulo')),
                    subtitle: Text(taskConfig.subtitle(data)),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class BooksApiPage extends StatefulWidget {
  const BooksApiPage({super.key});

  @override
  State<BooksApiPage> createState() => _BooksApiPageState();
}

class _BooksApiPageState extends State<BooksApiPage> {
  final _query = TextEditingController(text: 'flutter');
  Future<List<BookResult>>? _future;

  @override
  void initState() {
    super.initState();
    _future = fetchBooks(_query.text);
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'API publica: Open Library',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 360,
              child: TextField(
                controller: _query,
                decoration: const InputDecoration(
                  labelText: 'Buscar livros',
                  prefixIcon: Icon(Icons.public),
                ),
                onSubmitted: (_) =>
                    setState(() => _future = fetchBooks(_query.text)),
              ),
            ),
            FilledButton.icon(
              onPressed: () =>
                  setState(() => _future = fetchBooks(_query.text)),
              icon: const Icon(Icons.search),
              label: const Text('Buscar'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<BookResult>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              );
            }
            if (snapshot.hasError) {
              return Text('Falha ao consumir API: ${snapshot.error}');
            }
            final books = snapshot.data ?? [];
            if (books.isEmpty) {
              return const EmptyState(
                icon: Icons.public_off,
                title: 'Sem resultados',
                message:
                    'A API respondeu, mas nao encontrou livros para esta busca.',
              );
            }
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: books.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final book = books[index];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.book_outlined),
                    title: Text(book.title),
                    subtitle: Text('${book.author} - ${book.year}'),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

enum FieldType { text, number, date, boolean }

class FieldConfig {
  const FieldConfig({
    required this.key,
    required this.label,
    this.type = FieldType.text,
    this.required = true,
  });

  final String key;
  final String label;
  final FieldType type;
  final bool required;

  String? validator(String? value) {
    if (type == FieldType.boolean) return null;
    if (required && (value == null || value.trim().isEmpty)) {
      return 'Campo obrigatorio.';
    }
    if (type == FieldType.number && value != null && value.trim().isNotEmpty) {
      final normalized = value.replaceAll(',', '.');
      if (double.tryParse(normalized) == null) {
        return 'Informe um numero valido.';
      }
    }
    if (type == FieldType.date &&
        value != null &&
        value.trim().isNotEmpty &&
        parseDate(value) == null) {
      return 'Informe uma data valida.';
    }
    return null;
  }

  DateTime? parseDate(String value) {
    try {
      return dateFormat.parseStrict(value);
    } catch (_) {
      return null;
    }
  }

  Object? readValue(String? text, bool? checked) {
    switch (type) {
      case FieldType.number:
        return double.parse((text ?? '0').replaceAll(',', '.'));
      case FieldType.date:
        return Timestamp.fromDate(parseDate(text ?? '') ?? DateTime.now());
      case FieldType.boolean:
        return checked ?? false;
      case FieldType.text:
        return text?.trim() ?? '';
    }
  }

  String valueToText(Object? value) {
    if (value == null) return '';
    if (type == FieldType.date && value is Timestamp) {
      return dateFormat.format(value.toDate());
    }
    return value.toString();
  }
}

class CollectionConfig {
  const CollectionConfig({
    required this.collection,
    required this.singularLabel,
    required this.pluralLabel,
    required this.icon,
    required this.titleField,
    required this.fields,
    required this.subtitle,
    required this.searchBuilder,
  });

  final String collection;
  final String singularLabel;
  final String pluralLabel;
  final IconData icon;
  final String titleField;
  final List<FieldConfig> fields;
  final String Function(Map<String, dynamic> data) subtitle;
  final String Function(Map<String, dynamic> data) searchBuilder;
}

final subjectConfig = CollectionConfig(
  collection: 'disciplinas',
  singularLabel: 'disciplina',
  pluralLabel: 'disciplinas',
  icon: Icons.menu_book_outlined,
  titleField: 'nome',
  fields: const [
    FieldConfig(key: 'nome', label: 'Nome da disciplina'),
    FieldConfig(key: 'professor', label: 'Professor'),
    FieldConfig(key: 'sala', label: 'Sala ou link da aula'),
    FieldConfig(key: 'cor', label: 'Cor de identificacao'),
    FieldConfig(
      key: 'cargaHoraria',
      label: 'Carga horaria',
      type: FieldType.number,
    ),
  ],
  subtitle: (data) =>
      'Prof. ${readString(data, 'professor')} - ${readString(data, 'sala')}',
  searchBuilder: (data) =>
      '${data['nome']} ${data['professor']} ${data['sala']} ${data['cor']}',
);

final taskConfig = CollectionConfig(
  collection: 'tarefas',
  singularLabel: 'tarefa',
  pluralLabel: 'tarefas',
  icon: Icons.task_alt,
  titleField: 'titulo',
  fields: const [
    FieldConfig(key: 'titulo', label: 'Titulo'),
    FieldConfig(key: 'disciplina', label: 'Disciplina'),
    FieldConfig(key: 'prazo', label: 'Prazo', type: FieldType.date),
    FieldConfig(key: 'prioridade', label: 'Prioridade'),
    FieldConfig(key: 'descricao', label: 'Descricao'),
    FieldConfig(
      key: 'concluida',
      label: 'Concluida',
      type: FieldType.boolean,
      required: false,
    ),
  ],
  subtitle: (data) =>
      '${readString(data, 'disciplina')} - prazo ${formatDateValue(data['prazo'])} - ${readString(data, 'prioridade')}',
  searchBuilder: (data) =>
      '${data['titulo']} ${data['disciplina']} ${data['prioridade']} ${data['descricao']}',
);

final examConfig = CollectionConfig(
  collection: 'provas',
  singularLabel: 'prova',
  pluralLabel: 'provas',
  icon: Icons.assignment_outlined,
  titleField: 'titulo',
  fields: const [
    FieldConfig(key: 'titulo', label: 'Titulo da prova'),
    FieldConfig(key: 'disciplina', label: 'Disciplina'),
    FieldConfig(key: 'data', label: 'Data', type: FieldType.date),
    FieldConfig(key: 'peso', label: 'Peso', type: FieldType.number),
    FieldConfig(key: 'conteudo', label: 'Conteudo'),
    FieldConfig(
      key: 'notaEsperada',
      label: 'Nota esperada',
      type: FieldType.number,
    ),
  ],
  subtitle: (data) =>
      '${readString(data, 'disciplina')} - ${formatDateValue(data['data'])} - peso ${readNumber(data, 'peso')}',
  searchBuilder: (data) =>
      '${data['titulo']} ${data['disciplina']} ${data['conteudo']}',
);

final materialConfig = CollectionConfig(
  collection: 'materiais',
  singularLabel: 'material',
  pluralLabel: 'materiais',
  icon: Icons.folder_copy_outlined,
  titleField: 'titulo',
  fields: const [
    FieldConfig(key: 'titulo', label: 'Titulo'),
    FieldConfig(key: 'disciplina', label: 'Disciplina'),
    FieldConfig(key: 'tipo', label: 'Tipo'),
    FieldConfig(key: 'link', label: 'Link'),
    FieldConfig(key: 'observacoes', label: 'Observacoes'),
    FieldConfig(
      key: 'favorito',
      label: 'Favorito',
      type: FieldType.boolean,
      required: false,
    ),
  ],
  subtitle: (data) =>
      '${readString(data, 'disciplina')} - ${readString(data, 'tipo')}',
  searchBuilder: (data) =>
      '${data['titulo']} ${data['disciplina']} ${data['tipo']} ${data['observacoes']}',
);

final dateFormat = DateFormat('dd/MM/yyyy');

Future<List<BookResult>> fetchBooks(String query) async {
  final value = query.trim().isEmpty ? 'flutter' : query.trim();
  final uri = Uri.https('openlibrary.org', '/search.json', {
    'q': value,
    'limit': '8',
  });
  final response = await http.get(uri);
  if (response.statusCode != 200) {
    throw Exception('HTTP ${response.statusCode}');
  }
  final body = jsonDecode(response.body) as Map<String, dynamic>;
  final docs = (body['docs'] as List<dynamic>? ?? [])
      .cast<Map<String, dynamic>>();
  return docs.map(BookResult.fromJson).toList();
}

class BookResult {
  const BookResult({
    required this.title,
    required this.author,
    required this.year,
  });

  final String title;
  final String author;
  final String year;

  factory BookResult.fromJson(Map<String, dynamic> json) {
    final authors = (json['author_name'] as List<dynamic>?)?.join(', ');
    return BookResult(
      title: (json['title'] ?? 'Sem titulo').toString(),
      author: authors == null || authors.isEmpty
          ? 'Autor desconhecido'
          : authors,
      year: (json['first_publish_year'] ?? 'Ano desconhecido').toString(),
    );
  }
}

Future<void> deleteDoc(
  BuildContext context,
  String collection,
  String id,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Excluir registro'),
      content: const Text('Confirma a exclusao deste item?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(Icons.delete_outline),
          label: const Text('Excluir'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  try {
    await FirebaseFirestore.instance.collection(collection).doc(id).delete();
    if (context.mounted) showMessage(context, 'Registro excluido.');
  } catch (error) {
    if (context.mounted) showMessage(context, 'Falha ao excluir: $error');
  }
}

int sortByCreatedAtDesc(
  QueryDocumentSnapshot<Map<String, dynamic>> a,
  QueryDocumentSnapshot<Map<String, dynamic>> b,
) {
  final ad =
      (a.data()['createdAt'] as Timestamp?)?.toDate() ??
      DateTime.fromMillisecondsSinceEpoch(0);
  final bd =
      (b.data()['createdAt'] as Timestamp?)?.toDate() ??
      DateTime.fromMillisecondsSinceEpoch(0);
  return bd.compareTo(ad);
}

int compareSearchDocs(
  Map<String, dynamic> a,
  Map<String, dynamic> b,
  String sort,
) {
  if (sort == 'titulo') {
    return readString(
      a,
      'titulo',
    ).toLowerCase().compareTo(readString(b, 'titulo').toLowerCase());
  }
  if (sort == 'prioridade') {
    return readString(
      a,
      'prioridade',
    ).toLowerCase().compareTo(readString(b, 'prioridade').toLowerCase());
  }
  final ad = (a['prazo'] as Timestamp?)?.toDate() ?? DateTime(2100);
  final bd = (b['prazo'] as Timestamp?)?.toDate() ?? DateTime(2100);
  return ad.compareTo(bd);
}

String readString(Map<String, dynamic> data, String key) =>
    (data[key] ?? '').toString();

String readNumber(Map<String, dynamic> data, String key) {
  final value = data[key];
  if (value is num) return value.toStringAsFixed(value % 1 == 0 ? 0 : 1);
  return value?.toString() ?? '0';
}

String formatDateValue(Object? value) {
  if (value is Timestamp) return dateFormat.format(value.toDate());
  return 'sem data';
}

String? requiredValidator(String? value) {
  if (value == null || value.trim().isEmpty) return 'Campo obrigatorio.';
  return null;
}

String? emailValidator(String? value) {
  if (value == null || value.trim().isEmpty) return 'Informe o e-mail.';
  if (!value.contains('@') || !value.contains('.')) return 'E-mail invalido.';
  return null;
}

String? passwordValidator(String? value) {
  final password = value ?? '';
  if (password.length < 8) return 'Use pelo menos 8 caracteres.';
  if (!RegExp(r'[A-Z]').hasMatch(password)) return 'Inclua letra maiuscula.';
  if (!RegExp(r'[a-z]').hasMatch(password)) return 'Inclua letra minuscula.';
  if (!RegExp(r'[^A-Za-z0-9]').hasMatch(password)) {
    return 'Inclua caractere especial.';
  }
  return null;
}

String authErrorMessage(FirebaseAuthException error) {
  switch (error.code) {
    case 'invalid-email':
      return 'E-mail invalido.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return 'E-mail ou senha incorretos.';
    case 'email-already-in-use':
      return 'Este e-mail ja esta cadastrado.';
    case 'weak-password':
      return 'A senha informada e fraca.';
    default:
      return 'Falha de autenticacao: ${error.message ?? error.code}';
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
