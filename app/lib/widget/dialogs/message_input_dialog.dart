// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:routerino/routerino.dart';

/// lotus-share: đọc bộ nhớ tạm dạng văn bản. Tách ra để test thay được (mặc định gọi [Clipboard.getData]).
typedef ClipboardTextReader = Future<String?> Function();

Future<String?> _readSystemClipboard() async {
  final data = await Clipboard.getData(Clipboard.kTextPlain);
  return data?.text;
}

/// lotus-share: chèn [pasted] vào [value] tại vị trí con trỏ, thay vùng đang chọn; con trỏ đặt sau phần vừa dán.
/// Selection không hợp lệ (ô chưa từng được chạm) => nối vào cuối. Giữ nguyên văn bản dán (không trim, không chuẩn hoá).
TextEditingValue insertPastedText(TextEditingValue value, String pasted) {
  final text = value.text;
  final sel = value.selection;
  final start = sel.isValid ? sel.start.clamp(0, text.length) : text.length;
  final end = sel.isValid ? sel.end.clamp(0, text.length) : text.length;
  final newText = text.replaceRange(start, end, pasted);
  return TextEditingValue(
    text: newText,
    selection: TextSelection.collapsed(offset: start + pasted.length),
  );
}

class MessageInputDialog extends StatefulWidget {
  final String? initialText;

  /// lotus-share: chỉ dùng cho test; mặc định đọc bộ nhớ tạm hệ thống.
  final ClipboardTextReader? clipboardReader;

  const MessageInputDialog({this.initialText, this.clipboardReader});

  @override
  State<MessageInputDialog> createState() => _MessageInputDialogState();
}

class _MessageInputDialogState extends State<MessageInputDialog> {
  final _textController = TextEditingController();
  final _focusNode = FocusNode();

  /// Hiện sau cú bấm Dán khi bộ nhớ tạm không có văn bản; ẩn khi người dùng gõ tiếp.
  bool _clipboardEmpty = false;

  @override
  void initState() {
    super.initState();
    _textController.text = widget.initialText ?? '';
    _textController.addListener(_onChanged);
  }

  void _onChanged() => setState(() => _clipboardEmpty = false);

  @override
  void dispose() {
    _textController.removeListener(_onChanged);
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Bộ nhớ tạm chỉ được đọc khi người dùng bấm nút Dán (quyền riêng tư; iOS báo "đã dán").
  /// Nội dung không bao giờ được ghi log (SEC1).
  Future<void> _paste() async {
    String? pasted;
    try {
      pasted = await (widget.clipboardReader ?? _readSystemClipboard)();
    } catch (_) {
      pasted = null;
    }
    if (!mounted) {
      return;
    }
    if (pasted == null || pasted.isEmpty) {
      setState(() => _clipboardEmpty = true);
      return;
    }
    _textController.value = insertPastedText(_textController.value, pasted);
    _focusNode.requestFocus();
  }

  void _clear() {
    _textController.clear();
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final length = _textController.text.characters.length;
    return AlertDialog(
      title: Text(t.dialogs.messageInput.title),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _textController,
              focusNode: _focusNode,
              keyboardType: TextInputType.multiline,
              maxLines: null,
              autofocus: true,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                TextButton.icon(
                  key: const ValueKey('lotus-message-paste'),
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: _paste,
                  icon: const Icon(Icons.content_paste),
                  label: Text(t.lotus.messageInput.paste),
                ),
                const SizedBox(width: 4),
                if (_textController.text.isNotEmpty)
                  Tooltip(
                    message: t.lotus.messageInput.clear,
                    child: TextButton.icon(
                      key: const ValueKey('lotus-message-clear'),
                      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                      onPressed: _clear,
                      icon: const Icon(Icons.clear),
                      label: Text(t.lotus.messageInput.clear),
                    ),
                  ),
                const Spacer(),
                Text(
                  t.lotus.messageInput.characters(n: length),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            if (_clipboardEmpty)
              Semantics(
                liveRegion: true,
                child: Text(
                  t.lotus.messageInput.clipboardEmpty,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(),
          child: Text(t.general.cancel),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
          ),
          onPressed: () => context.pop(_textController.text),
          child: Text(t.general.confirm),
        ),
      ],
    );
  }
}
