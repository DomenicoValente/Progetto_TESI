# BT scritti a mano – base di confronto congelata (T0)

Congelati il 14/12/2026. Questi file sono la **base di confronto** per la sperimentazione dei TBT:
non vanno più modificati. Il file `.gdignore` fa sì che Godot ignori questa cartella
(le copie non vengono importate e non creano conflitti con gli originali).

Il comportamento di un boss dipende da tre cose, per questo sono congelate tutte e tre:
1. l'albero (`.tres`): cosa decide;
2. la scena (`.tscn`): i parametri (ricariche, danni, velocità, regole);
3. lo script comune dei nemici (`nemico.gd`): come esegue le azioni.

| File | Originale nel progetto | MD5 |
|---|---|---|
| boss_katana.tres | ai/trees/boss_katana.tres | 5299a8425f081df049155abcd67277f5 |
| boss_ninja.tres | ai/trees/boss_ninja.tres | dbd20fe00e251c4b96e10cdb5a507420 |
| boss_katana.tscn | personaggi/nemici/boss_katana/boss_katana.tscn | acbff7c77acbdc008f69a4dfe1f6385e |
| boss_ninja.tscn | personaggi/nemici/boss/boss_ninja.tscn | f509f8ef4f4c3c3c053e7e87b0137d99 |
| nemico.gd | personaggi/nemici/ninja_prova/nemico.gd | a133e6e4ea2ebee467f3cd5ad3cb4352 |

Se in futuro `nemico.gd` dovrà cambiare (per esempio per aggiungere la memoria nello stato o la
registrazione dei dati), le modifiche non devono cambiare il comportamento dei due boss:
lo si verifica rigiocando con questi BT e confrontando le azioni.

## Repertorio dei due boss (azioni presenti nel loro BT)
- **Maestro della katana** (livello 2, aggressivo): ATTACCA, AGGIRA, SCHIVA, SCATTO, CATENA_SCATTI,
  VORTICE, ASSALTO, LANCIA, INSEGUI.
- **Maestro Ninja** (livello 1, a distanza): ATTACCA, AGGIRA, SCHIVA, INDIETREGGIA, LANCIA, VENTAGLIO,
  KUNAI_ESPLOSIVO, ASSALTO, RAFFICA_KUNAI (fase 2), INSEGUI, ATTENDI.
