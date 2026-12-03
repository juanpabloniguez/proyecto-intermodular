class WizardFaction {
  const WizardFaction({required this.id, required this.nameEs});

  final String id;
  final String nameEs;

  factory WizardFaction.fromMap(Map<String, Object?> map) {
    return WizardFaction(
      id: map['id']! as String,
      nameEs: map['name_es']! as String,
    );
  }
}

class WizardLore {
  const WizardLore({
    required this.id,
    required this.nameEn,
    required this.nameEs,
    required this.isBasic,
  });

  final String id;
  final String nameEn;
  final String nameEs;
  final bool isBasic;

  factory WizardLore.fromMap(Map<String, Object?> map) {
    return WizardLore(
      id: map['id']! as String,
      nameEn: map['name_en']! as String,
      nameEs: map['name_es']! as String,
      isBasic: map['is_basic']! as int == 1,
    );
  }
}

class WizardSpell {
  const WizardSpell({
    required this.id,
    required this.loreId,
    required this.position,
    required this.nameEn,
    required this.nameEs,
    required this.isSignature,
  });

  final String id;
  final String loreId;
  final int position;
  final String nameEn;
  final String? nameEs;
  final bool isSignature;

  factory WizardSpell.fromMap(Map<String, Object?> map) {
    return WizardSpell(
      id: map['id']! as String,
      loreId: map['lore_id']! as String,
      position: map['position']! as int,
      nameEn: map['name_en']! as String,
      nameEs: map['name_es'] as String?,
      isSignature: map['is_signature']! as int == 1,
    );
  }
}

class WizardKnowledge {
  const WizardKnowledge({required this.lore, required this.selectedSpells});

  final WizardLore lore;
  final List<WizardSpell> selectedSpells;
}

class WizardProfile {
  const WizardProfile({
    required this.id,
    required this.name,
    required this.faction,
    required this.level,
    required this.knowledges,
  });

  final int id;
  final String name;
  final WizardFaction faction;
  final int level;
  final List<WizardKnowledge> knowledges;
}
