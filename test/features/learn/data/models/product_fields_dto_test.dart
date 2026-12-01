import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/features/learn/data/models/learning_dto.dart';

void main() {
  test('product pack size and technology tag come from the API', () {
    final dto = ProductLearningDto.fromJson({
      'id': 'p1',
      'name': 'Rohto Dry Aid',
      'therapeuticArea': 'Ophthalmology',
      'kind': 'Eye drops',
      'packSize': '10 mL',
      'technologyTag': 'Tearshield Technology',
    });
    final entity = dto.toDomain();
    expect(entity.packSize, '10 mL');
    expect(entity.technologyTag, 'Tearshield Technology');
    final again = ProductLearningDto.fromJson(dto.toJson()).toDomain();
    expect(again.packSize, '10 mL');
    expect(again.technologyTag, 'Tearshield Technology');
  });

  test('missing pack size and technology tag stay null', () {
    final entity = ProductLearningDto.fromJson({
      'id': 'p2',
      'name': 'Rohto Cool',
      'therapeuticArea': 'Ophthalmology',
    }).toDomain();
    expect(entity.packSize, isNull);
    expect(entity.technologyTag, isNull);
  });
}
