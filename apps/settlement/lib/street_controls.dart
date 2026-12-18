part of 'main.dart';

extension _StreetControls on _LandscapePageState {
  void putDownBrush() {
    cancelGesture();
    changeTools(() {
      brushArmed = false;
      game.inspectMode = false;
      game.clearInspection();
    });
  }

  void toggleSelection() {
    game.clearPreview();
    changeTools(() {
      game.selection = game.selection == null
          ? BuildSelection(colony, tool)
          : null;
    });
  }

  void confirmSelection() {
    final draft = game.selection;
    if (draft == null || !identical(draft.town, colony)) return;
    if (!draft.prepare()) {
      game.clearPreview();
      tell('The plan changed. Check the remaining tiles before confirming.');
      return;
    }
    game.selection = null;
    finishGesture();
  }

  void updateSelection(Cell from, Cell to, {bool tap = false}) {
    final draft = game.selection!;
    if (tap) {
      draft.toggle(to);
    } else {
      draft.addRow(from, to);
    }
    if (draft.stroke.firstInvalid case final problem? when !reportedInvalid) {
      reportedInvalid = true;
      game.invalid(problem.cell, problem.message);
    }
    game.clearPreview();
    changeTools(() {});
  }

  void rememberOrders(int first) {
    if (colony.construction.orders.length > first) {
      lastPlan = PlannedGroup(colony, first);
    }
  }

  void undoPlans() {
    final group = lastPlan;
    if (group == null || !identical(group.town, colony)) return;
    final count = group.remaining.length;
    if (count == 0) return;
    final amount = group.cancel();
    lastPlan = null;
    reviewOrder = null;
    game.clearPreview();
    if (save()) {
      tell(
        '$count ${count == 1 ? 'plan' : 'plans'} cancelled · ${shortCoins(amount)} coins returned.',
      );
    }
    focus.requestFocus();
  }

  void cancelPlan(ConstructionOrder order) {
    final board = colony.construction;
    final cell = order.intent.cell;
    reviewOrder = null;
    if (!identical(board.orderAt(cell), order) || !board.cancelAt(cell)) {
      tell('This order has already left the queue.');
      return;
    }
    game.clearPreview();
    if (save()) {
      tell(
        'Plan cancelled · ${shortCoins(order.intent.price)} coins returned.',
      );
    }
    focus.requestFocus();
  }

  void showRecords(bool open) {
    cancelGesture();
    changeTools(() => recordsVisible = open);
  }

  Future<void> showTownAction(String action) async {
    if (game.selection?.stroke.changed.isNotEmpty == true) {
      tell('Confirm or cancel the selected sites first.');
      return;
    }
    if (action == 'inbox') {
      final panel = townChronicle(const SizedBox.shrink());
      final notices = panel.notices;
      if (notices.isEmpty) {
        tell('No letters yet. New offers will appear here.');
      } else {
        await panel.openNoticeboard(context, notices);
      }
    } else if (action == 'chronicle') {
      showRecords(true);
    } else if (action == 'inspect') {
      toggleInspection();
    } else if (action == 'town' || action == 'build' || action == 'treasury') {
      setMenuOpen(true);
      game.showModalBackdrop(true);
      game.discoveryVisible = true;
      Object? choice;
      try {
        choice = await showDialog<Object>(
          context: context,
          builder: (context) => switch (action) {
            'town' => TownMenu(region),
            'build' => BuildCatalogueDialog(region, game.art),
            _ => treasuryPanel(context),
          },
        );
      } finally {
        if (mounted) {
          game.showModalBackdrop(false);
          setMenuOpen(false);
        }
      }
      if (!mounted) return;
      if (choice is Tool) select(choice);
      if (choice is String) await showTownAction(choice);
    } else {
      await menu(action);
    }
  }

  Widget treasuryPanel(BuildContext context) {
    final c = colony;
    final reserved = c.construction.orders.fold(
      0,
      (n, o) => n + o.intent.price,
    );
    return ShelfDialog(
      title: 'Treasury',
      sprite: 'coin',
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${Rules.coins(session.money)} coins available',
              style: const TextStyle(color: shelfGold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            for (final (label, amount) in [
              ('Productive work', c.workEarned),
              ('Market visits', c.tradeEarned),
              ('Visiting merchants', c.visitorEarned),
              ('Grants', c.grantEarned),
              ('Frontier finds', region.frontierCoins(region.activeId)),
              if (c.civicSpent > 0) ('Civic support', -c.civicSpent),
              if (c.visitorSpent > 0) ('Encores', -c.visitorSpent),
              if (reserved > 0) ('Reserved for plans', reserved),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(child: Text(label)),
                    Text(
                      '${Rules.coins(amount)} coins',
                      style: const TextStyle(color: Color(0xffdaebbd)),
                    ),
                  ],
                ),
              ),
            const Divider(height: 24),
            const Text(
              'Residents earn money by working and shopping. Unfinished plans can be cancelled for a refund.',
            ),
          ],
        ),
      ),
      footer: Align(
        alignment: Alignment.centerRight,
        child: ShelfButton(
          'Back to town',
          () => Navigator.pop(context),
          primary: true,
        ),
      ),
    );
  }

  Widget planningTray(BrushStroke? stroke) {
    final selection = game.selection;
    final selecting = selection != null;
    final plan = stroke ?? selection?.stroke;
    final brush = plan?.tool ?? tool;
    final count = plan?.changed.length ?? 0;
    final lost = plan == null ? 0 : newlyCutOff(plan);
    final price = plan?.price ?? 0;
    final busy = mapPress?.painting == true;
    final charge = price > 0 ? '${shortCoins(price)} coins' : 'Free';
    final warning = lost > 0
        ? '$lost ${lost == 1 ? 'home loses' : 'homes lose'} road access.'
        : plan?.firstInvalid?.message;
    final action = switch (brush) {
      Tool.remove => 'Remove',
      Tool.clear => 'Clear',
      _ => 'Plan',
    };
    final detail =
        warning ??
        (selecting
            ? count > 0
                  ? 'Tap a marked tile to drop it.'
                  : 'Mark separate tiles or drag a row.'
            : busy
            ? 'Release to plan · Escape cancels.'
            : brush == Tool.bridge
            ? 'Drag from one bank to the other.'
            : brush == Tool.remove
            ? 'Tap or drag across buildings and roads.'
            : brush == Tool.clear
            ? 'Clear woodland or marsh beside a connected road.'
            : 'Drag a row or tap a tile.');
    final canUndo = lastPlan?.remaining.isNotEmpty == true;
    return ShelfTray(
      leading: BuildThumbnail(brush, game.art, size: 24),
      title: count > 0
          ? '${brush.label} × $count · $charge'
          : '${brush.label} · ${toolCost(brush, session.unlimited, scale: session.costScale)}',
      detail: detail,
      warning: warning != null,
      actions: [
        if (selecting && count > 0) ...[
          ShelfButton('Cancel', toggleSelection),
          ShelfButton('$action $count', confirmSelection, primary: true),
        ] else ...[
          if (!selecting && canUndo && !busy)
            ShelfButton(
              'Undo',
              undoPlans,
              hint: 'Cancel unfinished work from the last stroke',
            ),
          if (brush != Tool.bridge && brushArmed)
            ShelfButton(
              selecting ? 'Paint' : 'Select',
              toggleSelection,
              selected: selecting,
              hint: selecting
                  ? 'Plan when you release'
                  : 'Select multiple tiles before planning',
            ),
          ShelfButton('Done', putDownBrush, primary: true),
        ],
      ],
    );
  }

  Widget bottomTools() {
    final order = reviewOrder;
    if (order != null && colony.construction.orders.contains(order)) {
      final price = order.intent.price;
      return ShelfTray(
        leading: BuildThumbnail(order.intent.tool, game.art, size: 24),
        title: '${order.label} · Planned',
        detail: colony.construction.status(order),
        actions: [
          ShelfButton(
            price > 0 ? 'Refund ${shortCoins(price)}' : 'Cancel plan',
            () => cancelPlan(order),
          ),
          ShelfButton(
            'Keep',
            () => changeTools(() => reviewOrder = null),
            primary: true,
          ),
        ],
      );
    }
    if (game.movingFrom != null) {
      return ShelfTray(
        title: 'Move building · Free',
        detail: preview?.message ?? 'Choose a connected plot.',
        actions: [ShelfButton('Cancel', putDownBrush)],
      );
    }
    if (game.inspection != null) {
      return SizedBox(width: 496, child: ShelfPanel(child: inspectionPanel()));
    }
    if (brushArmed || session.stroke != null) {
      return planningTray(session.stroke);
    }
    if (game.inspectMode) {
      return ShelfTray(
        title: 'Inspect',
        detail: 'Choose a resident or building.',
        actions: [ShelfButton('Done', putDownBrush, primary: true)],
      );
    }
    return BuildShelf(
      region: region,
      art: game.art,
      onSelect: select,
      onBuild: () => showTownAction('build'),
    );
  }

  Widget? streetPrompt() {
    if (!migrationSafe || saveStatus == 'Not saved · export a copy') {
      return ShelfButton('Autosave paused · World files', () => menu('files'));
    }
    if (game.following case final id?) {
      return ShelfButton(
        'Stop following ${colony.actor(id)?.name ?? 'resident'}',
        () {
          game.following = null;
          game.clampCamera();
          changeTools(() {});
        },
      );
    }
    if (game.selection?.stroke.changed.isNotEmpty == true ||
        mapPress?.painting == true) {
      return null;
    }
    final board = colony.construction;
    final project = board.active ?? board.orders.firstOrNull;
    if (project != null) {
      final status =
          '${board.orders.length} planned · ${project.label} ${(project.fraction * 100).floor()}%';
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ShelfButton(status, () {
            game.locate(project.intent.cell);
            changeTools(() => reviewOrder = project);
          }, hint: 'Locate this job and check the refund'),
          if (!brushArmed && lastPlan?.remaining.isNotEmpty == true)
            ShelfButton(
              'Undo',
              undoPlans,
              hint: 'Cancel unfinished work from the last stroke',
            ),
        ],
      );
    }
    if (brushArmed || game.movingFrom != null || game.inspection != null) {
      return null;
    }
    if (region.constructionVersion > 0 &&
        !region.freeBuild &&
        region.towns.length == 1 &&
        (region.charterDistricts.isEmpty ||
            region.active.stage == DevelopmentStage.village)) {
      final guide = OpeningGuide.of(region);
      return ShelfButton(
        'View settlement checklist',
        () => menu('guide'),
        hint: 'View settlement checklist',
        child: Text('Next · ${guide.title}  ›'),
      );
    }
    return null;
  }

  Widget streetControls(int lost) {
    if (recordsVisible) {
      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => showRecords(false),
              child: const ColoredBox(color: Color(0x4409170f)),
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            bottom: 12,
            width: 434,
            child: ShelfPanel(
              child: Column(
                children: [
                  Row(
                    children: [
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          region.active.name,
                          style: const TextStyle(
                            color: shelfGold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      ShelfButton(
                        'Close records',
                        () => showRecords(false),
                        child: const Icon(Icons.close, size: 18),
                      ),
                    ],
                  ),
                  Expanded(child: settlementHud(null, lost)),
                ],
              ),
            ),
          ),
        ],
      );
    }
    final pending = RegionalLetter.pendingInbox(region, region.active);
    final prompt = streetPrompt();
    final quiet = game.inspection == null && game.movingFrom == null;
    return Stack(
      children: [
        Positioned(
          top: 10,
          left: 10,
          right: 10,
          child: TownButtons(
            region,
            pending: pending,
            paused: game.playerPaused,
            onPause: () =>
                changeTools(() => game.playerPaused = !game.playerPaused),
            onSpeed: () => setSpeed(switch (colony.speed) {
              1 => 2,
              2 => 4,
              _ => 1,
            }),
            onAction: showTownAction,
            onChronicle: () => showTownAction('chronicle'),
            onLetters: () => showTownAction('inbox'),
            onTreasury: () => showTownAction('treasury'),
          ),
        ),
        if (prompt != null && colony.incident == null)
          Positioned(
            top: 66,
            left: 10,
            child: ShelfPanel(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: prompt,
            ),
          ),
        Positioned(
          bottom: 12,
          left: 10,
          right: 10,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (notice.isNotEmpty)
                IgnorePointer(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: ShelfPanel(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      child: Text(
                        notice,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: shelfGold, fontSize: 12),
                      ),
                    ),
                  ),
                ),
              bottomTools(),
            ],
          ),
        ),
        if (quiet &&
            !brushArmed &&
            session.stroke == null &&
            reviewOrder == null)
          Positioned(
            right: 12,
            bottom: 12,
            child: ShelfPanel(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ShelfButton(
                    'Zoom in',
                    () => cameraAction(() => game.zoom(1)),
                    child: const Text('+', style: TextStyle(fontSize: 18)),
                  ),
                  ShelfButton(
                    'Zoom out',
                    () => cameraAction(() => game.zoom(-1)),
                    child: const Text('−', style: TextStyle(fontSize: 18)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
