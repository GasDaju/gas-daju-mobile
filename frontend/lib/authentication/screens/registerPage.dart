import 'package:flutter/material.dart';
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  String selectedRole = 'CUSTOMER';

  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool hidePassword = true;

  final Color primaryColor = const Color(0xFFAD3636);
  final Color darkColor = const Color(0xFF480708);

  @override
    Widget build(BuildContext context){
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0F0),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 25),

              Image.asset(
                'assets/images/logo.png',
                height: 70,
                width: 70,
                fit: BoxFit.contain,
              ),

              const SizedBox(height: 8),

              Text(
                'GasDaju',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: darkColor,
                ),
              ),

              const Text(
                'gas chiyo? Dai lai sodha',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 35),

              Text(
                'Register Here',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: darkColor,
                ),
              ),

              const SizedBox(height:8),

              const Text('Create your account to get started'),
              const SizedBox(height: 25),

              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAE6E6),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  children: [
                    roleButton('Household', 'CUSTOMER'),
                    roleButton('Business', 'BUSINESS'),
                    roleButton('LPG Dealer', 'DEALER'),

                  ],
                ),
              ),

              const SizedBox(height: 25),

              buildTextField('Name', nameController),
              buildTextField('Phone', phoneController),
              buildTextField('Email', emailController),
              buildTextField('Password', passwordController),

              TextField(
                controller: passwordController,
                obscureText: hidePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      hidePassword
                        ?Icons.visibility_off
                          :Icons.visibility,
                    ),
                    onPressed: (){
                      setState((){
                        hidePassword = !hidePassword;

                      });
                    },
                  ),
                ),
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: (){},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'Create Account',
                    style: TextStyle(fontSize: 17),
                  ),
                ),
              ),
            ],
          ),
        )
      ),
    );
  }
  Widget roleButton(String title, String role) {
    bool isSelected = selectedRole == role;

    return Expanded(
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: ElevatedButton(
            onPressed: (){
              setState(() {
                selectedRole = role;
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor:
                isSelected ? primaryColor: const Color(0xFFDCC8C8),
              foregroundColor: isSelected ? Colors.white : darkColor,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: Text(
              title,
              style: const TextStyle(fontSize: 12),
            ),
          ),
      ),
    );
  }
  Widget buildTextField(
      String label,
      TextEditingController controller,
      ){
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
        child: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: label,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
          ),
        ),
        ),
    );
  }
}