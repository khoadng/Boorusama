import 'package:material_ui/material_ui.dart';

import '../../icons/icon.dart';
import '../../icons/icons.dart';
import 'pagination.dart';

class PageSelector extends StatefulWidget {
  const PageSelector({
    super.key,
    required this.currentPage,
    this.totalResults,
    this.itemPerPage,
    this.onPrevious,
    this.onNext,
    required this.onPageSelect,
    this.pageInput = true,
    this.showLastPage = false,
    this.maxAccessiblePage,
    this.enableNextButton,
    this.enablePreviousButton,
  });

  final int currentPage;
  final int? totalResults;
  final int? itemPerPage;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final void Function(int page) onPageSelect;
  final bool pageInput;
  final bool showLastPage;
  final int? maxAccessiblePage;
  final ButtonEnableCallback? enableNextButton;
  final ButtonEnableCallback? enablePreviousButton;

  @override
  State<PageSelector> createState() => _PageSelectorState();
}

class _PageSelectorState extends State<PageSelector> {
  @override
  Widget build(BuildContext context) {
    final totalPages = calculateTotalPage(
      widget.totalResults,
      widget.itemPerPage,
    );
    final accessibleTotalPages = calculateAccessibleTotalPages(
      totalPages: totalPages,
      maxAccessiblePage: widget.maxAccessiblePage,
    );
    final visibleLastPage = calculateVisibleLastPage(
      totalPages: totalPages,
      accessibleTotalPages: accessibleTotalPages,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final paginationInfo = calculatePaginationInfo(
          maxWidth: constraints.maxWidth,
          currentPage: widget.currentPage,
          totalResults: widget.totalResults,
          itemPerPage: widget.itemPerPage,
          showLastPage: widget.showLastPage,
          pageInput: widget.pageInput,
          maxAccessiblePage: widget.maxAccessiblePage,
        );

        final showLastPageButton =
            widget.showLastPage &&
            visibleLastPage != null &&
            !paginationInfo.pages.contains(visibleLastPage);

        final paginationContext = PaginationContext(
          currentPage: widget.currentPage,
          totalPages: accessibleTotalPages,
          info: paginationInfo,
        );

        final enableNextButton =
            widget.enableNextButton?.call(paginationContext) ??
            PaginationEnablers.hasNextPage(paginationContext);

        final enablePreviousButton =
            widget.enablePreviousButton?.call(paginationContext) ??
            (widget.onPrevious != null
                ? PaginationEnablers.hasPreviousPage(paginationContext)
                : false);

        return OverflowBar(
          alignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed: !enablePreviousButton ? null : widget.onPrevious,
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              icon: const KurumiIcon(
                KurumiIcons.chevronLeftLegacy,
                size: 32,
              ),
            ),
            ...paginationInfo.pages.map(
              (page) => _PageButton(
                page: page,
                selected: page == widget.currentPage,
                onTap: widget.currentPage != page
                    ? () => widget.onPageSelect(page)
                    : null,
              ),
            ),
            if (widget.pageInput && paginationInfo.pageInputVisible)
              _PageInputBox(
                onSubmit: onSubmit,
              ),
            if (showLastPageButton)
              _PageButton(
                page: visibleLastPage,
                selected: false,
                onTap: () => widget.onPageSelect(visibleLastPage),
              ),
            IconButton(
              onPressed: !enableNextButton ? null : widget.onNext,
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              icon: const KurumiIcon(
                KurumiIcons.chevronRightLegacy,
                size: 32,
              ),
            ),
          ],
        );
      },
    );
  }

  void onSubmit(String value) {
    final lastPage = calculateTotalPage(
      widget.totalResults,
      widget.itemPerPage,
    );
    final accessibleLastPage = calculateAccessibleTotalPages(
      totalPages: lastPage,
      maxAccessiblePage: widget.maxAccessiblePage,
    );
    final pageRaw = int.tryParse(value);
    // if the input is not a number or the page is out of range, clamp it to the last page
    final page =
        pageRaw == null ||
            (accessibleLastPage != null && pageRaw > accessibleLastPage)
        ? accessibleLastPage
        : pageRaw;

    if (page != null) {
      widget.onPageSelect(page);
    }
  }
}

class _PageButton extends StatelessWidget {
  const _PageButton({
    required this.page,
    required this.selected,
    required this.onTap,
  });

  final int page;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final width = estimatePageButtonWidth(page);

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          child: Text(
            '$page',
            maxLines: 1,
            softWrap: false,
            textAlign: TextAlign.center,
            style: selected
                ? const TextStyle(
                    fontWeight: FontWeight.bold,
                  )
                : TextStyle(
                    color: Theme.of(context).colorScheme.outline,
                  ),
          ),
        ),
      ),
    );
  }
}

class _PageInputController extends ValueNotifier<bool> {
  _PageInputController() : super(false);

  void showInput() {
    value = true;
  }

  void hideInput() {
    value = false;
  }
}

class _PageInputBox extends StatefulWidget {
  const _PageInputBox({
    required this.onSubmit,
  });

  final void Function(String value) onSubmit;

  @override
  State<_PageInputBox> createState() => __PageInputBoxState();
}

class __PageInputBoxState extends State<_PageInputBox> {
  final _controller = _PageInputController();
  late var pageInputMode = _controller.value;
  final focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      setState(() {
        pageInputMode = _controller.value;
      });
    });
  }

  @override
  void dispose() {
    super.dispose();
    _controller.dispose();
    focus.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return !pageInputMode
        ? IconButton(
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            onPressed: () {
              _controller.showInput();
              focus.requestFocus();
            },
            icon: const KurumiIcon(KurumiIcons.moreHorizontalLegacy),
          )
        : SizedBox(
            width: 40,
            child: TextField(
              focusNode: focus,
              onTapOutside: (_) => _controller.hideInput(),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 2,
                ),
              ),
              textInputAction: TextInputAction.go,
              // Workaround for iOS to show a submit button with the number keyboard
              keyboardType: Theme.of(context).platform == TargetPlatform.iOS
                  ? TextInputType.numberWithOptions(signed: true)
                  : TextInputType.number,
              onSubmitted: (value) {
                _controller.hideInput();
                widget.onSubmit(value);
              },
            ),
          );
  }
}
