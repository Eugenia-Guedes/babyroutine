import 'package:flutter/material.dart';
import 'mamadeira_screen.dart';
import 'sono_screen.dart';
import 'alimentacao_screen.dart';
import 'fralda_screen.dart';

class RegistroScreen extends StatelessWidget {
  const RegistroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar atividade'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'O que deseja registrar?',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 25),

            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 15,
                mainAxisSpacing: 15,
                children: [
                  ActivityCard(
                    icon: Icons.local_drink,
                    title: 'Mamadeira',
                    onTap: () async {
                      final resultado = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const MamadeiraScreen(),
                        ),
                      );

                      if (resultado != null && context.mounted) {
                        Navigator.pop(
                          context,
                          {
                            'tipo': 'mamadeira',
                            ...Map<String, String>.from(resultado),
                          },
                        );
                      }
                    },
                  ),

                  ActivityCard(
                    icon: Icons.bedtime,
                    title: 'Sono',
                    onTap: () async {
                      final resultado = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const SonoScreen(),
                        ),
                      );

                      if (resultado != null && context.mounted) {
                        Navigator.pop(
                          context,
                          {
                            'tipo': 'sono',
                            ...Map<String, String>.from(resultado),
                          },
                        );
                      }
                    },
                  ),

                  ActivityCard(
                    icon: Icons.restaurant,
                    title: 'Alimentação',
                    onTap: () async {
                      final resultado = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AlimentacaoScreen(),
                      ),
                      );

                     if (resultado != null && context.mounted) {
                      Navigator.pop(
                        context,
                      {
                        'tipo': 'alimentacao',
                         ...Map<String, String>.from(resultado),
                      },
                      );
                      }
                    },
                ),

                ActivityCard(
                  icon: Icons.baby_changing_station,
                  title: 'Fralda',
                  onTap: () async {
                    final resultado = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const FraldaScreen(),
                     ),
                );

                    if (resultado != null && context.mounted) {
                     Navigator.pop(
                       context,
                   {
                      'tipo': 'fralda',
                      ...Map<String, String>.from(resultado),
                   },
                );
                }
             },
            ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ActivityCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const ActivityCard({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Card(
        elevation: 2,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 48,
            ),

            const SizedBox(height: 15),

            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}