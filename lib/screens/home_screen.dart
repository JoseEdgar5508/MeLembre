import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../componentes/menu.dart';
import '../models/hour.dart';
import '../services/notification_service.dart';

class HomeScreen extends StatefulWidget {
  final User user;

  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Hour> listHours = [];
  bool _loading = true;
  FirebaseFirestore firestore = FirebaseFirestore.instance;

  final _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await NotificationService.init();
    await setupFCM();
    await refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: Menu(user: widget.user),
      appBar: AppBar(title: const Text('MeLembre')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showFormModal(),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : listHours.isEmpty
          ? const Center(
              child: Text(
                'Nada por aqui.\nQue tal adicionar um lembrete?',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18),
              ),
            )
          : ListView(
              padding: const EdgeInsets.only(left: 4, right: 4),
              children: List.generate(listHours.length, (index) {
                Hour model = listHours[index];
                final agendado = model.dataHoraAgendada;
                final passado = agendado.isBefore(DateTime.now());

                return Dismissible(
                  key: ValueKey<String>(model.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 12),
                    color: Colors.red,
                    child: const Icon(
                      Icons.delete,
                      color: Colors.white,
                    ),
                  ),
                  onDismissed: (_) => remove(model),
                  child: Card(
                    elevation: 2,
                    child: ListTile(
                      onLongPress: () => showFormModal(model: model),
                      leading: Icon(
                        Icons.alarm,
                        size: 48,
                        color: passado ? Colors.grey : Colors.blue,
                      ),
                      title: Text(
                        model.titulo,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '📅 ${_dateFormat.format(agendado)}',
                            style: TextStyle(
                              color: passado
                                  ? Colors.grey
                                  : Colors.black87,
                            ),
                          ),
                          if (model.descricao != null &&
                              model.descricao!.isNotEmpty)
                            Text(model.descricao!),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
    );
  }

  showFormModal({Hour? model}) async {
    final isEditing = model != null;
    String title = isEditing ? "Editando lembrete" : "Novo lembrete";

    TextEditingController tituloController = TextEditingController(
      text: isEditing ? model.titulo : '',
    );
    TextEditingController descricaoController = TextEditingController(
      text: isEditing ? (model.descricao ?? '') : '',
    );
    DateTime dataHoraSelecionada = isEditing
        ? model.dataHoraAgendada
        : DateTime.now()
              .add(const Duration(days: 1))
              .copyWith(
                hour: 8,
                minute: 0,
                second: 0,
                millisecond: 0,
              );

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 32,
                right: 32,
                top: 32,
                bottom: MediaQuery.of(context).viewInsets.bottom + 32,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: Theme.of(
                        context,
                      ).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: tituloController,
                      decoration: const InputDecoration(
                        labelText: 'O que você precisa fazer?',
                        hintText: 'Ex: Estudar Flutter',
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Seletor de Data
                    Text(
                      'Data e horário do lembrete',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.calendar_today),
                            label: Text(
                              DateFormat(
                                'dd/MM/yyyy',
                              ).format(dataHoraSelecionada),
                            ),
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: dataHoraSelecionada,
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(
                                  const Duration(days: 365 * 5),
                                ),
                              );
                              if (picked != null) {
                                setModalState(() {
                                  dataHoraSelecionada = DateTime(
                                    picked.year,
                                    picked.month,
                                    picked.day,
                                    dataHoraSelecionada.hour,
                                    dataHoraSelecionada.minute,
                                  );
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Botão de horário
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.access_time),
                            label: Text(
                              DateFormat(
                                'HH:mm',
                              ).format(dataHoraSelecionada),
                            ),
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay.fromDateTime(
                                  dataHoraSelecionada,
                                ),
                              );
                              if (picked != null) {
                                setModalState(() {
                                  dataHoraSelecionada = DateTime(
                                    dataHoraSelecionada.year,
                                    dataHoraSelecionada.month,
                                    dataHoraSelecionada.day,
                                    picked.hour,
                                    picked.minute,
                                  );
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: descricaoController,
                      decoration: const InputDecoration(
                        labelText: 'Descrição (opcional)',
                        hintText: 'Detalhes adicionais...',
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancelar'),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton(
                          onPressed: () async {
                            if (tituloController.text
                                .trim()
                                .isEmpty) {
                              ScaffoldMessenger.of(
                                context,
                              ).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Informe o que precisa ser feito.',
                                  ),
                                ),
                              );
                              return;
                            }

                            if (dataHoraSelecionada.isBefore(
                              DateTime.now(),
                            )) {
                              ScaffoldMessenger.of(
                                context,
                              ).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Escolha um horário no futuro para o lembrete.',
                                  ),
                                ),
                              );
                              return;
                            }

                            final notifId = isEditing
                                ? model.notificationId
                                : DateTime.now()
                                          .millisecondsSinceEpoch %
                                      100000;

                            Hour hour = Hour(
                              id: isEditing
                                  ? model.id
                                  : const Uuid().v1(),
                              titulo: tituloController.text.trim(),
                              dataHoraAgendada: dataHoraSelecionada,
                              descricao:
                                  descricaoController.text.isNotEmpty
                                  ? descricaoController.text
                                  : null,
                              notificationId: notifId,
                            );

                            if (isEditing) {
                              await NotificationService.cancelar(
                                model.notificationId,
                              );
                            }

                            await NotificationService.agendar(
                              id: notifId,
                              titulo: hour.titulo,
                              corpo: hour.descricao,
                              dataHora: hour.dataHoraAgendada,
                            );

                            await firestore
                                .collection('users')
                                .doc(widget.user.uid)
                                .collection('horas')
                                .doc(hour.id)
                                .set(hour.toMap());

                            if (context.mounted)
                              Navigator.pop(context);
                            await refresh();
                          },
                          child: const Text('Salvar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void remove(Hour model) async {
    await NotificationService.cancelar(model.notificationId);

    await firestore
        .collection('users')
        .doc(widget.user.uid)
        .collection('horas')
        .doc(model.id)
        .delete();

    await refresh();
  }

  Future<void> refresh() async {
    List<Hour> temp = [];

    QuerySnapshot<Map<String, dynamic>> snapshot = await firestore
        .collection('users')
        .doc(widget.user.uid)
        .collection('horas')
        .get();

    for (var doc in snapshot.docs) {
      temp.add(Hour.fromMap(doc.data()));
    }

    temp.sort(
      (a, b) => a.dataHoraAgendada.compareTo(b.dataHoraAgendada),
    );

    setState(() {
      listHours = temp;
      _loading = false;
    });
  }

  Future<void> setupFCM() async {
    final fcmToken = await FirebaseMessaging.instance.getToken();
    print(fcmToken);

    FirebaseMessaging messaging = FirebaseMessaging.instance;

    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    if (settings.authorizationStatus ==
        AuthorizationStatus.authorized) {
      print('User granted permission');
    } else if (settings.authorizationStatus ==
        AuthorizationStatus.provisional) {
      print('User granted provisional permission');
    } else {
      print('User declined or has not accepted permission');
    }

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Got a message whilst in the foreground!');
      print('Message data: ${message.data}');
      if (message.notification != null) {
        print(
          'Message also contained a notification: ${message.notification}',
        );
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((
      RemoteMessage message,
    ) {
      print('A new onMessageOpenedApp event was published!');
    });
  }
}
