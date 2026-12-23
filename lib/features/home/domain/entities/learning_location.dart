typedef LearningLocation = ({String kind, String id, int section});

typedef LearningEvent = ({LearningLocation location, int openedAt});

LearningEvent parseLearningEvent(dynamic json) {
  if (json case {
    'kind': final String kind,
    'id': final String id,
    'section': final int section,
    'openedAt': final int openedAt,
  }) {
    if (const ['product', 'lesson', 'material', 'study'].contains(kind) &&
        id.isNotEmpty &&
        section >= 0 &&
        section <= (kind == 'product' ? 5 : 0)) {
      return (
        location: (kind: kind, id: id, section: section),
        openedAt: openedAt,
      );
    }
  }
  throw const FormatException('Invalid learning location');
}

Map<String, dynamic> learningEventJson(LearningEvent event) => {
  'kind': event.location.kind,
  'id': event.location.id,
  'section': event.location.section,
  'openedAt': event.openedAt,
};
