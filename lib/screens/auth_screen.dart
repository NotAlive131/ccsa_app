import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final regController = TextEditingController();
  final passController = TextEditingController();

  bool isStudent = true;
  bool loading = false;
  bool obscure = true;

  // ================= LOGIN =================
  Future<void> login() async {
    await FirebaseAuth.instance.currentUser?.reload();
    final input = regController.text.trim();
    final password = passController.text.trim();

    if (input.isEmpty || password.isEmpty) {
      showError("All fields are required");
      return;
    }

    setState(() => loading = true);

    try {
      final email = isStudent
          ? "$input@college.com"
          : input;

      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      await Future.delayed(const Duration(milliseconds: 200));

    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        showError("User not found");
      } else if (e.code == 'wrong-password') {
        showError("Incorrect password");
      } else {
        showError("Login failed");
      }
    } catch (_) {
      showError("Something went wrong");
    }

    if (!mounted) return;
    setState(() => loading = false);
  }


  void showError(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [

                /// LOGO
                const Icon(Icons.school, size: 60),
                const SizedBox(height: 10),

                const Text(
                  "CCSA Portal",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 30),

                /// ROLE SWITCH
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    children: [
                      _roleTab("Student", true),
                      _roleTab("Teacher", false),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                /// LOGIN CARD
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 12,
                        color: Colors.black.withOpacity(0.05),
                      )
                    ],
                  ),
                  child: Column(
                    children: [

                      Text(
                        isStudent ? "Student Login" : "Teacher Login",
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 20),

                      /// ID / EMAIL
                      TextField(
                        controller: regController,
                        decoration: InputDecoration(
                          labelText: isStudent
                              ? "Registration ID"
                              : "Email",
                          prefixIcon: const Icon(Icons.person),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      /// PASSWORD
                      TextField(
                        controller: passController,
                        obscureText: obscure,
                        decoration: InputDecoration(
                          labelText: "Password",
                          prefixIcon: const Icon(Icons.lock),
                          suffixIcon: IconButton(
                            icon: Icon(obscure
                                ? Icons.visibility
                                : Icons.visibility_off),
                            onPressed: () {
                              setState(() => obscure = !obscure);
                            },
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      /// LOGIN BUTTON
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: FilledButton(
                          onPressed: loading ? null : login,
                          child: loading
                              ? const CircularProgressIndicator(
                              color: Colors.white)
                              : const Text("Login"),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                Text(
                  isStudent
                      ? "Default password = Registration ID"
                      : "",
                  style: const TextStyle(color: Colors.grey),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _roleTab(String text, bool value) {
    final selected = isStudent == value;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => isStudent = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                fontWeight:
                selected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }
}