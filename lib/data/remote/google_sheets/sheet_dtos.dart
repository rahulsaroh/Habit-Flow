class SheetValuesResponse {
  final SpreadsheetMetadata? spreadsheet;
  final List<SheetData>? sheets;
  final String? range;
  final List<List<String>>? values;

  SheetValuesResponse({
    this.spreadsheet,
    this.sheets,
    this.range,
    this.values,
  });

  factory SheetValuesResponse.fromJson(Map<String, dynamic> json) {
    final sheetsData = json['sheets'] as List?;
    return SheetValuesResponse(
      spreadsheet: json['spreadsheetId'] != null
          ? SpreadsheetMetadata(
              spreadsheetId: json['spreadsheetId'] as String,
              spreadsheetUrl: json['spreadsheetUrl'] as String?,
            )
          : null,
      sheets: sheetsData
          ?.map((s) => SheetData(
                sheetId: s['properties']?['sheetId'] as int?,
                title: s['properties']?['title'] as String?,
                index: s['properties']?['index'] as int?,
                gridProperties: s['properties']?['gridProperties'] != null
                    ? GridProperties(
                        rowCount: s['properties']['gridProperties']['rowCount']
                            as int?,
                        columnCount:
                            s['properties']['gridProperties']['columnCount']
                                as int?,
                      )
                    : null,
              ))
          .toList(),
      range: json['range'] as String?,
      values: (json['values'] as List?)
          ?.map((row) => (row as List).map((cell) => cell.toString()).toList())
          .toList(),
    );
  }
}

class SpreadsheetMetadata {
  final String spreadsheetId;
  final String? spreadsheetUrl;

  SpreadsheetMetadata({
    required this.spreadsheetId,
    this.spreadsheetUrl,
  });
}

class SheetData {
  final int? sheetId;
  final String? title;
  final int? index;
  final GridProperties? gridProperties;

  SheetData({
    this.sheetId,
    this.title,
    this.index,
    this.gridProperties,
  });
}

class GridProperties {
  final int? rowCount;
  final int? columnCount;

  GridProperties({
    this.rowCount,
    this.columnCount,
  });
}

class SheetUpdateResponse {
  final int? spreadsheetId;
  final List<UpdateResponse>? updates;

  SheetUpdateResponse({
    this.spreadsheetId,
    this.updates,
  });

  factory SheetUpdateResponse.fromJson(Map<String, dynamic> json) {
    return SheetUpdateResponse(
      spreadsheetId: json['spreadsheetId'] as int?,
      updates: (json['updates'] as List?)
          ?.map((u) => UpdateResponse(
                spreadsheetId: u['spreadsheetId'] as String?,
                updatedCells: u['updatedCells'] as int?,
                updatedRows: u['updatedRows'] as int?,
                updatedColumns: u['updatedColumns'] as int?,
                range: u['updatedRange'] as String?,
              ))
          .toList(),
    );
  }
}

class UpdateResponse {
  final String? spreadsheetId;
  final int? updatedCells;
  final int? updatedRows;
  final int? updatedColumns;
  final String? range;

  UpdateResponse({
    this.spreadsheetId,
    this.updatedCells,
    this.updatedRows,
    this.updatedColumns,
    this.range,
  });
}

class Request {
  final AddSheetRequest? addSheet;
  final UpdateCellsRequest? updateCells;
  final AppendCellsRequest? appendCells;

  Request({this.addSheet, this.updateCells, this.appendCells});

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (addSheet != null) map['addSheet'] = addSheet!.toJson();
    if (updateCells != null) map['updateCells'] = updateCells!.toJson();
    if (appendCells != null) map['appendCells'] = appendCells!.toJson();
    return map;
  }
}

class BatchUpdateRequest {
  final List<Request> requests;

  BatchUpdateRequest({required this.requests});

  Map<String, dynamic> toJson() => {
        'requests': requests.map((r) => r.toJson()).toList(),
      };
}

class DayXp {
  final String date;
  final int xp;
  final int completions;

  DayXp({
    required this.date,
    required this.xp,
    required this.completions,
  });
}

class DayCompletion {
  final String date;
  final int completed;
  final int total;

  DayCompletion({
    required this.date,
    required this.completed,
    required this.total,
  });

  bool get isPerfect => completed == total && total > 0;
}

class AddSheetRequest {
  final SheetProperties? properties;

  AddSheetRequest({this.properties});

  Map<String, dynamic> toJson() => {
        'properties': properties?.toJson(),
      };
}

class SheetProperties {
  final String? title;
  final int? index;

  SheetProperties({this.title, this.index});

  Map<String, dynamic> toJson() => {
        'title': title,
        'index': index,
      };
}

class UpdateCellsRequest {
  final List<RowData>? rows;
  final String? range;

  UpdateCellsRequest({this.rows, this.range});

  Map<String, dynamic> toJson() => {
        'rows': rows?.map((r) => r.toJson()).toList(),
        'range': range,
      };
}

class AppendCellsRequest {
  final List<RowData>? rows;
  final String? sheetId;

  AppendCellsRequest({this.rows, this.sheetId});

  Map<String, dynamic> toJson() => {
        'rows': rows?.map((r) => r.toJson()).toList(),
        'sheetId': sheetId,
      };
}

class RowData {
  final List<CellData>? values;

  RowData({this.values});

  Map<String, dynamic> toJson() => {
        'values': values?.map((v) => v.toJson()).toList(),
      };
}

class CellData {
  final CellFormat? userEnteredFormat;
  final String? userEnteredValue;

  CellData({this.userEnteredFormat, this.userEnteredValue});

  Map<String, dynamic> toJson() => {
        'userEnteredFormat': userEnteredFormat?.toJson(),
        'userEnteredValue': userEnteredValue != null
            ? {'stringValue': userEnteredValue}
            : null,
      };
}

class CellFormat {
  final TextFormat? textFormat;
  final CellBackgroundColor? backgroundColor;

  CellFormat({this.textFormat, this.backgroundColor});

  Map<String, dynamic> toJson() => {
        'textFormat': textFormat?.toJson(),
        'backgroundColor': backgroundColor?.toJson(),
      };
}

class TextFormat {
  final String? bold;
  final String? foregroundColor;

  TextFormat({this.bold, this.foregroundColor});

  Map<String, dynamic> toJson() => {
        'bold': bold == 'true',
        'foregroundColor': foregroundColor != null
            ? {'color': {'rgbColor': _parseHexColor(foregroundColor!)}}
            : null,
      };

  Map<String, dynamic> _parseHexColor(String hex) {
    final hexColor = hex.replaceAll('#', '');
    return {
      'red': int.parse(hexColor.substring(0, 2), radix: 16) / 255,
      'green': int.parse(hexColor.substring(2, 4), radix: 16) / 255,
      'blue': int.parse(hexColor.substring(4, 6), radix: 16) / 255,
    };
  }
}

class CellBackgroundColor {
  final String? rgbColor;

  CellBackgroundColor({this.rgbColor});

  Map<String, dynamic> toJson() => {
        'rgbColor': _parseHexColor(rgbColor ?? '#FFFFFF'),
      };

  Map<String, dynamic> _parseHexColor(String hex) {
    final hexColor = hex.replaceAll('#', '');
    return {
      'red': int.parse(hexColor.substring(0, 2), radix: 16) / 255,
      'green': int.parse(hexColor.substring(2, 4), radix: 16) / 255,
      'blue': int.parse(hexColor.substring(4, 6), radix: 16) / 255,
    };
  }
}
