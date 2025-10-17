// import 'package:first_app/auth.dart';
// import 'package:first_app/pages/Login_register_page.dart';
// import 'package:first_app/pages/Home_page.dart';
// import 'package:flutter/material.dart ';

// class WidgetTree extends StatefulWidget{
//   WidgetTree({super.key});

//   @override
//   State<WidgetTree> createState() => _WidgetTreeState();
  
// }

// class _WidgetTreeState extends State<WidgetTree>{
//   @override
//   Widget build(BuildContext context){
//     return StreamBuilder(
//       stream: Auth().authStateChanges,
//       builder: (context, snapshot){
//         if(snapshot.connectionState == ConnectionState.active){
//           final user = snapshot.data;
//           if(user == null){
//             return const Loginpage();
//           }else{
//             return Home();
//           }
//         }
//         return const Scaffold(
//           body: Center(
//             child: CircularProgressIndicator(),
//           ),
//         );
//       },
//     );
//   }
// }

import 'package:first_app/auth.dart';
import 'package:first_app/pages/login_register_page.dart';
import 'package:first_app/pages/main_tabs_page.dart';
import 'package:flutter/material.dart';

class WidgetTree extends StatefulWidget {
  const WidgetTree({super.key});

  @override
  State<WidgetTree> createState() => _WidgetTreeState();
}

class _WidgetTreeState extends State<WidgetTree> {
  final Auth _auth = Auth();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: _auth.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.active) {
          final user = snapshot.data;

          if (user == null) {
            return const LoginPage();
          } else {
            return const MainTabsPage();
          }
        }

        return _buildLoadingScreen();
      },
    );
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildAnimatedLogo(),
            const SizedBox(height: 20),
            _buildLoadingText(),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedLogo() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 1000),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.scale(
            scale: 0.8 + (value * 0.4),
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF191970), // midnightBlue
                    const Color(0xFF00BFFF), // accentBlue
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF191970).withOpacity(0.3),
                    blurRadius: 15,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: const Icon(Icons.bolt, color: Colors.white, size: 50),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoadingText() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 1500),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Text(
            'Phoenix Chat Pro',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).primaryColor,
            ),
          ),
        );
      },
    );
  }
}
