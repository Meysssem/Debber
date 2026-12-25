part of 'store.dart';

extension Inventory on Kitchen {
  void record(Lot lot, String type, int amount, {int? day}) {
    movements.add(
      Movement(
        lot.productId,
        lot.uid,
        lot.name,
        type,
        lot.u,
        amount,
        day ?? today,
      ),
    );
  }

  Map<(String, String), List<Lot>> groupsFor({
    String query = '',
    int category = 0,
    int location = 0,
    int urgency = 0,
  }) {
    final result = <(String, String), List<Lot>>{};
    final ids = suggest(query).map((i) => i.id).toSet();
    final lots = [...stock]
      ..sort((a, b) => (a.expiry ?? 1 << 30).compareTo(b.expiry ?? 1 << 30));
    for (final l in lots) {
      final kind = l.recipe != null ? 6 : ingredientFor(l.name)?.category ?? 3;
      if (category != 0 && category != kind ||
          location > 0 && places[location - 1] != l.place) {
        continue;
      }
      if (!normalized(l.name).contains(normalized(query)) &&
          !ids.contains(l.productId)) {
        continue;
      }
      final days = (l.expiry ?? 1 << 30) - today;
      if (urgency == 1 && (days < 0 || days > 2) ||
          urgency == 2 && days >= 0 ||
          urgency == 3 && l.recipe == null ||
          urgency == 4 && l.expiry != null ||
          urgency == 5 && (l.expiry == null || days <= 2)) {
        continue;
      }
      (result[(l.productId, l.u)] ??= []).add(l);
    }
    return result;
  }

  bool get canUndo => _undo != null;
  bool undo(int expected) {
    if (_undo == null || expected != revision) return false;
    _undo!();
    update();
    return true;
  }

  // La même instance est conservée pour les références de portions réservées.
  void _copyInto(Lot dest, Lot src) {
    dest
      ..name = src.name
      ..q = src.q
      ..u = src.u
      ..place = src.place
      ..bought = src.bought
      ..expiry = src.expiry
      ..confirmation = src.confirmation;
  }

  VoidCallback _checkpoint() {
    final rows = {for (final l in stock) l: l.copy()};
    final paid = [...expenses],
        history = movements.length,
        links = {...associations},
        pending = [...review],
        sample = sampleReview;
    final previousCart = {for (final e in cart.entries) e.key: e.value.copy()},
        selectedItems = {...checks},
        custom = {...edited},
        key = selected;
    final invalid = [...legacy];
    return () {
      rows.forEach(_copyInto);
      stock = rows.keys.toList();
      expenses = paid;
      movements.removeRange(history, movements.length);
      associations
        ..clear()
        ..addAll(links);
      review = pending;
      sampleReview = sample;
      legacy
        ..clear()
        ..addAll(invalid);
      checkLists[key] = selectedItems;
      drafts[key] = previousCart;
      editedLines[key] = custom;
      // Une annulation ne réactive pas une requête déjà envoyée.
      purchaseIds.remove(key);
    };
  }

  Outcome correctPrice(Expense e, int? paid, {bool confirmed = false}) {
    if (!expenses.contains(e) || !Rules.price(paid)) return Outcome.invalid;
    if (!confirmed && rules.highPrice(paid, prefs.people)) {
      return Outcome.confirmationRequired;
    }
    e.paid = paid;
    update();
    return Outcome.applied;
  }

  Lot? lookup(String code, CodeKind kind) {
    if (!validCode(code, kind)) return null;
    final l = associations[codeKey(code, kind)];
    return l == null
        ? null
        : Lot(
            l.name,
            l.q,
            measure: l.u,
            bought: today,
            place: l.place,
            barcode: code,
            codeKind: kind,
          );
  }

  void _associate(Lot l) {
    associations[codeKey(l.barcode!, l.codeKind)] = Lot(
      l.name,
      l.q,
      place: l.place,
      measure: l.u,
      bought: today,
      barcode: l.barcode,
      codeKind: l.codeKind,
    );
  }

  bool changeLink(String key, Lot? l) {
    if (!associations.containsKey(key)) return false;
    if (l == null) {
      associations.remove(key);
    } else {
      if (l.barcode == null ||
          codeKey(l.barcode!, l.codeKind) != key ||
          !validCode(l.barcode!, l.codeKind) ||
          Rules.lotError(l, today) != null ||
          rules.pending(l, prefs.people) ||
          restricted(l.name, prefs)) {
        return false;
      }
      _associate(l);
    }
    update();
    return true;
  }

  Outcome purchase(List<Lot> lines, String token) =>
      addStock(lines, token, purchase: true);
  Outcome addStock(
    List<Lot> lines,
    String token, {
    bool purchase = false,
    bool fromReview = false,
  }) {
    if (operations.contains(token)) return Outcome.duplicate;
    if (token.trim().isEmpty ||
        lines.isEmpty ||
        lines.map((l) => l.uid).toSet().length != lines.length) {
      return Outcome.invalid;
    }
    for (final l in lines) {
      if (l.recipe != null ||
          l.uid.isEmpty ||
          Rules.lotError(l, today) != null ||
          stock.any((old) => old.uid == l.uid) ||
          expenses.any((e) => e.uid == l.uid) ||
          restricted(l.name, prefs) ||
          l.barcode != null && !validCode(l.barcode!, l.codeKind)) {
        return Outcome.invalid;
      }
      if (rules.pending(l, prefs.people)) return Outcome.confirmationRequired;
    }
    final rollback = _checkpoint();
    operations.add(token);
    for (final line in lines) {
      final l = line.copy()..purchased = purchase || line.purchased;
      if (!l.purchased) l.paid = null;
      if (l.barcode != null) _associate(l);
      stock.add(l);
      legacy.removeWhere((e) => e.uid == l.uid);
      record(l, l.purchased ? 'Achat' : 'Inventaire initial', l.q);
      if (l.purchased) {
        expenses.add(Expense(l.name, l.paid, l.bought!, uid: l.uid));
      }
      if (purchase) {
        checks.remove(l.name);
        cart.remove(l.name);
        edited.remove(l.name);
      }
    }
    if (purchase) purchaseIds.remove(selected);
    if (fromReview) {
      review = [];
      sampleReview = false;
    }
    update(undo: rollback);
    return Outcome.applied;
  }

  bool adjust(Lot original, Lot replacement, String action) {
    if (action.trim().isEmpty) {
      return false;
    }
    final isDebit = action.startsWith('Consommé') || action.startsWith('Jeté');
    final removal = action == 'Supprimer une erreur';
    if (!stock.contains(original) ||
        replacement.uid != original.uid ||
        replacement.recipe != original.recipe ||
        replacement.origin != original.origin ||
        Rules.lotError(replacement, today, allowZero: isDebit || removal) !=
            null ||
        (isDebit && replacement.q >= original.q) ||
        removal && replacement.q != 0 ||
        (isDebit || removal) &&
            (replacement.productId != original.productId ||
                replacement.u != original.u) ||
        replacement.productId != original.productId &&
            restricted(replacement.name, prefs) ||
        !isDebit &&
            !removal &&
            replacement.signature != original.signature &&
            rules.pending(replacement, prefs.people) ||
        replacement.q < reserved(original) ||
        timeline(plan, prefs).entries.any(
          (e) =>
              e.value.leftover == original &&
              (replacement.expiry == null || !replacement.valid(e.key ~/ 2)),
        )) {
      return false;
    }
    final rollback = _checkpoint();
    if (original.productId != replacement.productId ||
        original.u != replacement.u) {
      record(original, 'Correction · ancienne fiche', -original.q);
      record(replacement, 'Correction · nouvelle fiche', replacement.q);
    } else {
      record(original, action, replacement.q - original.q);
    }
    final charge = expenses.indexWhere((e) => e.uid == original.uid);
    if (!removal &&
        charge >= 0 &&
        (original.bought != replacement.bought ||
            original.name != replacement.name)) {
      expenses[charge] = Expense(
        replacement.name,
        expenses[charge].paid,
        replacement.bought!,
        uid: original.uid,
      );
    }
    _copyInto(original, replacement);
    if (original.q == 0) stock.remove(original);
    if (removal) expenses.removeWhere((e) => e.uid == original.uid);
    update(undo: rollback);
    return true;
  }
}
