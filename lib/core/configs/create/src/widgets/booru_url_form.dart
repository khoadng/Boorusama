// Package imports:
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../../foundation/clipboard.dart';
import '../types/validator/booru_url_error.dart';
import '../types/validator/booru_url_validator.dart';

class BooruUrlForm extends StatefulWidget {
  const BooruUrlForm({
    required this.onSubmit,
    super.key,
    this.inline = false,
    this.autofocus = false,
  });

  final void Function(String url) onSubmit;
  final bool inline;
  final bool autofocus;

  @override
  State<BooruUrlForm> createState() => _BooruUrlFormState();
}

class _BooruUrlFormState extends State<BooruUrlForm> {
  final _controller = TextEditingController();
  var _input = '';
  var _result = createBooruUri('');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _update(String value) => setState(() {
    _input = value;
    _result = createBooruUri(value);
  });

  Future<void> _paste() async {
    final value = await AppClipboard.paste('text/plain');
    if (value == null || !mounted) return;

    _controller.text = value;
    _update(value);
  }

  void _submit() => _result.fold(
    (_) {},
    (uri) => widget.onSubmit(uri.toString()),
  );

  @override
  Widget build(BuildContext context) {
    final field = KurumiTextFormField(
      controller: _controller,
      validator: (_) => null,
      autocorrect: false,
      autofillHints: const [AutofillHints.url],
      keyboardType: TextInputType.url,
      autofocus: widget.autofocus,
      onChanged: _update,
      onFieldSubmitted: (_) => _submit(),
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      decoration: InputDecoration(
        labelText: context.t.booru.site_url,
        suffixIcon: IconButton(
          iconSize: 20,
          onPressed: _paste,
          icon: const KurumiIcon(KurumiIcons.pasteLegacy),
        ),
      ),
    );

    final onNext = _result.isRight() ? _submit : null;
    final nextLabel = Text(context.t.booru.next_step);

    final message = switch (_messageOf(context)) {
      (:final text, :final isError) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          text,
          style: Kurumi.themeOf(context).textTheme.bodyMedium?.copyWith(
            color: isError
                ? Kurumi.themeOf(context).colorScheme.error
                : Kurumi.themeOf(context).colorScheme.hintColor,
          ),
        ),
      ),
      null => null,
    };

    return widget.inline
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: field),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: onNext,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(Radius.circular(8)),
                        ),
                      ),
                      child: nextLabel,
                    ),
                  ],
                ),
              ),
              ?message,
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              field,
              ?message,
              const SizedBox(height: 12),
              FilledButton(onPressed: onNext, child: nextLabel),
            ],
          );
  }

  ({String text, bool isError})? _messageOf(BuildContext context) =>
      _result.fold(
        (error) => switch (error) {
          BooruUrlError.emptyUrl => (
            text: context.t.booru.site_url_hint,
            isError: false,
          ),
          _ => (text: error.message(context, _input), isError: true),
        },
        (_) => null,
      );
}

extension BooruUrlErrorX on BooruUrlError {
  String message(BuildContext context, String url) => switch (this) {
    BooruUrlError.nullUrl => 'URL is null',
    BooruUrlError.emptyUrl => context.t.booru.validation_empty_url,
    BooruUrlError.invalidUrlFormat =>
      context.t.booru.validation_invalid_url.replaceAll('{0}', url),
    BooruUrlError.notAnHttpOrHttpsUrl =>
      context.t.booru.validation_invalid_http_url.replaceAll('{0}', url),
    BooruUrlError.redundantWww =>
      context.t.booru.validation_redundant_www.replaceAll('{0}', url),
    BooruUrlError.stringHasInbetweenSpaces =>
      context.t.booru.validation_contains_spaces.replaceAll('{0}', url),
  };
}
