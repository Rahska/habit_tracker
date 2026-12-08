import 'package:json_annotation/json_annotation.dart';

part 'quote_dto.g.dart';

/// Одна цитата в JSON-ответе https://dummyjson.com/quotes
@JsonSerializable()
class QuoteDto {
  const QuoteDto({required this.id, required this.quote, required this.author});

  factory QuoteDto.fromJson(Map<String, dynamic> json) =>
      _$QuoteDtoFromJson(json);

  final int id;
  final String quote;
  final String author;

  Map<String, dynamic> toJson() => _$QuoteDtoToJson(this);
}

/// Весь ответ: { "quotes": [...], "total": 1454, "skip": 0, "limit": 30 }
@JsonSerializable(explicitToJson: true)
class QuotesResponseDto {
  const QuotesResponseDto({
    required this.quotes,
    required this.total,
    required this.skip,
    required this.limit,
  });

  factory QuotesResponseDto.fromJson(Map<String, dynamic> json) =>
      _$QuotesResponseDtoFromJson(json);

  final List<QuoteDto> quotes;
  final int total;
  final int skip;
  final int limit;

  Map<String, dynamic> toJson() => _$QuotesResponseDtoToJson(this);
}
