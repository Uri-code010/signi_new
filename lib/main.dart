import 'package:flutter/material.dart';

// Modo demostración sin servidor ni credenciales reales.

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SigniApp',
      theme: ThemeData(useMaterial3: true),
      home: const WelcomeScreen(),
    );
  }
}

// ==========================================
// PANTALLA 1: BIENVENIDA
// ==========================================
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..forward();

  // Fase 1: la mano saluda y luego se desvanece.
  late final Animation<double> _handOpacity = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 15),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 55),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 30),
  ]).animate(_controller);

  // Vaivén de la mano imitando el saludo en LSM.
  late final Animation<double> _handWave = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(0.0), weight: 15),
    TweenSequenceItem(tween: Tween(begin: 0.0, end: -0.3), weight: 10),
    TweenSequenceItem(tween: Tween(begin: -0.3, end: 0.3), weight: 15),
    TweenSequenceItem(tween: Tween(begin: 0.3, end: -0.3), weight: 15),
    TweenSequenceItem(tween: Tween(begin: -0.3, end: 0.0), weight: 15),
    TweenSequenceItem(tween: ConstantTween(0.0), weight: 30),
  ]).animate(_controller);

  // Fase 2: aparece la imagen de bienvenida.
  late final Animation<double> _imageFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.45, 0.75, curve: Curves.easeIn),
  );

  late final Animation<double> _imageScale = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.45, 1.0, curve: Curves.elasticOut),
  );

  // Fase 3: aparecen los botones al final.
  late final Animation<double> _buttonsFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.8, 1.0, curve: Curves.easeIn),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const backgroundColor = Color(0xFFA88CE0);
    const buttonColor = Color(0xFFFF69B4);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),

              SizedBox(
                width: 400,
                height: 400,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    FadeTransition(
                      opacity: _handOpacity,
                      child: AnimatedBuilder(
                        animation: _handWave,
                        builder: (context, child) => Transform.rotate(
                          angle: _handWave.value,
                          child: child,
                        ),
                        child: const Icon(
                          Icons.front_hand,
                          size: 140,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    FadeTransition(
                      opacity: _imageFade,
                      child: ScaleTransition(
                        scale: _imageScale,
                        child: Image.asset(
                          'assets/bienvenida.png',
                          width: 400,
                          height: 400,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),
              FadeTransition(
                opacity: _buttonsFade,
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const LoginScreen(),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: buttonColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                          elevation: 4,
                        ),
                        child: const Text(
                          'Iniciar sesión',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const RegisterScreen(),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: buttonColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                          elevation: 4,
                        ),
                        child: const Text(
                          'Registrarse',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 50),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// PANTALLA 2: INICIO DE SESIÓN
// ==========================================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onAccederPressed() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa tu correo y contraseña.')),
      );
      return;
    }

    if (!email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa un correo válido.')),
      );
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => HomeScreen(correo: email)),
    );
  }

  @override
  Widget build(BuildContext context) {
    const backgroundColor = Color(0xFFA88CE0);
    const fieldFillColor = Color(0xFFE8E0F0);
    const buttonColor = Color(0xFFFF69B4);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        surfaceTintColor: backgroundColor,
        leading: IconButton(
          tooltip: 'Volver atrás',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back, color: Colors.white),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 24),
                Image.asset(
                  'assets/bienvenida.png',
                  width: double.infinity,
                  height: 260,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    hintText: 'Correo',
                    hintStyle: const TextStyle(color: Colors.grey),
                    prefixIcon: const Icon(
                      Icons.email_outlined,
                      color: Colors.grey,
                    ),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.cancel, color: Colors.grey),
                      onPressed: () => _emailController.clear(),
                    ),
                    filled: true,
                    fillColor: fieldFillColor,
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(25),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    hintText: 'Contraseña',
                    hintStyle: const TextStyle(color: Colors.grey),
                    prefixIcon: const Icon(
                      Icons.lock_outline,
                      color: Colors.grey,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                        color: Colors.grey,
                      ),
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                    ),
                    filled: true,
                    fillColor: fieldFillColor,
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(25),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 180,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _onAccederPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: buttonColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      elevation: 4,
                    ),
                    child: const Text(
                      'Acceder',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 50),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Register screen
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _name = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _name.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onAccederPressed() async {
    final email = _emailController.text.trim();
    final username = _name.text.trim();
    final password = _passwordController.text;

    // 1. Validar que los campos no estén vacíos
    if (email.isEmpty || username.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor llena todos los campos')),
      );
      return;
    }

    if (!email.contains('@') || password.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Usa un correo válido y contraseña de al menos 4 caracteres.')),
      );
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => HomeScreen(correo: email)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final customLabelStyle = TextStyle(
      color: Colors.grey.withValues(alpha: 0.7),
      fontSize: 14,
    );
    const backgroundColor = Color(0xFFA88CE0);
    const fieldFillColor = Color(0xFFE8E0F0);
    const buttonColor = Color(0xFFFF69B4);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        surfaceTintColor: backgroundColor,
        leading: IconButton(
          tooltip: 'Volver atrás',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back, color: Colors.white),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 24),
                Image.asset(
                  'assets/bienvenida.png',
                  width: double.infinity,
                  height: 220,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Correo',
                    labelStyle: customLabelStyle,
                    prefixIcon: const Icon(
                      Icons.email_outlined,
                      color: Colors.grey,
                    ),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.cancel, color: Colors.grey),
                      onPressed: () => _emailController.clear(),
                    ),
                    filled: true,
                    fillColor: fieldFillColor,
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(25),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _name,
                  keyboardType: TextInputType.text,
                  decoration: InputDecoration(
                    labelText: 'Nombre de usuario',
                    labelStyle: customLabelStyle,
                    hintText: 'Ej. JuanPerez123',
                    hintStyle: const TextStyle(color: Colors.grey),
                    prefixIcon: const Icon(Icons.person, color: Colors.grey),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.cancel, color: Colors.grey),
                      onPressed: () => _name.clear(),
                    ),
                    filled: true,
                    fillColor: fieldFillColor,
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(25),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Por favor ingresa un nombre de usuario';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Ingrese la contraseña',
                    labelStyle: customLabelStyle,
                    hintText: 'Ej. 123456',
                    hintStyle: const TextStyle(color: Colors.grey),
                    prefixIcon: const Icon(
                      Icons.lock_outline,
                      color: Colors.grey,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                        color: Colors.grey,
                      ),
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                    ),
                    filled: true,
                    fillColor: fieldFillColor,
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(25),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 180,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _onAccederPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: buttonColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      elevation: 4,
                    ),
                    child: const Text(
                      'Acceder',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 50),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// PANTALLA 4: INICIO (bienvenida + mapa de lecciones)
// ==========================================
class _Leccion {
  const _Leccion(this.titulo, this.icono, this.desbloqueada);

  final String titulo;
  final IconData icono;
  final bool desbloqueada;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.correo});

  final String correo;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Set<int> _completadas = {};
  static const _lecciones = [
    _Leccion('Saludos', Icons.waving_hand, true),
    _Leccion('Alfabeto', Icons.abc, true),
    _Leccion('Números', Icons.pin, true),
    _Leccion('Familia', Icons.family_restroom, true),
    _Leccion('Colores', Icons.palette, true),
  ];

  @override
  Widget build(BuildContext context) {
    const backgroundColor = Color(0xFFA88CE0);
    const nodeColor = Color(0xFFFF69B4);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
              child: Row(
                children: [
                  const Icon(Icons.front_hand, color: Colors.white, size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '¡Hola de nuevo, ${widget.correo.split('@').first}! 👋\n'
                      'Sigamos aprendiendo LSM.',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 24),
                itemCount: _lecciones.length,
                itemBuilder: (context, index) {
                  final leccion = _lecciones[index];
                  final alineadoIzquierda = index.isEven;

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      mainAxisAlignment: alineadoIzquierda
                          ? MainAxisAlignment.start
                          : MainAxisAlignment.end,
                      children: [
                        SizedBox(width: alineadoIzquierda ? 40 : 0),
                        GestureDetector(
                          onTap: () async {
                            final terminado = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(builder: (_) => LessonScreen(index: index)),
                            );
                            if (terminado == true && mounted) {
                              setState(() => _completadas.add(index));
                            }
                          },
                          child: Column(
                            children: [
                              CircleAvatar(
                                radius: 32,
                                backgroundColor: _completadas.contains(index)
                                    ? Colors.green
                                    : nodeColor,
                                child: Icon(
                                  _completadas.contains(index)
                                      ? Icons.check
                                      : leccion.icono,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                leccion.titulo,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: alineadoIzquierda ? 0 : 40),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}


// Contenido demostrativo introductorio. Las señas deben validarse con especialistas LSM.
class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.index});
  final int index;
  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  int? respuesta;
  static const titulos = ['Saludos', 'Alfabeto', 'Números', 'Familia', 'Colores'];
  static const explicaciones = [
    'En LSM, los saludos pueden incluir señas y expresiones faciales. Observa material audiovisual de personas señantes para aprender los movimientos correctos.',
    'El alfabeto manual representa letras mediante configuraciones de la mano. Practica cada letra con referencias visuales verificadas.',
    'Los números se expresan mediante configuraciones y movimientos de las manos. Su forma puede variar según el contexto.',
    'Aprender vocabulario familiar ayuda a conversar sobre personas cercanas. Las señas deben estudiarse mediante videos validados.',
    'Los colores son vocabulario útil para describir objetos y situaciones cotidianas.',
  ];
  static const preguntas = [
    '¿Qué es importante observar al aprender un saludo en LSM?',
    '¿Para qué sirve el alfabeto manual?',
    '¿Cómo se expresan números en LSM?',
    '¿Qué permite practicar el vocabulario de familia?',
    '¿Para qué sirve aprender los colores?',
  ];
  static const opciones = [
    ['Solo el texto escrito', 'Manos, movimiento y expresiones', 'Únicamente el sonido'],
    ['Representar letras', 'Traducir automáticamente videos', 'Reemplazar todas las señas'],
    ['Solo por escrito', 'Mediante configuraciones y movimientos', 'Con sonidos'],
    ['Hablar sobre personas cercanas', 'Configurar la cámara', 'Calcular distancias'],
    ['Describir objetos', 'Crear contraseñas', 'Medir el tiempo'],
  ];
  static const correctas = [1, 0, 1, 0, 0];
  @override
  Widget build(BuildContext context) {
    final i = widget.index;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F1FF),
      appBar: AppBar(title: Text(titulos[i]), backgroundColor: const Color(0xFFA88CE0), foregroundColor: Colors.white),
      body: SafeArea(child: ListView(padding: const EdgeInsets.all(24), children: [
        const Icon(Icons.sign_language, size: 78, color: Color(0xFFA88CE0)),
        const SizedBox(height: 16),
        Text('Aprendamos: ${titulos[i]}', style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        Card(child: Padding(padding: const EdgeInsets.all(18), child: Text(explicaciones[i], style: const TextStyle(fontSize: 17, height: 1.5)))),
        const SizedBox(height: 24),
        Text('Actividad de repaso', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        Text(preguntas[i], style: const TextStyle(fontSize: 17)),
        const SizedBox(height: 12),
        for (int j=0; j<3; j++) RadioListTile<int>(
          value: j, groupValue: respuesta, title: Text(opciones[i][j]),
          onChanged: (v) => setState(() => respuesta = v),
        ),
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF69B4), padding: const EdgeInsets.all(16)),
          onPressed: respuesta == null ? null : () {
            if (respuesta == correctas[i]) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Correcto! Lección completada.')));
              Navigator.pop(context, true);
            } else {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Intenta de nuevo. Revisa la explicación.')));
            }
          },
          child: const Text('Comprobar respuesta'),
        ),
        const SizedBox(height: 12),
        const Text('Demo educativa: esta actividad evalúa conceptos, no la ejecución de señas.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
      ])),
    );
  }
}
