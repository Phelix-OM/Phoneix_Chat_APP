// import 'package:firebase_auth/firebase_auth.dart';
// import '../auth.dart';
// import 'package:flutter/material.dart';

// class Loginpage extends StatefulWidget {
//   const Loginpage({super.key});
//   @override
//   State<Loginpage> createState() => _LoginpageState();
// }

// class _LoginpageState extends State<Loginpage> {
//   String? errorMessage = '';
//   final TextEditingController _emailcontroller = TextEditingController();
//   final TextEditingController _passwordcontroller = TextEditingController();
//   bool islogin = true;

//   Future<void> signin() async {
//     try {
//       await Auth().signinwithemailandpassword(
//         email: _emailcontroller.text,
//         password: _passwordcontroller.text,
//       );
//     } on FirebaseAuthException catch (e) {
//       ScaffoldMessenger.of(
//         context,
//       ).showSnackBar(SnackBar(content: Text(e.message ?? 'Sign in failed')));
//     }
//   }

//   Future<void> register() async {
//     try {
//       await Auth().CreateUserWithEmailAndPassword(
//         email: _emailcontroller.text,
//         password: _passwordcontroller.text,
//       );
//     } on FirebaseAuthException catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text(e.message ?? 'Registration failed')),
//       );
//     }
//   }

//   Widget _title() {
//     return const Text('Phoenix Auth Page');
//   }

//   Widget _emailfield() {
//     return TextField(
//       controller: _emailcontroller,
//       keyboardType: TextInputType.emailAddress,
//       decoration: const InputDecoration(hintText: 'Email'),
//     );
//   }

//   Widget _passwordfield() {
//     return TextField(
//       controller: _passwordcontroller,
//       obscureText: true,
//       decoration: const InputDecoration(hintText: 'Password'),
//     );
//   }

//   Widget _submitbutton() {
//     return ElevatedButton(
//       onPressed: islogin ? signin : register,
//       child: Text(islogin ? 'Sign in' : 'Register'),
//     );
//   }

//   Widget _switchbutton() {
//     return TextButton(
//       onPressed: () {
//         setState(() {
//           islogin = !islogin;
//         });
//       },
//       child: Text(islogin ? 'Create an account' : 'Have an account? Sign in'),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: _title()),
//       body: Container(
//         alignment: Alignment.center,
//         padding: const EdgeInsets.all(32),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             _title(),
//             const SizedBox(height: 16),
//             _emailfield(),
//             const SizedBox(height: 16),
//             _passwordfield(),
//             const SizedBox(height: 16),
//             _submitbutton(),
//             _switchbutton(),
//           ],
//         ),
//       ),
//     );
//   }
// }









import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:first_app/auth.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  String? errorMessage = '';
  bool isLoading = false;
  bool isLogin = true;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _displayNameController = TextEditingController();

  @override
  void initState() {
    super.initState();

    // Initialize animations
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0.0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeInOut,
          ),
        );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  Future<void> _signInWithEmail() async {
    setState(() => isLoading = true);

    try {
      await Auth().signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    } on FirebaseAuthException catch (e) {
      _showErrorSnackBar(e.message ?? 'Sign in failed');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _registerWithEmail() async {
    setState(() => isLoading = true);

    try {
      await Auth().createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        displayName: _displayNameController.text.trim(),
      );
    } on FirebaseAuthException catch (e) {
      _showErrorSnackBar(e.message ?? 'Registration failed');
    } finally {
      setState(() => isLoading = false);
    }
  }

  // Google Sign-In - COMMENTED OUT
  /*
  Future<void> _signInWithGoogle() async {
    setState(() => isLoading = true);

    try {
      await Auth().signInWithGoogle();
    } on FirebaseAuthException catch (e) {
      _showErrorSnackBar(e.message ?? 'Google Sign-In failed');
    } finally {
      setState(() => isLoading = false);
    }
  }
  */

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _toggleAuthMode() {
    setState(() {
      isLogin = !isLogin;
      _animationController.reset();
      _animationController.forward();
    });
  }

  Widget _buildLogo() {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).primaryColor.withOpacity(0.3),
                blurRadius: 15,
                spreadRadius: 5,
              ),
            ],
          ),
          child: const Icon(
            Icons.chat_bubble_outline,
            color: Colors.white,
            size: 50,
          ),
        ),
      ),
    );
  }

  Widget _buildTitle() {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Text(
          'Phoenix Chat',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).primaryColor,
          ),
        ),
      ),
    );
  }

  Widget _buildDisplayNameField() {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: TextField(
          controller: _displayNameController,
          decoration: const InputDecoration(
            labelText: 'Display Name',
            prefixIcon: Icon(Icons.person),
            border: OutlineInputBorder(),
          ),
        ),
      ),
    );
  }

  Widget _buildEmailField() {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email',
            prefixIcon: Icon(Icons.email),
            border: OutlineInputBorder(),
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordField() {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: TextField(
          controller: _passwordController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Password',
            prefixIcon: Icon(Icons.lock),
            border: OutlineInputBorder(),
          ),
        ),
      ),
    );
  }

  Widget _buildEmailPasswordButton() {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: isLoading
                ? null
                : (isLogin ? _signInWithEmail : _registerWithEmail),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                : Text(isLogin ? 'Sign In' : 'Create Account'),
          ),
        ),
      ),
    );
  }

  // Google Button - COMMENTED OUT
  /*
  Widget _buildGoogleButton() {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: isLoading ? null : _signInWithGoogle,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              side: BorderSide(color: Theme.of(context).primaryColor),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  child: const Icon(
                    Icons.g_mobiledata,
                    color: Colors.red,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Continue with Google',
                  style: TextStyle(color: Theme.of(context).primaryColor),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  */

  Widget _buildToggleAuthButton() {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: TextButton(
          onPressed: _toggleAuthMode,
          child: Text(
            isLogin
                ? 'Don\'t have an account? Sign Up'
                : 'Already have an account? Sign In',
            style: TextStyle(color: Theme.of(context).primaryColor),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 40),
              _buildLogo(),
              const SizedBox(height: 20),
              _buildTitle(),
              const SizedBox(height: 40),

              // Animated form fields
              if (!isLogin) ...[
                _buildDisplayNameField(),
                const SizedBox(height: 16),
              ],
              _buildEmailField(),
              const SizedBox(height: 16),
              _buildPasswordField(),
              const SizedBox(height: 24),

              _buildEmailPasswordButton(),
              const SizedBox(height: 16),

              // Divider and Google Button - COMMENTED OUT
              /*
              // Divider
              SlideTransition(
                position: _slideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Row(
                    children: [
                      Expanded(child: Divider(color: Colors.grey[400])),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'OR',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ),
                      Expanded(child: Divider(color: Colors.grey[400])),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),
              _buildGoogleButton(),
              const SizedBox(height: 16),
              */
              _buildToggleAuthButton(),
            ],
          ),
        ),
      ),
    );
  }
}
