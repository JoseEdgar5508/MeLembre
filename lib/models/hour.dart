class Hour {
  String id;
  String titulo;
  DateTime dataHoraAgendada;
  String? descricao;
  int notificationId;

  Hour({
    required this.id,
    required this.titulo,
    required this.dataHoraAgendada,
    this.descricao,
    required this.notificationId,
  });

  Hour.fromMap(Map<String, dynamic> map)
    : id = map['id'] ?? '',
      titulo = map['titulo'] ?? '',
      dataHoraAgendada = DateTime.fromMillisecondsSinceEpoch(
        map['dataHoraAgendada'] ?? 0,
      ),
      descricao = map['descricao'],
      notificationId = map['notificationId'] ?? 0;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'titulo': titulo,
      'dataHoraAgendada': dataHoraAgendada.millisecondsSinceEpoch,
      'descricao': descricao,
      'notificationId': notificationId,
    };
  }

  Hour copyWith({
    String? id,
    String? titulo,
    DateTime? dataHoraAgendada,
    String? descricao,
    int? notificationId,
  }) {
    return Hour(
      id: id ?? this.id,
      titulo: titulo ?? this.titulo,
      dataHoraAgendada: dataHoraAgendada ?? this.dataHoraAgendada,
      descricao: descricao ?? this.descricao,
      notificationId: notificationId ?? this.notificationId,
    );
  }
}
