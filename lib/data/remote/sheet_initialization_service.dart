import 'package:flutter/foundation.dart';
import 'google_auth/google_auth_service.dart';
import 'sheets_api_service.dart';
import '../../domain/model/habit.dart';
import '../../core/utils/date_utils.dart' as app_date;

class SheetInitializationService {
  final GoogleAuthService _authService;
  final SheetsApiService _apiService;

  static const List<String> requiredSheets = [
    'Daily',
    'Weekly',
    'Monthly',
    'Quarterly',
    'Yearly',
  ];

  static const List<String> baseHeaders = [
    'Year',
    'Month',
    'Week',
    'Day',
    'Date',
    'XP Earned',
  ];

  SheetInitializationService(this._authService, this._apiService);

  Future<InitializationResult> initializeSheet(String spreadsheetId) async {
    try {
      final token = await _authService.getValidToken();
      if (token == null) {
        return InitializationResult.failure('Not signed in');
      }

      final spreadsheet = await _apiService.getSpreadsheet(spreadsheetId, token);
      final existingTitles = spreadsheet.sheets.map((s) => s.title).toSet();
      
      final requests = <RequestDto>[];
      final newSheets = <String>[];

      for (final sheetName in requiredSheets) {
        if (!existingTitles.contains(sheetName)) {
          requests.add(RequestDto(
            addSheet: AddSheetDto(
              properties: SheetPropertiesDto(title: sheetName),
            ),
          ));
          newSheets.add(sheetName);
        }
      }

      if (requests.isNotEmpty) {
        await _apiService.batchUpdate(spreadsheetId, token, BatchUpdateRequestDto(requests: requests));
      }

      for (final sheetName in requiredSheets) {
        await _initializeSheetHeaders(spreadsheetId, sheetName, token);
      }

      return InitializationResult.success(newSheets: newSheets);
    } catch (e) {
      debugPrint('Sheet initialization error: $e');
      return InitializationResult.failure(e.toString());
    }
  }

  Future<void> _initializeSheetHeaders(
    String spreadsheetId,
    String sheetName,
    String token,
  ) async {
    final range = '$sheetName!A1:Z1';
    
    try {
      final existing = await _apiService.getValues(spreadsheetId, range, token);
      if (existing.values.isNotEmpty && existing.values[0].isNotEmpty) {
        return;
      }
    } catch (e) {
      debugPrint('Error checking headers: $e');
    }

    final headers = List<String>.from(baseHeaders);
    
    await _apiService.updateValues(
      spreadsheetId,
      range,
      token,
      [headers],
    );

    await _applyHeaderFormatting(spreadsheetId, sheetName, token);
  }

  Future<void> _applyHeaderFormatting(
    String spreadsheetId,
    String sheetName,
    String token,
  ) async {
    final requests = [
      RequestDto(
        repeatCell: RepeatCellDto(
          cell: CellDataDto(
            userEnteredFormat: CellFormatDto(
              textFormat: TextFormatDto(bold: true),
              backgroundColor: ColorDto.fromHex('#7C6FCD'),
            ),
          ),
          range: '$sheetName!A1:Z1',
          fields: 'userEnteredFormat',
        ),
      ),
      RequestDto(
        updateSheetProperties: UpdateSheetPropertiesDto(
          properties: SheetPropertiesDto(
            title: sheetName,
            gridProperties: GridPropertiesDto(
              rowCount: 1000,
              columnCount: 26,
              frozenRowCount: true,
            ),
          ),
          fields: 'gridProperties.frozenRowCount',
        ),
      ),
    ];

    try {
      await _apiService.batchUpdate(
        spreadsheetId,
        token,
        BatchUpdateRequestDto(requests: requests),
      );
    } catch (e) {
      debugPrint('Error applying formatting: $e');
    }
  }

  Future<void> addHabitToSheet(
    String spreadsheetId,
    Habit habit,
    String token,
  ) async {
    final columnIndex = habit.columnIndex + baseHeaders.length;
    final columnLetter = _columnToLetter(columnIndex);
    final range = '${habit.targetSheet}!${columnLetter}1';

    await _apiService.updateValues(
      spreadsheetId,
      range,
      token,
      [[habit.name]],
    );

    await _applyCheckboxValidation(spreadsheetId, habit.targetSheet, columnIndex, token);
  }

  Future<void> _applyCheckboxValidation(
    String spreadsheetId,
    String sheetName,
    int columnIndex,
    String token,
  ) async {
    final columnLetter = _columnToLetter(columnIndex);
    final range = '$sheetName!${columnLetter}2:${columnLetter}1000';

    final requests = [
      RequestDto(
        updateCells: UpdateCellsDto(
          rows: [
            RowDataDto(
              values: [
                CellDataDto(
                  dataValidation: DataValidationDto(condition: 'BOOLEAN'),
                ),
              ],
            ),
          ],
          range: range,
        ),
      ),
    ];

    try {
      await _apiService.batchUpdate(
        spreadsheetId,
        token,
        BatchUpdateRequestDto(requests: requests),
      );
    } catch (e) {
      debugPrint('Error applying checkbox validation: $e');
    }
  }

  Future<void> writeHabitCompletion(
    String spreadsheetId,
    String sheetName,
    String date,
    int columnIndex,
    bool completed,
    String token,
  ) async {
    final rowNumber = await _findRowForDate(spreadsheetId, sheetName, date, token);
    if (rowNumber == null) {
      await _createNewRow(spreadsheetId, sheetName, date, token);
      return;
    }

    final columnLetter = _columnToLetter(columnIndex);
    final range = '$sheetName!$columnLetter$rowNumber';

    await _apiService.updateValues(
      spreadsheetId,
      range,
      token,
      [[completed]],
    );
  }

  Future<int?> _findRowForDate(
    String spreadsheetId,
    String sheetName,
    String date,
    String token,
  ) async {
    final range = '$sheetName!E:E';
    final response = await _apiService.getValues(spreadsheetId, range, token);
    
    if (response.values.isEmpty) return null;
    
    for (int i = 0; i < response.values.length; i++) {
      if (response.values[i].isNotEmpty && response.values[i][0] == date) {
        return i + 1;
      }
    }
    
    return null;
  }

  Future<void> _createNewRow(
    String spreadsheetId,
    String sheetName,
    String date,
    String token,
  ) async {
    final dateObj = app_date.DateUtils.fromString(date);
    final rowData = [
      app_date.DateUtils.getYear(dateObj).toString(),
      app_date.DateUtils.getMonth(dateObj),
      app_date.DateUtils.getWeekNumber(dateObj),
      app_date.DateUtils.getDayOfWeek(dateObj),
      date,
      '0',
    ];

    final range = '$sheetName!A${1000}';
    await _apiService.updateValues(spreadsheetId, range, token, [rowData]);
  }

  String _columnToLetter(int columnIndex) {
    String result = '';
    while (columnIndex >= 0) {
      result = String.fromCharCode(65 + (columnIndex % 26)) + result;
      columnIndex = columnIndex ~/ 26 - 1;
    }
    return result;
  }

  Future<List<String>> getExistingHabitColumns(
    String spreadsheetId,
    String sheetName,
    String token,
  ) async {
    final range = '$sheetName!A1:Z1';
    final response = await _apiService.getValues(spreadsheetId, range, token);
    
    if (response.values.isEmpty) return [];
    
    final headers = response.values[0];
    if (headers.length <= baseHeaders.length) return [];
    
    return headers.sublist(baseHeaders.length);
  }
}

class InitializationResult {
  final bool isSuccess;
  final String? error;
  final List<String> newSheets;

  InitializationResult._({
    required this.isSuccess,
    this.error,
    this.newSheets = const [],
  });

  factory InitializationResult.success({List<String> newSheets = const []}) =>
      InitializationResult._(isSuccess: true, newSheets: newSheets);

  factory InitializationResult.failure(String error) =>
      InitializationResult._(isSuccess: false, error: error);
}
