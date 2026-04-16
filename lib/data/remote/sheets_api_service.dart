import 'dart:convert';
import 'package:http/http.dart' as http;
import 'google_sheets/sheet_dtos.dart';

class SheetsApiService {
  static const String _baseUrl = 'https://sheets.googleapis.com/v4';
  final http.Client _client;

  SheetsApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<SpreadsheetResponse> getSpreadsheet(String spreadsheetId, String token) async {
    final response = await _client.get(
      Uri.parse('$_baseUrl/spreadsheets/$spreadsheetId'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return SpreadsheetResponse.fromJson(json.decode(response.body));
    } else {
      throw HttpException('Failed to get spreadsheet: ${response.statusCode}');
    }
  }

  Future<ValuesResponse> getValues(String spreadsheetId, String range, String token) async {
    final encodedRange = Uri.encodeComponent(range);
    final response = await _client.get(
      Uri.parse('$_baseUrl/spreadsheets/$spreadsheetId/values/$encodedRange'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return ValuesResponse.fromJson(json.decode(response.body));
    } else {
      throw HttpException('Failed to get values: ${response.statusCode}');
    }
  }

  Future<UpdateResponse> updateValues(
    String spreadsheetId,
    String range,
    String token,
    List<List<dynamic>> values, {
    String valueInputOption = 'USER_ENTERED',
  }) async {
    final encodedRange = Uri.encodeComponent(range);
    final response = await _client.put(
      Uri.parse('$_baseUrl/spreadsheets/$spreadsheetId/values/$encodedRange?valueInputOption=$valueInputOption'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: json.encode({'values': values}),
    );

    if (response.statusCode == 200) {
      return UpdateResponse.fromJson(json.decode(response.body));
    } else {
      throw HttpException('Failed to update values: ${response.statusCode}');
    }
  }

  Future<UpdateResponse> appendValues(
    String spreadsheetId,
    String range,
    String token,
    List<List<dynamic>> values, {
    String valueInputOption = 'USER_ENTERED',
  }) async {
    final response = await _client.post(
      Uri.parse('$_baseUrl/spreadsheets/$spreadsheetId/values/$range:append?valueInputOption=$valueInputOption'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: json.encode({'values': values}),
    );

    if (response.statusCode == 200) {
      return UpdateResponse.fromJson(json.decode(response.body));
    } else {
      throw HttpException('Failed to append values: ${response.statusCode}');
    }
  }

  Future<BatchUpdateResponseDto> batchUpdate(
    String spreadsheetId,
    String token,
    BatchUpdateRequestDto request,
  ) async {
    final response = await _client.post(
      Uri.parse('$_baseUrl/spreadsheets/$spreadsheetId:batchUpdate'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: json.encode(request.toJson()),
    );

    if (response.statusCode == 200) {
      return BatchUpdateResponseDto.fromJson(json.decode(response.body));
    } else {
      throw HttpException('Failed to batch update: ${response.statusCode}');
    }
  }

  void dispose() {
    _client.close();
  }
}

class HttpException implements Exception {
  final String message;
  final int? statusCode;

  HttpException(this.message, {this.statusCode});

  @override
  String toString() => 'HttpException: $message (code: $statusCode)';
}

class SpreadsheetResponse {
  final String spreadsheetId;
  final String spreadsheetUrl;
  final List<SheetProperties> sheets;

  SpreadsheetResponse({
    required this.spreadsheetId,
    required this.spreadsheetUrl,
    required this.sheets,
  });

  factory SpreadsheetResponse.fromJson(Map<String, dynamic> json) {
    return SpreadsheetResponse(
      spreadsheetId: json['spreadsheetId'] as String,
      spreadsheetUrl: json['spreadsheetUrl'] as String? ?? '',
      sheets: (json['sheets'] as List?)
              ?.map((s) => SheetProperties.fromJson(s['properties']))
              .toList() ??
          [],
    );
  }
}

class SheetProperties {
  final int sheetId;
  final String title;
  final int index;
  final int? rowCount;
  final int? columnCount;

  SheetProperties({
    required this.sheetId,
    required this.title,
    required this.index,
    this.rowCount,
    this.columnCount,
  });

  factory SheetProperties.fromJson(Map<String, dynamic> json) {
    return SheetProperties(
      sheetId: json['sheetId'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      index: json['index'] as int? ?? 0,
      rowCount: json['gridProperties']?['rowCount'] as int?,
      columnCount: json['gridProperties']?['columnCount'] as int?,
    );
  }
}

class ValuesResponse {
  final String spreadsheetId;
  final String range;
  final String majorDimension;
  final List<List<String>> values;

  ValuesResponse({
    required this.spreadsheetId,
    required this.range,
    required this.majorDimension,
    required this.values,
  });

  factory ValuesResponse.fromJson(Map<String, dynamic> json) {
    return ValuesResponse(
      spreadsheetId: json['spreadsheetId'] as String? ?? '',
      range: json['range'] as String? ?? '',
      majorDimension: json['majorDimension'] as String? ?? 'ROWS',
      values: (json['values'] as List?)
              ?.map((row) => (row as List).map((cell) => cell.toString()).toList())
              .toList() ??
          [],
    );
  }
}

class UpdateResponse {
  final String spreadsheetId;
  final int updatedCells;
  final int updatedRows;
  final int updatedColumns;
  final String updatedRange;

  UpdateResponse({
    required this.spreadsheetId,
    required this.updatedCells,
    required this.updatedRows,
    required this.updatedColumns,
    required this.updatedRange,
  });

  factory UpdateResponse.fromJson(Map<String, dynamic> json) {
    final updates = json['updates'] as Map<String, dynamic>?;
    return UpdateResponse(
      spreadsheetId: json['spreadsheetId'] as String? ?? '',
      updatedCells: updates?['updatedCells'] as int? ?? 0,
      updatedRows: updates?['updatedRows'] as int? ?? 0,
      updatedColumns: updates?['updatedColumns'] as int? ?? 0,
      updatedRange: updates?['updatedRange'] as String? ?? '',
    );
  }
}

class BatchUpdateRequestDto {
  final List<RequestDto> requests;

  BatchUpdateRequestDto({required this.requests});

  Map<String, dynamic> toJson() => {
        'requests': requests.map((r) => r.toJson()).toList(),
      };
}

class RequestDto {
  final AddSheetDto? addSheet;
  final UpdateCellsDto? updateCells;
  final AppendCellsDto? appendCells;
  final RepeatCellDto? repeatCell;
  final UpdateSheetPropertiesDto? updateSheetProperties;
  final SetBasicFilterDto? setBasicFilter;

  RequestDto({
    this.addSheet,
    this.updateCells,
    this.appendCells,
    this.repeatCell,
    this.updateSheetProperties,
    this.setBasicFilter,
  });

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (addSheet != null) map['addSheet'] = addSheet!.toJson();
    if (updateCells != null) map['updateCells'] = updateCells!.toJson();
    if (appendCells != null) map['appendCells'] = appendCells!.toJson();
    if (repeatCell != null) map['repeatCell'] = repeatCell!.toJson();
    if (updateSheetProperties != null) map['updateSheetProperties'] = updateSheetProperties!.toJson();
    if (setBasicFilter != null) map['setBasicFilter'] = setBasicFilter!.toJson();
    return map;
  }
}

class AddSheetDto {
  final SheetPropertiesDto? properties;

  AddSheetDto({this.properties});

  Map<String, dynamic> toJson() => {
        'properties': properties?.toJson(),
      };
}

class SheetPropertiesDto {
  final String title;
  final int? sheetId;
  final int? index;
  final GridPropertiesDto? gridProperties;

  SheetPropertiesDto({
    required this.title,
    this.sheetId,
    this.index,
    this.gridProperties,
  });

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{'title': title};
    if (sheetId != null) map['sheetId'] = sheetId;
    if (index != null) map['index'] = index;
    if (gridProperties != null) map['gridProperties'] = gridProperties!.toJson();
    return map;
  }
}

class GridPropertiesDto {
  final int rowCount;
  final int columnCount;
  final bool frozenRowCount;
  final bool frozenColumnCount;

  GridPropertiesDto({
    this.rowCount = 1000,
    this.columnCount = 26,
    this.frozenRowCount = false,
    this.frozenColumnCount = false,
  });

  Map<String, dynamic> toJson() => {
        'rowCount': rowCount,
        'columnCount': columnCount,
        'frozenRowCount': frozenRowCount,
        'frozenColumnCount': frozenColumnCount,
      };
}

class UpdateCellsDto {
  final List<RowDataDto> rows;
  final String range;
  final String? fields;

  UpdateCellsDto({required this.rows, required this.range, this.fields});

  Map<String, dynamic> toJson() => {
        'rows': rows.map((r) => r.toJson()).toList(),
        'range': range,
        'fields': fields ?? 'userEnteredValue',
      };
}

class AppendCellsDto {
  final List<RowDataDto> rows;
  final String sheetId;

  AppendCellsDto({required this.rows, required this.sheetId});

  Map<String, dynamic> toJson() => {
        'rows': rows.map((r) => r.toJson()).toList(),
        'sheetId': sheetId,
      };
}

class RowDataDto {
  final List<CellDataDto> values;

  RowDataDto({required this.values});

  Map<String, dynamic> toJson() => {
        'values': values.map((v) => v.toJson()).toList(),
      };
}

class CellDataDto {
  final CellFormatDto? userEnteredFormat;
  final CellValueDto? userEnteredValue;
  final DataValidationDto? dataValidation;

  CellDataDto({this.userEnteredFormat, this.userEnteredValue, this.dataValidation});

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (userEnteredFormat != null) map['userEnteredFormat'] = userEnteredFormat!.toJson();
    if (userEnteredValue != null) map['userEnteredValue'] = userEnteredValue!.toJson();
    if (dataValidation != null) map['dataValidation'] = dataValidation!.toJson();
    return map;
  }
}

class CellValueDto {
  final bool? boolValue;
  final String? stringValue;
  final double? numberValue;

  CellValueDto({this.boolValue, this.stringValue, this.numberValue});

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (boolValue != null) map['boolValue'] = boolValue;
    if (stringValue != null) map['stringValue'] = stringValue;
    if (numberValue != null) map['numberValue'] = numberValue;
    return map;
  }
}

class CellFormatDto {
  final TextFormatDto? textFormat;
  final ColorDto? backgroundColor;

  CellFormatDto({this.textFormat, this.backgroundColor});

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (textFormat != null) map['textFormat'] = textFormat!.toJson();
    if (backgroundColor != null) map['backgroundColor'] = backgroundColor!.toJson();
    return map;
  }
}

class TextFormatDto {
  final bool bold;
  final ColorDto? foregroundColor;

  TextFormatDto({this.bold = false, this.foregroundColor});

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{'bold': bold};
    if (foregroundColor != null) map['foregroundColor'] = foregroundColor!.toJson();
    return map;
  }
}

class ColorDto {
  final double red;
  final double green;
  final double blue;

  ColorDto({required this.red, required this.green, required this.blue});

  factory ColorDto.fromHex(String hex) {
    final hexColor = hex.replaceAll('#', '');
    return ColorDto(
      red: int.parse(hexColor.substring(0, 2), radix: 16) / 255,
      green: int.parse(hexColor.substring(2, 4), radix: 16) / 255,
      blue: int.parse(hexColor.substring(4, 6), radix: 16) / 255,
    );
  }

  Map<String, dynamic> toJson() => {'red': red, 'green': green, 'blue': blue};
}

class DataValidationDto {
  final String condition;
  final bool showUI;

  DataValidationDto({required this.condition, this.showUI = true});

  Map<String, dynamic> toJson() => {
        'condition': {'type': condition},
        'showUI': showUI,
      };
}

class RepeatCellDto {
  final CellDataDto cell;
  final String range;
  final String fields;

  RepeatCellDto({required this.cell, required this.range, required this.fields});

  Map<String, dynamic> toJson() => {
        'cell': cell.toJson(),
        'range': range,
        'fields': fields,
      };
}

class UpdateSheetPropertiesDto {
  final SheetPropertiesDto properties;
  final String fields;

  UpdateSheetPropertiesDto({required this.properties, required this.fields});

  Map<String, dynamic> toJson() => {
        'properties': properties.toJson(),
        'fields': fields,
      };
}

class SetBasicFilterDto {
  final SheetPropertiesDto? properties;

  SetBasicFilterDto({this.properties});

  Map<String, dynamic> toJson() => {
        'properties': properties?.toJson(),
      };
}

class BatchUpdateResponseDto {
  final String spreadsheetId;
  final List<ResponseDto> replies;

  BatchUpdateResponseDto({required this.spreadsheetId, required this.replies});

  factory BatchUpdateResponseDto.fromJson(Map<String, dynamic> json) {
    return BatchUpdateResponseDto(
      spreadsheetId: json['spreadsheetId'] as String,
      replies: (json['replies'] as List?)
              ?.map((r) => ResponseDto.fromJson(r))
              .toList() ??
          [],
    );
  }
}

class ResponseDto {
  final AddSheetResponseDto? addSheet;

  ResponseDto({this.addSheet});

  factory ResponseDto.fromJson(Map<String, dynamic> json) {
    return ResponseDto(
      addSheet: json['addSheet'] != null ? AddSheetResponseDto.fromJson(json['addSheet']) : null,
    );
  }
}

class AddSheetResponseDto {
  final SheetProperties properties;

  AddSheetResponseDto({required this.properties});

  factory AddSheetResponseDto.fromJson(Map<String, dynamic> json) {
    return AddSheetResponseDto(
      properties: SheetProperties.fromJson(json['properties']),
    );
  }
}
