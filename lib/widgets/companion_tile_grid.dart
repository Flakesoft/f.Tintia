import 'package:material_ui/material_ui.dart';

/// A Windows 8 / Xbox Companion style tile grid.
///
/// The first tile is rendered as a large 2x2 tile with small tiles filling the
/// space to its right. Any remaining tiles continue in a regular grid.
class CompanionTileGrid extends StatelessWidget {
  final List<Widget> children;

  const CompanionTileGrid({
    super.key,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        final columns = width >= 620
            ? 6
            : width >= 420
                ? 4
                : 3;

        const gap = 4.0;
        final cell = (width - gap * (columns - 1)) / columns;

        if (!cell.isFinite || cell <= 0) {
          return const SizedBox.shrink();
        }

        final big = cell * 2 + gap;
        final sideColumns = columns - 2;
        final smallSlots = sideColumns * 2;
        final availableSmall = children.length - 1;
        final smallCount = availableSmall < smallSlots
            ? availableSmall
            : smallSlots;
        final consumed = 1 + smallCount;
        final rest = children.sublist(consumed);

        final rows = <Widget>[];

        final sideRows = <Widget>[];
        for (var row = 0; row < 2; row++) {
          if (row > 0) {
            sideRows.add(const SizedBox(height: gap));
          }

          final cells = <Widget>[];
          for (var col = 0; col < sideColumns; col++) {
            if (col > 0) {
              cells.add(const SizedBox(width: gap));
            }

            final index = 1 + row * sideColumns + col;
            if (index < 1 + smallCount) {
              cells.add(
                SizedBox(
                  width: cell,
                  height: cell,
                  child: children[index],
                ),
              );
            } else {
              cells.add(
                SizedBox(
                  width: cell,
                  height: cell,
                ),
              );
            }
          }

          sideRows.add(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: cells,
            ),
          );
        }

        rows.add(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: big,
                height: big,
                child: children.first,
              ),
              const SizedBox(width: gap),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: sideRows,
              ),
            ],
          ),
        );

        for (var start = 0; start < rest.length; start += columns) {
          final cells = <Widget>[];
          for (var index = 0; index < columns; index++) {
            if (index > 0) {
              cells.add(const SizedBox(width: gap));
            }

            final tileIndex = start + index;
            cells.add(
              SizedBox(
                width: cell,
                height: cell,
                child: tileIndex < rest.length ? rest[tileIndex] : null,
              ),
            );
          }

          rows.add(const SizedBox(height: gap));
          rows.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: cells,
            ),
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: rows,
        );
      },
    );
  }
}
