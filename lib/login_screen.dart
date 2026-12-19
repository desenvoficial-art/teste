import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'americanas_mark.dart';
import 'web_view_screen.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  void _openSso(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const WebViewScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFFC70125);
    const buttonColor = Color(0xFFD50030);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: background,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = math.max(constraints.maxHeight, 560.0);
            final markWidth = width * 0.091;
            final logoFontSize = width * 0.08;
            final bodyFontSize = width * 0.0395;
            final buttonHeight = (height * 0.056).clamp(46.0, 60.0).toDouble();
            final cardPadding = height * 0.0435;

            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: SizedBox(
                width: width,
                height: height,
                child: Column(
                  children: [
                    const Spacer(flex: 865),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        AmericanasMark(width: markWidth),
                        SizedBox(width: width * 0.038),
                        Text(
                          'minha loja',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: logoFontSize,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.6,
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(flex: 143),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: width * 0.18),
                      child: Text(
                        'Para ter acesso ao portal vamos manter os fluxos de autenticação segura.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: bodyFontSize,
                          fontWeight: FontWeight.w400,
                          height: 1.35,
                        ),
                      ),
                    ),
                    const Spacer(flex: 135),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        horizontal: width * 0.15,
                        vertical: cardPadding,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(width * 0.025),
                      ),
                      child: SizedBox(
                        height: buttonHeight,
                        child: ElevatedButton(
                          onPressed: () => _openSso(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: buttonColor,
                            foregroundColor: Colors.white,
                            elevation: 4,
                            shadowColor: Colors.black.withValues(alpha: 0.28),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                width * 0.015,
                              ),
                            ),
                            textStyle: TextStyle(
                              fontSize: width * 0.038,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                            padding: EdgeInsets.zero,
                          ),
                          child: const Text('ENTRAR COM SSO'),
                        ),
                      ),
                    ),
                    const Spacer(flex: 565),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
