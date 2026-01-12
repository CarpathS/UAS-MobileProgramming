import 'package:flutter/material.dart';
import 'package:sleepy_pandas/welcomepage.dart';
import 'dart:async';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}
//ALFYO SANJAYA - 4182301036 :D
class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    //TODO: SplashScreen Logic
    _timer = Timer(const Duration(seconds: 3), () {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const WelcomePage()),
      );
    });
  }
  //ALFYO SANJAYA - 4182301036 :D
  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();

    _timer?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF20223F),
      body: Center(
        child: Image.asset(
          "assets/images/SleepyPandaLogo.png",
        height: 500,
        width: 350,
        )
      ),
    );
  }
}
//ALFYO SANJAYA - 4182301036 :D