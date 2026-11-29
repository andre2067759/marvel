# MULTIVERSE: INFINITE LEGACY

GDR a turni 2D realizzato con **Godot 4.3**. Il repository contiene il progetto sorgente e una pipeline GitHub Actions per generare una build Windows.

## Avvio
1. Installa Godot 4.3 o successivo.
2. Clona o scarica il repository.
3. Apri la cartella del progetto in Godot (file `project.godot`).
4. Premi **F6/F5** per avviare.

## Sistemi implementati
- Creazione dell'eroe con nome, origine, potere e difficoltà; le origini modificano le statistiche iniziali.
- Venti archetipi di potere, con effetti tattici differenti in combattimento.
- Combattimento a turni con combo progressive, finisher specifici per potere, abilità a energia, difesa, kit medici, effetti di stato e intenzioni nemiche.
- Sei archetipi nemici distinti legati alle dimensioni, con statistiche, attacchi e tratti speciali differenti.
- Boss con tre fasi, attacchi progressivamente più pericolosi e attacchi speciali.
- Difficoltà che modifica salute e danni dei nemici.
- Progressione XP/livelli, punti talento e venti archetipi di potere e venti alberi abilità distinti, con tecniche iniziali specifiche, requisiti di livello e bonus permanenti.
- Rifugio operativo con riposo a pagamento per recuperare salute ed energia tra gli scontri.
- Trasformazione con costo in energia e bonus non ripetibile.
- Inventario, consumabili, rarità, negozio e crafting: ogni dimensione fornisce materiali unici per forgiare armi, armature e artefatti.
- Equipaggiamento per arma, armatura e artefatto con ricalcolo dei parametri.
- Compagni reclutabili da catalogo, selezione del compagno attivo, legami, lealtà e dialoghi ramificati con scelte persistenti.
- Ruoli alleati distinti in battaglia: assaltatore, difensore, supporto, arcanista e controllore.
- Atlante dimensionale con portali bloccati fino al livello richiesto, esplorazione e ricompense.
- Campagna in tre atti con scelte persistenti: destino del nucleo, salvataggio del rifugio e tre finali multipli.
- Le vittorie nei combattimenti aggiornano i flag narrativi e sbloccano la progressione delle missioni.
- Missione introduttiva con scelta persistente tra S.H.I.E.L.D., Avengers e percorso indipendente; le scelte assegnano ricompense diverse.
- Bacheca con cinque contratti secondari persistenti: indagini ad Asgard, contrabbando a Knowhere, legami a K'un-Lun, recupero di antimateria e missione post-boss; obiettivi verificabili e ricompense riscattabili in XP, crediti, reputazione e materiali.
- I compagni possono intervenire durante i combattimenti e le loro abilità dipendono dalla lealtà.
- Reputazione, fazioni, diario e achievement sbloccati da progressione, boss, esplorazione, crafting e scelte narrative.
- Otto slot manuali più uno slot di checkpoint automatico dopo combattimenti, esplorazione, progressi missione, cambi squadra e scelte principali, scrittura sicura, validazione dei dati e recupero dalla copia precedente se un file è corrotto.

## Build Windows
Ogni push su `main` avvia il workflow **Windows Build**. La pipeline importa il progetto, valida i cataloghi JSON, controlla gli script, esegue test automatici di gameplay e salvataggio, avvia il gioco in modalità headless, esporta l'eseguibile Windows e pubblica l'artifact nella pagina Actions.

## Struttura
- `scripts/`: logica del gioco e combattimento.
- `scenes/`: scene Godot.
- `scripts/nexus_backdrop.gd`: sfondo procedurale animato con anelli dimensionali, linee energetiche e stelle dinamiche.
- `assets/`: illustrazioni vettoriali originali per protagonista, nemici, boss, alleati e sei dimensioni; vengono mostrate nella centrale, nella scheda eroe, nell'atlante, nella squadra e nei combattimenti.
- Le transizioni tra schermate hanno dissolvenze; prologo, arrivo nei portali e rivelazione del boss usano sequenze cinematografiche animate direttamente in Godot, senza dipendenze da video esterni.
- `data/`: cataloghi JSON estendibili.
- `.github/workflows/`: build automatica.

## Stato del progetto
Il progetto è in sviluppo attivo: le funzioni elencate sono sistemi iniziali giocabili, non una dichiarazione di completamento al 100%. La pipeline include test automatici per origini, equipaggiamento, poteri, progressione, cure, fasi boss, salvataggi e recupero backup. Restano da sviluppare e testare contenuti narrativi estesi, personaggi, missioni ramificate, bilanciamento, grafica e animazioni, oltre a test di gioco approfonditi.

## Nota sul contenuto
Il prototipo usa personaggi, ambientazioni e illustrazioni vettoriali originali. Non include loghi, immagini ufficiali Marvel o asset protetti.
