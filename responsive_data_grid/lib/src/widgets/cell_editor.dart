part of '../../responsive_data_grid.dart';

class _EditDraft {
  final dynamic originalValue;
  String text;
  dynamic value;
  final bool isText;

  _EditDraft.text(this.originalValue, this.text)
    : value = originalValue,
      isText = true;

  _EditDraft.value(this.originalValue, this.value) : text = '', isText = false;
}

bool _isTextEditedColumn<TItem extends Object>(
  GridColumn<TItem, dynamic> column,
) => column is! BoolColumn<TItem> && column is! EnumColumn<TItem, Enum>;

String _pad2(int value) => value.toString().padLeft(2, '0');

String _pad4(int value) => value.toString().padLeft(4, '0');

String _formatEditInitialText<TItem extends Object>(
  GridColumn<TItem, dynamic> column,
  dynamic value,
) {
  if (value == null) return '';
  if (column is DateTimeColumn<TItem> && value is DateTime) {
    final date =
        '${_pad4(value.year)}-${_pad2(value.month)}-${_pad2(value.day)}';
    // Whatever the value holds is written out, so that changing one part of
    // the text keeps the rest.
    final micros = value.millisecond * 1000 + value.microsecond;
    if (value.hour == 0 &&
        value.minute == 0 &&
        value.second == 0 &&
        micros == 0) {
      return date;
    }
    final time = '$date ${_pad2(value.hour)}:${_pad2(value.minute)}';
    if (value.second == 0 && micros == 0) return time;
    final seconds = '$time:${_pad2(value.second)}';
    return micros == 0
        ? seconds
        : '$seconds.${micros.toString().padLeft(6, '0')}';
  }
  if (column is TimeOfDayColumn<TItem> && value is TimeOfDay) {
    return '${_pad2(value.hour)}:${_pad2(value.minute)}';
  }
  if (column is DurationColumn<TItem> && value is Duration) {
    final raw = value.toString();
    return raw.endsWith('.000000') ? raw.substring(0, raw.length - 7) : raw;
  }
  return value.toString();
}

bool _isEditDraftDirty<TItem extends Object>(
  GridColumn<TItem, dynamic> column,
  _EditDraft draft,
) {
  if (draft.isText) {
    return draft.text != _formatEditInitialText(column, draft.originalValue);
  }
  return draft.value != draft.originalValue;
}

({bool ok, dynamic value, String? error}) _parseEditDraft<TItem extends Object>(
  GridColumn<TItem, dynamic> column,
  _EditDraft draft,
  GridLocalizations l10n,
) {
  if (!draft.isText) {
    return (ok: true, value: draft.value, error: null);
  }
  if (column is StringColumn<TItem>) {
    if (draft.text.isEmpty && draft.originalValue == null) {
      return (ok: true, value: null, error: null);
    }
    return (ok: true, value: draft.text, error: null);
  }
  final trimmed = draft.text.trim();
  if (trimmed.isEmpty) {
    // The checkbox and the dropdown cannot clear a value either.
    if ((column is BoolColumn<TItem> || column is EnumColumn<TItem, Enum>) &&
        draft.originalValue != null) {
      return (ok: false, value: null, error: l10n.invalidValue);
    }
    return (ok: true, value: null, error: null);
  }
  if (column is IntColumn<TItem>) {
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return (ok: false, value: null, error: l10n.invalidInteger);
    }
    return (ok: true, value: parsed, error: null);
  }
  if (column is DoubleColumn<TItem>) {
    final parsed = double.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite) {
      return (ok: false, value: null, error: l10n.invalidNumber);
    }
    return (ok: true, value: parsed, error: null);
  }
  if (column is NumColumn<TItem>) {
    final parsed = num.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite) {
      return (ok: false, value: null, error: l10n.invalidNumber);
    }
    return (ok: true, value: parsed, error: null);
  }
  if (column is DateTimeColumn<TItem>) {
    var parsed = _parseEditDateTime(trimmed);
    if (parsed == null) {
      return (ok: false, value: null, error: l10n.invalidDate);
    }
    // The editor shows a UTC value's own wall clock, so read it back as UTC.
    final original = draft.originalValue;
    if (original is DateTime && original.isUtc && !parsed.isUtc) {
      parsed = DateTime.utc(
        parsed.year,
        parsed.month,
        parsed.day,
        parsed.hour,
        parsed.minute,
        parsed.second,
        parsed.millisecond,
        parsed.microsecond,
      );
    }
    return (ok: true, value: parsed, error: null);
  }
  if (column is TimeOfDayColumn<TItem>) {
    final parsed = _parseEditTimeOfDay(trimmed);
    if (parsed == null) {
      return (ok: false, value: null, error: l10n.invalidTime);
    }
    return (ok: true, value: parsed, error: null);
  }
  if (column is DurationColumn<TItem>) {
    final parsed = _parseEditDuration(trimmed);
    if (parsed == null) {
      return (ok: false, value: null, error: l10n.invalidDuration);
    }
    return (ok: true, value: parsed, error: null);
  }
  if (column is BoolColumn<TItem>) {
    final lower = trimmed.toLowerCase();
    final trueLabel = column.format(true)?.trim().toLowerCase();
    final falseLabel = column.format(false)?.trim().toLowerCase();
    if (lower == 'true' || (trueLabel != null && lower == trueLabel)) {
      return (ok: true, value: true, error: null);
    }
    if (lower == 'false' || (falseLabel != null && lower == falseLabel)) {
      return (ok: true, value: false, error: null);
    }
    return (ok: false, value: null, error: l10n.invalidValue);
  }
  if (column is EnumColumn<TItem, Enum>) {
    final lower = trimmed.toLowerCase();
    for (final v in column.values) {
      if (v.name.toLowerCase() == lower ||
          column.labelFor(v).trim().toLowerCase() == lower) {
        return (ok: true, value: v, error: null);
      }
    }
    return (ok: false, value: null, error: l10n.invalidValue);
  }
  return (ok: true, value: draft.text, error: null);
}

/// Copied numbers carry the locale's grouping and decimal marks, which the
/// parser does not read. Text that is such a number is made plain.
String _plainNumberText<TItem extends Object>(
  GridColumn<TItem, dynamic> column,
  String text,
) {
  if (column is! IntColumn<TItem> &&
      column is! DoubleColumn<TItem> &&
      column is! NumColumn<TItem>) {
    return text;
  }
  final plain = _plainNumber(text.trim());
  if (plain == null) return text;
  // An int column takes a whole number written with zero decimals.
  return column is IntColumn<TItem>
      ? plain.replaceFirst(RegExp(r'\.0+$'), '')
      : plain;
}

/// [text] without the locale's number marks, or null if it is not a number
/// written with them.
String? _plainNumber(String text) {
  final format = intl.NumberFormat.decimalPattern(intl.Intl.defaultLocale);
  // Exactly as the grid copies it, whatever the locale's digits, signs and
  // group sizes are.
  try {
    final number = format.parse(text);
    if (format.format(number) == text) {
      // intl reads a whole number as a double, which an int column refuses.
      return number == number.truncateToDouble()
          ? number.toStringAsFixed(0)
          : number.toString();
    }
  } on FormatException {
    // Not one; the check below takes what a spreadsheet writes.
  }
  // Trailing zeros or more decimals than the grid shows: digits in groups of
  // three, or a locale decimal with no grouping.
  final group = RegExp.escape(format.symbols.GROUP_SEP);
  final decimal = RegExp.escape(format.symbols.DECIMAL_SEP);
  final match = RegExp(
    '^(-?(?:[1-9]\\d{0,2}(?:$group\\d{3})+|\\d+(?=$decimal)))'
    '(?:$decimal(\\d+))?\$',
  ).firstMatch(text);
  if (match == null) return null;
  final whole = match[1]!.replaceAll(format.symbols.GROUP_SEP, '');
  return match[2] == null ? whole : '$whole.${match[2]}';
}

/// The dashed forms `DateTime.tryParse` takes, with each field captured so it
/// can be range checked: tryParse rolls 2026-02-31 or 10:99 over instead.
final _isoDateTime = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})'
  r'(?:[T ](\d{2})(?::(\d{2})(?::(\d{2})(?:\.\d{1,6})?)?)?'
  r'(?:Z|[+-]\d{2}(?::?\d{2})?)?)?$',
);
final _timePattern = RegExp(r'^(\d{1,2}):(\d{2})(?:\s*([AaPp][Mm]))?$');
// The digit limits keep the result inside what a Duration holds on every
// platform.
final _intMinutesPattern = RegExp(r'^-?\d{1,7}$');
final _durationPattern = RegExp(
  r'^(-)?(\d{1,6}):(\d{1,2}):(\d{1,2})(?:\.(\d{1,6}))?$',
);

DateTime? _parseEditDateTime(String input) {
  final match = _isoDateTime.firstMatch(input);
  if (match != null) {
    int field(int group) => int.parse(match.group(group) ?? '0');
    final date = DateTime.utc(field(1), field(2), field(3));
    if (date.month != field(2) ||
        date.day != field(3) ||
        field(4) > 23 ||
        field(5) > 59 ||
        field(6) > 59) {
      return null;
    }
    return DateTime.tryParse(input);
  }
  try {
    return intl.DateFormat.yMd(intl.Intl.defaultLocale).parseStrict(input);
  } on FormatException {
    return null;
  }
}

TimeOfDay? _parseEditTimeOfDay(String input) {
  final match = _timePattern.firstMatch(input);
  if (match == null) return null;
  var hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  final period = match.group(3)?.toLowerCase();
  if (minute < 0 || minute > 59) return null;
  if (period == null) {
    if (hour < 0 || hour > 23) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }
  if (hour < 1 || hour > 12) return null;
  if (period == 'am') {
    hour = hour == 12 ? 0 : hour;
  } else {
    hour = hour == 12 ? 12 : hour + 12;
  }
  return TimeOfDay(hour: hour, minute: minute);
}

Duration? _parseEditDuration(String input) {
  if (_intMinutesPattern.hasMatch(input)) {
    return Duration(minutes: int.parse(input));
  }
  final match = _durationPattern.firstMatch(input);
  if (match == null) return null;
  final negative = match.group(1) != null;
  final hours = int.parse(match.group(2)!);
  final minutes = int.parse(match.group(3)!);
  final seconds = int.parse(match.group(4)!);
  if (minutes >= 60 || seconds >= 60) return null;
  final fraction = (match.group(5) ?? '').padRight(6, '0');
  final micros = int.parse(fraction);
  final duration = Duration(
    hours: hours,
    minutes: minutes,
    seconds: seconds,
    microseconds: micros,
  );
  return negative ? -duration : duration;
}

class DataGridCellEditor<TItem extends Object, TValue extends dynamic>
    extends StatefulWidget {
  final GridColumn<TItem, TValue> column;
  final TItem item;
  final ResponsiveDataGridState<TItem> gridState;
  final bool autofocus;

  const DataGridCellEditor({
    super.key,
    required this.column,
    required this.item,
    required this.gridState,
    this.autofocus = false,
  });

  @override
  State<DataGridCellEditor<TItem, TValue>> createState() =>
      _DataGridCellEditorState<TItem, TValue>();
}

class _DataGridCellEditorState<TItem extends Object, TValue extends dynamic>
    extends State<DataGridCellEditor<TItem, TValue>> {
  TextEditingController? _textController;
  late final FocusNode _focusNode;

  _EditDraft? get _draft =>
      widget.gridState._editDrafts[widget.column.fieldName];

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(
      debugLabel: 'rdg-edit-${widget.column.fieldName}',
      onKeyEvent: _handleKeyEvent,
    );
    final draft = _draft;
    if (draft != null && draft.isText) {
      _textController = TextEditingController(text: draft.text);
    }
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.autofocus && !_focusNode.hasFocus) {
          _focusNode.requestFocus();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant DataGridCellEditor<TItem, TValue> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final draft = _draft;
    final controller = _textController;
    if (draft != null &&
        draft.isText &&
        controller != null &&
        controller.text != draft.text) {
      controller.value = TextEditingValue(
        text: draft.text,
        selection: TextSelection.collapsed(offset: draft.text.length),
      );
    }
  }

  @override
  void dispose() {
    _textController?.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      widget.gridState.cancelEdit();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      unawaited(widget.gridState.commitEdit());
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.tab &&
        widget.gridState.widget.editMode == GridEditMode.inCell) {
      final forward = !HardwareKeyboard.instance.isShiftPressed;
      unawaited(widget.gridState.moveEdit(forward: forward));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _setText(String text) {
    widget.gridState._updateEditText(widget.column.fieldName, text);
    final controller = _textController;
    if (controller != null && controller.text != text) {
      controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  Future<void> _pickDate(BuildContext context) async {
    final draft = _draft;
    if (draft == null) return;
    final parsed = _parseEditDateTime(draft.text.trim());
    final initial =
        parsed ?? (draft.originalValue as DateTime?) ?? DateTime.now();
    // The picker asserts that its initial date is inside its range.
    final first = DateTime(math.min(1900, initial.year));
    final last = DateTime(math.max(2100, initial.year), 12, 31);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (!mounted || picked == null) return;
    if (!widget.gridState.isEditingField(
      widget.item,
      widget.column.fieldName,
    )) {
      return;
    }
    final next = DateTime(
      picked.year,
      picked.month,
      picked.day,
      parsed?.hour ?? 0,
      parsed?.minute ?? 0,
      parsed?.second ?? 0,
      parsed?.millisecond ?? 0,
      parsed?.microsecond ?? 0,
    );
    _setText(_formatEditInitialText(widget.column, next));
  }

  Future<void> _pickTime(BuildContext context) async {
    final draft = _draft;
    if (draft == null) return;
    final parsed = _parseEditTimeOfDay(draft.text.trim());
    final initial =
        parsed ?? (draft.originalValue as TimeOfDay?) ?? TimeOfDay.now();
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (!mounted || picked == null) return;
    if (!widget.gridState.isEditingField(
      widget.item,
      widget.column.fieldName,
    )) {
      return;
    }
    _setText(_formatEditInitialText(widget.column, picked));
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    if (draft == null) return const SizedBox.shrink();
    final gridTheme = ResponsiveDataGridTheme.of(context);
    final column = widget.column;
    final saving = widget.gridState._editSaving;
    final rawStyle = column.textStyle ?? gridTheme.body.textStyle;
    // Cupertino text styles use inherit: false without textBaseline, which
    // Material TextField asserts against.
    final textStyle = !rawStyle.inherit && rawStyle.textBaseline == null
        ? rawStyle.copyWith(textBaseline: TextBaseline.alphabetic)
        : rawStyle;

    if (column is BoolColumn<TItem>) {
      final isNullable = draft.originalValue == null;
      final bool? value = draft.value as bool?;
      return Align(
        alignment: column.alignment ?? AlignmentDirectional.centerStart,
        child: Checkbox(
          key: ValueKey('rdg-editor-${column.fieldName}'),
          focusNode: _focusNode,
          autofocus: widget.autofocus,
          tristate: isNullable,
          value: isNullable ? value : (value ?? false),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
          onChanged: saving
              ? null
              : (next) =>
                    widget.gridState._updateEditValue(column.fieldName, next),
        ),
      );
    }

    if (column is EnumColumn<TItem, Enum>) {
      final enumColumn = column as EnumColumn<TItem, Enum>;
      final current = draft.value as Enum?;
      return Padding(
        padding: gridTheme.body.editPadding,
        child: DropdownButtonHideUnderline(
          child: DropdownButton<Enum>(
            key: ValueKey('rdg-editor-${enumColumn.fieldName}'),
            focusNode: _focusNode,
            autofocus: widget.autofocus,
            isExpanded: true,
            isDense: true,
            value: current,
            style: textStyle,
            items: [
              for (final v in enumColumn.values)
                DropdownMenuItem<Enum>(
                  value: v,
                  child: Text(
                    enumColumn.labelFor(v),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle,
                  ),
                ),
            ],
            onChanged: saving
                ? null
                : (next) => widget.gridState._updateEditValue(
                    enumColumn.fieldName,
                    next,
                  ),
          ),
        ),
      );
    }

    final keyboardType = switch (column) {
      IntColumn<TItem>() => const TextInputType.numberWithOptions(signed: true),
      DoubleColumn<TItem>() || NumColumn<TItem>() =>
        const TextInputType.numberWithOptions(decimal: true, signed: true),
      DateTimeColumn<TItem>() => TextInputType.datetime,
      TimeOfDayColumn<TItem>() => TextInputType.datetime,
      _ => TextInputType.text,
    };

    Widget? suffix;
    if (column is DateTimeColumn<TItem>) {
      suffix = ExcludeFocus(
        child: IconButton(
          key: ValueKey('rdg-editor-picker-${column.fieldName}'),
          tooltip: MaterialLocalizations.of(context).datePickerHelpText,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 24, height: 24),
          icon: const Icon(Icons.calendar_today, size: 14),
          onPressed: saving ? null : () => _pickDate(context),
        ),
      );
    } else if (column is TimeOfDayColumn<TItem>) {
      suffix = ExcludeFocus(
        child: IconButton(
          key: ValueKey('rdg-editor-picker-${column.fieldName}'),
          tooltip: MaterialLocalizations.of(context).timePickerDialHelpText,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 24, height: 24),
          icon: const Icon(Icons.schedule, size: 14),
          onPressed: saving ? null : () => _pickTime(context),
        ),
      );
    }

    final textAlign =
        column.alignment == AlignmentDirectional.centerEnd ||
            column.alignment == Alignment.centerRight
        ? TextAlign.end
        : column.alignment == Alignment.center
        ? TextAlign.center
        : TextAlign.start;

    return TextField(
      key: ValueKey('rdg-editor-${column.fieldName}'),
      controller: _textController,
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      enabled: !saving,
      maxLines: 1,
      style: textStyle,
      textAlign: textAlign,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.done,
      decoration: InputDecoration(
        isDense: true,
        isCollapsed: true,
        border: InputBorder.none,
        contentPadding: gridTheme.body.editPadding,
        suffixIcon: suffix,
        suffixIconConstraints: suffix == null
            ? null
            : const BoxConstraints(
                minWidth: 24,
                minHeight: 24,
                maxWidth: 28,
                maxHeight: 28,
              ),
      ),
      onChanged: (value) =>
          widget.gridState._updateEditText(column.fieldName, value),
      onSubmitted: (_) => unawaited(widget.gridState.commitEdit()),
    );
  }
}

/// Action and error strip rendered below an actively editing row, pinned to
/// the horizontal viewport so controls remain reachable at phone width.
class _InlineEditBar<TItem extends Object> extends StatelessWidget {
  final ResponsiveDataGridState<TItem> gridState;

  const _InlineEditBar({required this.gridState});

  @override
  Widget build(BuildContext context) {
    final l10n = GridLocalizations.of(context);
    final gridTheme = ResponsiveDataGridTheme.of(context);
    final layout = GridTableLayout.of(context);
    final error = gridState._editError;
    final saving = gridState._editSaving;
    final scrollable = Scrollable.maybeOf(context, axis: Axis.horizontal);
    final viewportWidth =
        scrollable != null && scrollable.position.hasViewportDimension
        ? scrollable.position.viewportDimension
        : layout.contentWidth;
    final width = math.min(layout.contentWidth, viewportWidth);

    final content = SizedBox(
      width: width,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: gridTheme.body.editBackground ?? gridTheme.body.background,
          border: Border(
            top: BorderSide(
              color: error != null
                  ? gridTheme.body.editErrorColor
                  : gridTheme.body.editBorderColor,
              width: 1,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    error,
                    key: const ValueKey('rdg-edit-error'),
                    style: gridTheme.body.textStyle.copyWith(
                      color: gridTheme.body.editErrorColor,
                    ),
                  ),
                ),
              Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (saving)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator.adaptive(
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                  TextButton.icon(
                    key: const ValueKey('rdg-edit-cancel'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      minimumSize: Size(0, gridTheme.body.editActionExtent),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onPressed: saving ? null : gridState.cancelEdit,
                    icon: const Icon(Icons.close, size: 16),
                    label: Text(l10n.cancel),
                  ),
                  FilledButton.icon(
                    key: const ValueKey('rdg-edit-save'),
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      minimumSize: Size(0, gridTheme.body.editActionExtent),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onPressed: saving
                        ? null
                        : () => unawaited(gridState.commitEdit()),
                    icon: const Icon(Icons.check, size: 16),
                    label: Text(l10n.save),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return PinToHorizontalViewport(
      child: Align(alignment: AlignmentDirectional.centerStart, child: content),
    );
  }
}

/// Error strip pinned to the horizontal viewport when a clipboard paste fails
/// validation or is rejected by the commit callback.
class _PasteErrorBar extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;

  const _PasteErrorBar({required this.message, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final l10n = GridLocalizations.of(context);
    final gridTheme = ResponsiveDataGridTheme.of(context);
    final layout = GridTableLayout.of(context);
    final scrollable = Scrollable.maybeOf(context, axis: Axis.horizontal);
    final viewportWidth =
        scrollable != null && scrollable.position.hasViewportDimension
        ? scrollable.position.viewportDimension
        : layout.contentWidth;
    final width = math.min(layout.contentWidth, viewportWidth);

    final content = SizedBox(
      width: width,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: gridTheme.body.editBackground ?? gridTheme.body.background,
          border: Border(
            bottom: BorderSide(color: gridTheme.body.editErrorColor, width: 1),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  message,
                  key: const ValueKey('rdg-paste-error'),
                  style: gridTheme.body.textStyle.copyWith(
                    color: gridTheme.body.editErrorColor,
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('rdg-paste-error-dismiss'),
                tooltip: l10n.close,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: BoxConstraints.tightFor(
                  width: gridTheme.body.editActionExtent,
                  height: gridTheme.body.editActionExtent,
                ),
                icon: Icon(
                  Icons.close,
                  size: 16,
                  color: gridTheme.body.editErrorColor,
                ),
                onPressed: onDismiss,
              ),
            ],
          ),
        ),
      ),
    );

    return PinToHorizontalViewport(
      child: Align(alignment: AlignmentDirectional.centerStart, child: content),
    );
  }
}
