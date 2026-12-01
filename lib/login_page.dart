import 'package:flutter/material.dart';
import 'colors.dart';
import 'app_data.dart';
import 'home_page.dart';
import 'signup_page.dart';

// ============================================================
// PAGE 1 : LOGIN PAGE
// ============================================================
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Input box e ja likha hobe ta ei duita e thakbe
  TextEditingController emailController = TextEditingController();
  TextEditingController passwordController = TextEditingController();

  // Vul hole ekhane error message thakbe
  String errorMessage = '';

  // Log In button e click korle eta cholbe
  Future<void> doLogin() async {
    String? error = await logIn(emailController.text, passwordController.text);
    if (!mounted) return;

    if (error != null) {
      setState(() {
        errorMessage = error;
      });
      return;
    }

    // Thik hole Home page e jabe
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => HomePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 40),

              // ---------- TITLE ("Welcome Back") ----------
              Text(
                'Welcome Back',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              SizedBox(height: 6),

              // ---------- SUBTITLE ----------
              Text(
                'log in to continue with your study pods',
                style: TextStyle(fontSize: 14, color: mutedTextColor),
              ),
              SizedBox(height: 40),

              // ---------- EMAIL LABEL ----------
              Text(
                'Email',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              SizedBox(height: 8),

              // ---------- EMAIL INPUT BOX ----------
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: 'you@university.edu',
                  filled: true,
                  fillColor: inputColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              SizedBox(height: 24),

              // ---------- PASSWORD LABEL ----------
              Text(
                'Password',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              SizedBox(height: 8),

              // ---------- PASSWORD INPUT BOX ----------
              TextField(
                controller: passwordController,
                obscureText: true,
                textAlign: TextAlign.center,
                onSubmitted: (value) {
                  doLogin();
                },
                decoration: InputDecoration(
                  hintText: '**************',
                  filled: true,
                  fillColor: inputColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              SizedBox(height: 20),

              // ---------- ERROR MESSAGE (vul hole lal text) ----------
              if (errorMessage != '')
                Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Text(
                    errorMessage,
                    style: TextStyle(fontSize: 14, color: errorColor),
                  ),
                ),
              SizedBox(height: 20),

              // ---------- LOG IN BUTTON ----------
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    doLogin();
                  },
                  child: Text(
                    'Log In',
                    style: TextStyle(fontSize: 22, color: Colors.white),
                  ),
                ),
              ),
              SizedBox(height: 40),

              // ---------- "Don't have an account? Sign Up" ----------
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Don't have an account? ",
                    style: TextStyle(fontSize: 15, color: textColor),
                  ),
                  GestureDetector(
                    onTap: () {
                      // "Sign Up" e click korle Sign Up page e jabe
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => SignUpPage()),
                      );
                    },
                    child: Text(
                      'Sign Up',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 30),

              // ---------- RESET SAMPLE DATA ----------
              Center(
                child: TextButton(
                  onPressed: () async {
                    await resetData();
                    if (!context.mounted) return;
                    showMessage(
                      context,
                      'Sample data restored. Demo login: saim@university.edu / 123456',
                    );
                  },
                  child: Text(
                    'Reset sample data',
                    style: TextStyle(fontSize: 13, color: mutedTextColor),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
