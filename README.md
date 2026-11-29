# MULTIVERSE: INFINITE LEGACY

GDR a turni 2D realizzato con **Godot 4**. Il repository contiene il progetto sorgente e una pipeline GitHub Actions per generare una build Windows.

## Avvio
1. Installa Godot 4.3 o successivo.
2. Clona o scarica il repository.
3. Apri la cartella del progetto in Godot (file `project.godot`).
4. Premi **F6/F5** per avviare.

## Funzioni presenti nel prototipo
- Creazione eroe con origine, potere e difficoltà.
- Combattimento a turni con combo, energia, difesa, status di stordimento e boss a tre fasi.
- Progressione XP/livelli, punti talento e abilità evolutive.
- Inventario, consumabili, rarità, negozio, artefatti e crafting di base.
- Compagni reclutabili, legami e lealtà.
- Atlante dimensionale con esplorazione e ricompense.
- Missione introduttiva, scelte persistenti, reputazione e fazioni.
- Diario, achievement e tre slot di salvataggio più backup locale.

## Build Windows
Ogni push su `main` avvia il workflow **Windows Build**. Il risultato viene pubblicato come artifact scaricabile nella pagina Actions.

## Struttura
- `scripts/`: logica del gioco e combattimento.
- `scenes/`: scene Godot.
- `data/`: cataloghi JSON estendibili.
- `.github/workflows/`: build automatica.

## Nota sul contenuto
Il progetto usa personaggi e archetipi originali nel prototipo e non include illustrazioni ufficiali Marvel, loghi o asset protetti. È possibile estendere il database con contenuti per cui si possiedono i diritti.
