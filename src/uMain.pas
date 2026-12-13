{==============================================================================
  uMain - Hauptfenster von LedPreResistor
==============================================================================
  Zweck:     Verbindet Eingaben, Rechnung und Anzeige. Drei Reiter:
               - Vorwiderstand   (Rechnung in uCalc)
               - Blinkschaltung  (Rechnung in uBlink)
               - Konstantstrom   (Rechnung in uKsq)
               - Wechselstrom    (Rechnung in uAc)
             Gerechnet wird live bei jeder Eingabe.

  Aufbau:    Entwurf A «Labor 2» mit LED-Vorschau:
               links    Eingaben und darunter die LED-Vorschau
               rechts   Schaltplan, vier Resultatkarten, aufklappbarer
                        Rechenweg (mit «Kopieren» und Zeichen-Erklärung)
               oben     Reiterzeile; rechts darin die Symbole
                        ↺ (zurücksetzen), DE/EN, LED-Info (F1), ⓘ (Info)
               unten    Statuszeile und Ko-fi-Knopf
             Es gibt keine Menüleiste; Tastenkürzel: Strg+1/2/3 (Reiter),
             F1 (LED-Info), Strg+Umschalt+C (kopieren).

  Zeichnen:  Fast alles rechts ist selbst gezeichnet (TPaintBox): Schaltpläne
             in uSchematic, uBlinkSchematic, uKsqSchematic, uAcSchematic; die LED in
             uLedView; Farben und Schriften aus uTheme. Alle Masse gelten für
             96 dpi und werden mit Px() auf die Windows-Skalierung
             umgerechnet (100 bis 200 %).

  Texte:     Alle sichtbaren Texte stehen als resourcestring im Abschnitt
             TEXTE und laufen durch _() (uLang). Die englische Übersetzung
             steht in src/lang/en.po.

  Einstel-   Gewählter Reiter, Blinkschaltung und Konstantstromquelle stehen
  lungen:    in LedPreResistor.ini (Abschnitt [Ansicht]), dazu die Version, für die
             das Dankfenster schon kam (DankHinweis).

  Autor:     Elospeed
  Versionen: 2.7  23.11.2026  Reiter «Wechselstrom» (Einfach mit Schutzdiode, Ohne Flackern
                              mit Gleichrichter und Elko)
             2.6  21.11.2026  Ergebniskarten mit Rand unten; kleines Dankfenster einmal pro
                              Version nach der ersten eigenen Eingabe
             2.5.2 17.11.2026 Schaltplan: Gesamtstrom am Pfeil, Strom je Strang bei «k Stränge parallel»;
                              Auslastung bezieht sich auf ⅛ W, wenn ⅛ W reicht
             2.5.1 17.11.2026 Schaltplan: zweiter Strang direkt an der Quelle;
                              Rechenweg Schritt 6: Aufteilung der Leistung LEDs/Widerstand
             2.5  17.11.2026  Schaltplan: LEDs in Reihe und Stränge parallel gezeichnet,
                              Erwärmung als «+X K über Umgebung», Rechenweg je Widerstand
                              Grenzen: höchstens 60 V, 30 LEDs in Reihe, 20 Stränge
             2.4  14.11.2026  Konstantstrom, ohne Menüleiste, Kopieren, Kommentare,
                              dunkles Info-Fenster
             2.3  11.11.2026  Reiter Blinkschaltung
             2.2  09.11.2026  Linux
             2.1  08.11.2026  Englisch
             2.0  29.10.2026  erste Fassung
==============================================================================}
unit uMain;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, ExtCtrls,
  LCLType, Types, uESeries, uColorCode, uCalc, uBlink, uKsq, uAc, uSkalierung, uLang;

{==============================================================================
  KONSTANTEN
==============================================================================}
const
  APP_VER = '2.7';                                       // Programmversion für Titelleiste und Info
  // Obergrenzen für Hobbyschaltungen: Speisung höchstens 60 V (Grenze der
  // Schutzkleinspannung bei Gleichspannung; deckt auch volle 48-V-Akkus mit
  // rund 54 V ab). 30 rote LEDs in Reihe brauchen schon rund 54 V, 20 Stränge
  // à 20 mA ziehen 0,4 A; mehr ist mit Vorwiderständen nicht sinnvoll.
  MAX_U = 60.0;                                          // V, grösste Speisespannung
  MAX_LEDS = 30;                                         // höchstens so viele LEDs in Reihe
  MAX_STRINGS = 20;                                      // höchstens so viele Stränge parallel
  KOFI_URL = 'https://ko-fi.com/elospeed';               // Ko-fi-Seite von Elospeed
  PRIVACY_URL_DE = 'https://elospeed.github.io/LedPreResistor/de/datenschutz.html'; // Datenschutz deutsch
  PRIVACY_URL_EN = 'https://elospeed.github.io/LedPreResistor/privacy.html';        // Datenschutz englisch

{==============================================================================
  HAUPTFENSTER
==============================================================================}
type
  // TFormMain - das Hauptfenster. Oben die Elemente aus uMain.lfm und ihre
  // Ereignisse, unter «private» die eigenen Felder und Hilfsroutinen.
  TFormMain = class(TForm)
    CheckDiode: TCheckBox;                               // NE555: Diode über R2
    CheckSym: TCheckBox;                                 // Multivibrator: symmetrisch 1:1
    LabelSym: TLabel;
    ComboCircuit: TComboBox;                             // Blinkschaltung: NE555 oder Multivibrator
    ComboKsq: TComboBox;                                 // Konstantstrom: LM317 oder zwei Transistoren
    ComboAc: TComboBox;                                  // Wechselstrom: Einfach oder Ohne Flackern
    EditU2: TEdit;                                       // Konstantstrom: Speisespannung bis (V)
    EditStrings: TEdit;                                  // Vorwiderstand: Stränge parallel
    LabelHeadSupply: TLabel;                             // Konstantstrom: Überschrift «Speisung»
    LabelStrings: TLabel;                                // Vorwiderstand: «Stränge parallel»
    LabelStringsUnit: TLabel;                            // Einheit «Stk.» der Stränge
    LabelU2: TLabel;                                     // Konstantstrom: «bis»
    LabelU2Unit: TLabel;                                 // Einheit «V» von «bis»
    ComboConn: TComboBox;                                // NE555: Anschluss der LED
    EditT1: TEdit;                                       // Zeitglied, erstes Feld (R1, R_B1 oder Frequenz)
    EditT2: TEdit;                                       // Zeitglied, zweites Feld (R2, R_B2 oder Tastgrad)
    EditT3: TEdit;                                       // Zeitglied, drittes Feld (C)
    LabelBlinkInfo: TLabel;                              // Blinkschaltung: Takt unter der LED-Vorschau
    LabelConn: TLabel;
    LabelDiode: TLabel;
    LabelHeadLed: TLabel;
    LabelHeadTiming: TLabel;
    LabelT1: TLabel;
    LabelT1Unit: TLabel;
    LabelT2: TLabel;
    LabelT2Unit: TLabel;
    LabelT3: TLabel;
    LabelT3Unit: TLabel;
    PaintMode: TPaintBox;                                // Umschalter «aus Bauteilen / aus Frequenz»
    PaintTabs: TPaintBox;                                // Reiter «Vorwiderstand | Blinkschaltung | Konstantstrom»
    ComboColor: TComboBox;                               // LED-Farbe
    ComboSeries: TComboBox;                              // E-Reihe
    EditI: TEdit;                                        // LED-Strom in mA
    EditN: TEdit;                                        // Anzahl LEDs in Reihe
    EditU: TEdit;                                        // Speisespannung in V
    EditUd: TEdit;                                       // Durchlassspannung in V
    LabelColor: TLabel;
    LabelHeadInputs: TLabel;
    LabelHeadPreview: TLabel;
    LabelI: TLabel;
    LabelIUnit: TLabel;
    PaintKofi: TPaintBox;                                // Ko-fi-Knopf «Kaffee spendieren» unten rechts
    LabelN: TLabel;
    LabelNUnit: TLabel;
    LabelSeries: TLabel;
    LabelU: TLabel;
    LabelUd: TLabel;
    LabelUdUnit: TLabel;
    LabelUUnit: TLabel;
    PaintCards: TPaintBox;                               // vier Resultatkarten
    PaintLed: TPaintBox;                                 // LED-Vorschau
    PaintRechenweg: TPaintBox;                           // Rechenweg (Kopfzeile und Schritte)
    PaintSchematic: TPaintBox;                           // Schaltplan
    PaintStatus: TPaintBox;                              // Statuszeile
    PanelLeft: TScrollBox;                               // rollt, wenn bei 200 % die Höhe nicht reicht
    PanelPreview: TPanel;
    PanelRechenweg: TPanel;
    PanelRight: TPanel;
    PanelStatus: TPanel;
    TimerBlink: TTimer;                                  // schaltet die LED beim Blinken um
    procedure BlinkInputChange(Sender: TObject);
    procedure CircuitChange(Sender: TObject);
    procedure KsqCircuitChange(Sender: TObject);
    procedure AcCircuitChange(Sender: TObject);
    procedure LabelDiodeClick(Sender: TObject);
    procedure LabelSymClick(Sender: TObject);
    procedure PaintModeMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure PaintModePaint(Sender: TObject);
    procedure PaintTabsMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure PaintTabsPaint(Sender: TObject);
    { Reiterzeile: Hand-Zeiger, Hervorhebung und Tooltip der Symbole oben rechts }
    procedure PaintTabsMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure PaintTabsMouseLeave(Sender: TObject);
    procedure ComboColorChange(Sender: TObject);
    procedure ComboDrawItem(Control: TWinControl; Index: Integer; ARect: TRect;
      State: TOwnerDrawState);
    procedure EditKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure EditKeyPress(Sender: TObject; var Key: Char);
    procedure EditMouseWheel(Sender: TObject; Shift: TShiftState;
      WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure InputChange(Sender: TObject);
    procedure KofiClick(Sender: TObject);
    procedure PaintKofiPaint(Sender: TObject);
    procedure PaintKofiMouseEnter(Sender: TObject);
    procedure PaintKofiMouseLeave(Sender: TObject);
    { Symbol ⓘ: Fenster «Über LedPreResistor» }
    procedure AboutClick(Sender: TObject);
    { Link «Datenschutz» im Info-Fenster: Datenschutzerklärung im Browser öffnen }
    procedure PrivacyClick(Sender: TObject);
    { LED-Symbol oder F1: LED-Info im Browser öffnen }
    procedure LedInfoClick(Sender: TObject);
    { Knopf «Kopieren» oder Strg+Umschalt+C: CopyText in die Zwischenablage }
    procedure CopyClick(Sender: TObject);
    { «Kopiert ✓» nach kurzer Zeit wieder zu «Kopieren» machen }
    procedure CopyTimerTimer(Sender: TObject);
    { Tastenkürzel ohne Menü: Strg+1/2/3, F1, Strg+Umschalt+C }
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    { Hand-Zeiger über der Kopfzeile des Rechenwegs }
    procedure PaintRechenwegMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    { Rechenweg auf- oder zuklappen }
    procedure RechenwegToggle(Sender: TObject);
    { Symbol ↺: alle Eingaben auf die Vorgaben zurücksetzen }
    procedure ResetClick(Sender: TObject);
    procedure PaintCardsPaint(Sender: TObject);
    procedure PaintLedPaint(Sender: TObject);
    procedure PaintLedResize(Sender: TObject);
    procedure PaintRechenwegMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure PaintRechenwegPaint(Sender: TObject);
    procedure SchemNoRoom;                               // Hinweis statt zu kleinem Schaltplan
    procedure PaintSchematicPaint(Sender: TObject);
    procedure PaintStatusPaint(Sender: TObject);
    procedure TimerBlinkTimer(Sender: TObject);
  private
    FInput: TCalcInput;                                  // aktuelle Eingaben (SI-Einheiten)
    FRes: TCalcResult;                                   // aktuelles Resultat
    FBands: TBandArray;                                  // Farbringe des Normwerts
    FLedOn: TBitmap;                                     // LED-Bild leuchtend (zwischengespeichert)
    FLedOff: TBitmap;                                    // LED-Bild aus (für das Blinken)
    FLedLit: Boolean;                                    // LED gerade an (beim Blinken wechselnd)
    FBlinkStart: LongWord;                               // Startzeit des Blinkens in ms (BlinkClockMs)
    FFineTimer: Boolean;                                 // feine Timer-Auflösung ist eingeschaltet
    FLedDirty: Boolean;                                  // LED-Bilder müssen neu gerechnet werden
    FKofiHover: Boolean;                                 // Maus ist über dem Ko-fi-Knopf
    FUpdating: Boolean;                                  // Eingaben werden gerade per Code gesetzt
    KofiCaptionShown: string;                            // Text des Ko-fi-Knopfs in der aktuellen Sprache
    FRechenwegOpen: Boolean;                             // Rechenweg aufgeklappt
    FCopyBtn: TRect;                                     // Knopf «Kopieren» in der Kopfzeile des Rechenwegs
    FCopied: Boolean;                                    // kurz «Kopiert» statt «Kopieren» anzeigen
    FCopyTimer: TTimer;                                  // stellt den Knopftext nach dem Kopieren zurück
    FShown: Boolean;                                     // Fenster ist sichtbar (Rechnungen ab jetzt vom Benutzer)
    FDankTimer: TTimer;                                  // wartet nach der ersten Berechnung kurz, bis Ruhe ist
    FDankDone: Boolean;                                  // Dankfenster kam in dieser Sitzung schon (oder nicht nötig)
    FDank: TForm;                                        // Dankfenster (nicht modal)
    FDankBox: TPaintBox;                                 // Zeichenfläche des Dankfensters
    FDankKofi, FDankClose: TRect;                        // Knöpfe im Dankfenster
    FDankHover: Integer;                                 // Maus über: 0 = nichts, 1 = Ko-fi, 2 = Schliessen
    FMode: Integer;                                      // Reiter: 0 = Vorwiderstand, 1 = Blinkschaltung, 2 = Konstantstrom, 3 = Wechselstrom
    FReverse: Boolean;                                   // Blinkschaltung: aus Frequenz und Tastgrad rechnen
    FCircuitShown: TBlinkCircuit;                        // Schaltung, deren Werte in den Feldern stehen
    FReverseShown: Boolean;                              // Richtung, deren Werte in den Feldern stehen
    FBTexts: array[TBlinkCircuit, Boolean, 0..2] of string;  // gemerkte Feldinhalte
    FBInput: TBlinkInput;                                // Eingaben der Blinkschaltung
    FBRes: TBlinkResult;                                 // Resultat der Blinkschaltung
    FBBands1: TBandArray;                                // Farbringe Vorwiderstand LED 1
    FBBands2: TBandArray;                                // Farbringe Vorwiderstand LED 2
    FOnLevel: Double;                                    // Helligkeit der leuchtenden LED (Dauerlicht bei schnellem Takt)
    FTabX: array[0..4] of Integer;                       // Grenzen der Reiter (für Mausklicks)
    FKInput: TKsqInput;                                  // Eingaben der Konstantstromquelle
    FKRes: TKsqResult;                                   // Resultat der Konstantstromquelle
    FAInput: TAcInput;                                   // Eingaben für Wechselstrom
    FARes: TAcResult;                                    // Resultat für Wechselstrom
    FABands: TBandArray;                                 // Farbringe des Widerstands (Wechselstrom)
    FKBands: TBandArray;                                 // Farbringe des Messwiderstands
    FKBandsB: TBandArray;                                // Farbringe von R_B (zwei Transistoren)
    FIco: array[0..4] of TRect;                          // Symbole oben rechts: zurücksetzen, DE, EN, LED-Info, Info
    FIcoHover: Integer;                                  // Symbol unter der Maus (-1 = keins)
    procedure SyncSymmetric;
    procedure SetFineTimer(AOn: Boolean);
    { Sprache wechseln ('de' oder 'en'), merken und alles neu beschriften }
    procedure SetLanguage(const Code: string);
    { Symbole oben rechts in der Reiterzeile zeichnen }
    procedure DrawTabIcons(C: TCanvas; const R: TRect);
    { Symbol an der Stelle X/Y in der Reiterzeile (-1 = keins) }
    function TabIconAt(X, Y: Integer): Integer;
    { alle Beschriftungen in der aktuellen Sprache setzen; Zahlen in den
      Eingabefeldern bekommen das passende Dezimalzeichen }
    procedure ApplyLanguage;
    { Farben und Schriften aus uTheme auf alle Bedienelemente anwenden }
    procedure ApplyTheme;
    { Auswahllisten mit den (übersetzbaren) Texten füllen }
    procedure FillCombos;
    { Eingaben lesen, rechnen und alles neu zeichnen }
    procedure Recalc;
    { Gewählte LED-Farbe }
    function CurrentLed: TLedColor;
    { LED-Bilder für die aktuelle Farbe und Grösse neu rechnen }
    procedure RenderLedBitmaps;
    { Blink-Timer je nach Häkchen und Frequenz einstellen }
    procedure UpdateBlink;
    { Reiter wechseln: 0 = Vorwiderstand, 1 = Blinkschaltung, 2 = Konstantstrom }
    procedure SwitchMode(M: Integer; Save: Boolean);
    { Bedienelemente der linken Spalte je nach Reiter anordnen }
    procedure LayoutLeft;
    { Beschriftung und Einheiten der drei Zeitglied-Felder setzen }
    procedure UpdateTimingLabels;
    { Feldinhalte der Zeitglied-Felder merken bzw. für Schaltung und
      Richtung wieder einsetzen }
    procedure StoreTimingTexts;
    procedure LoadTimingTexts;
    { Blinkschaltung rechnen (läuft bei jeder Eingabe mit) }
    procedure RecalcBlink;
    { Fehlertext zur Blinkschaltung }
    function BlinkStatusText(S: TBlinkStatus): string;
    { Schritte des Rechenwegs der Blinkschaltung }
    function BlinkRechenwegLines: TStringArray;
    { Resultatkarten, Schaltplan und Zusammenfassung der Blinkschaltung }
    procedure PaintBlinkCards;
    procedure PaintBlinkSchematic;
    function BlinkSummary: string;
    { Hinweis-Kästchen und Text der Statuszeile für die Blinkschaltung }
    procedure BlinkStatus(out ChipText, Txt: string; out Sym: Integer; out Fore, Back: TColor);
    { Konstantstrom: rechnen, Fehlertext, Rechenweg, Karten, Schaltplan,
      Statuszeile und Zusammenfassung }
    procedure RecalcKsq;
    { Fehlertext zum Status der Konstantstromquelle }
    function KsqStatusText(S: TKsqStatus): string;
    function KsqRechenwegLines: TStringArray;
    procedure PaintKsqCards;
    procedure PaintKsqSchematic;
    procedure KsqStatus(out ChipText, Txt: string; out Sym: Integer; out Fore, Back: TColor);
    function KsqSummary: string;
    procedure RecalcAc;
    function AcStatusText(S: TAcStatus): string;
    function AcRechenwegLines: TStringArray;
    procedure PaintAcCards;
    procedure PaintAcSchematic;
    procedure AcStatus(out ChipText, Txt: string; out Sym: Integer; out Fore, Back: TColor);
    function AcSummary: string;
    function AcLedVolt: string;
    function AcDiodeName: string;
    { Konstantstrom: Speisespannung als Bereich, z. B. "12 … 14,4 V" }
    function KsqVoltRange: string;
    { Konstantstrom: empfohlenes Bauteil mit Kühlkörper-Angabe }
    function KsqPartText: string;
    { Konstantstrom: Spannung der LEDs als Text, z. B. "2 × 3,2 V" }
    function KsqLedVolt: string;
    { Beschriftungen, die vom Reiter abhängen (Kopfzeile, «von» statt
      «Speisespannung», «LEDS») }
    procedure ModeCaptions;
    { Farbname der LED, z. B. "rot" }
    function LedColorName: string;
    { Höhe des Rechenweg-Bereichs je nach auf-/zugeklappt setzen }
    procedure UpdateRechenwegHeight;
    { beim ersten Anzeigen: zu wenig Platz für die LED-Vorschau prüfen }
    procedure FormShowPlatz(Sender: TObject);
    { LED-Vorschau füllt die linke Spalte bis unten; reicht die Höhe nicht,
      rollt die Spalte (Mindesthöhe der Vorschau) }
    procedure PanelLeftResize(Sender: TObject);
    { Rechenweg zuklappen, wenn das Fenster auf einen kleinen Bildschirm
      begrenzt wurde und die LED-Vorschau sonst verschwindet (200 %) }
    procedure RechenwegZuBeiPlatzmangel(Data: PtrInt);
    { Fehlertext zum Status der Rechnung }
    function StatusText(S: TCalcStatus): string;
    { Farbnamen der Ringe, z. B. "gelb · violett · braun · gold" }
    function BandNames(const B: TBandArray; const Sep: string): string;
    { Name der Normreihe, z. B. "E12" }
    function SeriesName(S: TESeries): string;
    { Schritte des Rechenwegs mit den aktuellen Zahlen }
    function RechenwegLines: TStringArray;
    { Erklärung der Zeichen im Rechenweg des aktuellen Reiters (mit Auszeichnung) }
    function RechenwegLegend: string;
    { Resultat, kompletter Rechenweg und Zeichen-Erklärung als einfacher Text }
    function CopyText: string;
    { Dankfenster: nach der ersten erfolgreichen Berechnung einmal pro neuer Version }
    procedure DankAnstossen;
    procedure DankTimerTimer(Sender: TObject);
    function DankErgebnisOk: Boolean;
    function DankLage(out ALeft, ATop: Integer): Boolean;
    procedure DankZeigen(ALeft, ATop: Integer);
    procedure DankPaint(Sender: TObject);
    procedure DankMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure DankMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure DankKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure DankClose(Sender: TObject; var CloseAction: TCloseAction);
    { Zusammenfassung für die Zwischenablage }
    function ResultSummary: string;
    { Rechnet einen Wert aus 96-dpi-Pixeln auf die aktuelle Bildschirmskalierung um }
    function Px(V: Integer): Integer;
  end;

var
  FormMain: TFormMain;                                   // die einzige Instanz des Hauptfensters

{==============================================================================
  TEXTE (übersetzbar, siehe src/lang/en.po)
==============================================================================}
resourcestring
  rsCaption = 'LedPreResistor · Elospeed %s';
  rsLedRed = 'Rot';
  rsLedYellow = 'Gelb';
  rsLedGreen = 'Grün';
  rsLedBlue = 'Blau';
  rsLedWhite = 'Weiss';
  rsLedInfrared = 'Infrarot';
  rsLedNameRed = 'rot';
  rsLedNameYellow = 'gelb';
  rsLedNameGreen = 'grün';
  rsLedNameBlue = 'blau';
  rsLedNameWhite = 'weiss';
  rsLedNameInfrared = 'Infrarot';
  rsSeriesE12 = 'E12 (±10 %)';
  rsSeriesE24 = 'E24 (±5 %)';
  rsSeriesE96 = 'E96 (±1 %)';
  rsAnode = 'Anode +';
  rsAnodeHint = 'langes Bein';
  rsCathode = 'Kathode −';
  rsCathodeHint1 = 'kurzes Bein,';
  rsCathodeHint2 = 'flache Seite';
  rsFlat = 'flach';
  rsBlack = 'schwarz';
  rsBrown = 'braun';
  rsRed = 'rot';
  rsOrange = 'orange';
  rsYellow = 'gelb';
  rsGreen = 'grün';
  rsBlue = 'blau';
  rsViolet = 'violett';
  rsGrey = 'grau';
  rsWhite = 'weiss';
  rsGold = 'gold';
  rsSilver = 'silber';
  rsSchemLed = 'LED %s';
  rsSchemLedN = '%d × LED %s';
  rsSchemUF = 'U_F = %s';
  rsSchemUFN = 'U_F = %d × %s';
  rsCardStd = 'Normwert (%s)';
  rsCardCurrent = 'Tatsächlicher Strom';
  rsCardCurrentSub = '%s statt ideal %s (Soll %s)';
  rsCardCurrentSubExact = 'Normwert passt genau (Soll %s)';
  rsCardPower = 'Verlustleistung';
  rsCardPowerSub = 'am Widerstand';
  rsCardRating = 'Empfohlene Bauform';
  rsCardRatingSub = '%s wäre zu %s ausgelastet';
  rsCardRatingSubOk = '%s zu %s ausgelastet';
  rsCardRatingNone = '> 1 W';
  rsCardRatingNoneSub = 'zu viel für einen Vorwiderstand';
  rsRechenweg = 'Rechenweg';
  rsTipReset = 'Eingaben zurücksetzen';
  rsTipLang = 'Sprache: Deutsch / English';
  rsTipLedInfo = 'LED-Info: Die Leuchtdiode (F1)';
  rsTipAbout = 'Über LedPreResistor';
  rsCopyBtn = 'Kopieren';
  rsCopiedBtn = 'Kopiert ✓';
  rsCopySteps = 'Rechenweg:';
  rsCopyLegend = 'Zeichen:';
  rsLegendR = 'U_B Speisespannung · U_F Durchlassspannung einer LED · U_R Spannung am Widerstand · R Vorwiderstand · I LED-Strom · P Leistung im Widerstand · R_t_h Wärmewiderstand';
  rsLegendRN = 'U_B Speisespannung · n LEDs in Reihe · U_F Durchlassspannung einer LED · U_R Spannung am Widerstand · R Vorwiderstand · I LED-Strom · P Leistung im Widerstand · R_t_h Wärmewiderstand';
  rsLegend555 = 'U_B Speisespannung · t_H Zeit Ausgang High · t_L Zeit Ausgang Low · f Frequenz · C Zeitkondensator · U_O_U_T Spannung am Ausgang · U_F Durchlassspannung · R Vorwiderstand · I LED-Strom';
  rsLegendMulti = 'U_B Speisespannung · U_F Durchlassspannung · t_1, t_2 Leuchtzeit LED 1 und 2 · k Zeitfaktor · R_B_1, R_B_2 Basiswiderstände · C Kondensator · I_B Basisstrom · I_C Kollektorstrom · β Stromverstärkung';
  rsLegendLM = 'U_B Speisespannung · U_L_E_D Spannung aller LEDs · R Messwiderstand · I LED-Strom · P Leistung · U_m_i_n kleinste Speisespannung';
  rsLegendKT = 'U_B Speisespannung · U_L_E_D Spannung aller LEDs · R_S Messwiderstand · R_B Basiswiderstand · U_B_E Basis-Emitter-Spannung · β Stromverstärkung · P Leistung · U_m_i_n kleinste Speisespannung';
  rsDankTitel = 'Danke!';
  rsDankText = 'Wenn LedPreResistor dir Zeit spart, hilft ein Kaffee, dass es weitergeht.';
  rsDankFuss = 'Freiwillig – das Programm bleibt kostenlos. Dieser Hinweis kommt erst mit der nächsten Version wieder.';
  rsDankSchliessen = 'Schliessen';
  rsHintDatasheet = 'Hinweis: Durchlassspannung und Strom aus dem Datenblatt der verwendeten LED nehmen, die Vorgaben sind nur Richtwerte.';
  rsStep1 = 'Spannung am Widerstand: U_R = U_B − U_F = %s − %s = **%s**';
  rsStep1N = 'Spannung am Widerstand: U_R = U_B − n × U_F = %s − %d × %s = **%s**';
  rsKofi = 'Kaffee spendieren';
  rsNextUp = 'nächster %s-Wert darüber';
  rsExactStd = 'genau ein %s-Wert';
  rsStep2 = 'Idealer Widerstand: R = U_R / I = %s / %s A = **%s** → nächster %s-Wert darüber: **%s**';
  rsStep3 = 'Tatsächlicher Strom: I = %s / %s = **%s**';
  rsStep4 = 'Verlustleistung: P = U_R × I = %s × %s = **%s** → %s zu %s ausgelastet%s → **%s**';
  rsStep4Over50 = ' (> 50 %)';
  rsStep4Over50Next = ' (> 50 %%; %s: %s)';
  rsStep4None = 'Verlustleistung: P = U_R × I = %s × %s = **%s** → mehr als 0,5 W: **Konstantstromquelle oder grössere Bauform**';
  rsStep5 = 'Erwärmung (Schätzung): ΔT ≈ P × R_t_h = %s × %d K/W ≈ **+%d K über Umgebung** (bei %s)';
  rsStatusLoad = 'Auslastung %s';
  rsStatusWarn = '%s: ca. +%d K über Umgebung – %s empfohlen';
  rsStatusOk = '%s: ca. +%d K über Umgebung – reicht';
  rsStatusOkStd = '%s: ca. +%d K über Umgebung (¼ W wäre zu %s ausgelastet)';
  rsStatusNone = '%s: ca. +%d K über Umgebung – Leistung zu gross für einen Vorwiderstand';
  rsStatusTotal = 'Gesamtleistung %s';
  rsErrU = 'Bitte eine Speisespannung über 0 bis %s eingeben (Kleinspannung).';
  rsErrUd = 'Bitte eine Durchlassspannung grösser als 0 eingeben.';
  rsErrI = 'Bitte einen LED-Strom grösser als 0 eingeben.';
  rsErrN = 'Bitte 1 bis %d LEDs in Reihe angeben (ganze Zahl).';
  rsErrUTooLow = 'Die Speisespannung (%s) muss grösser sein als %d × %s = %s.';
  rsErrUTooLowMaxN = ' Abhilfe: höchstens %d LEDs in Reihe oder mehr Spannung.';
  rsErrUTooLowMax1 = ' Abhilfe: 1 LED in Reihe oder mehr Spannung.';
  rsErrUTooLowNoLed = ' Abhilfe: mehr Spannung oder eine LED mit kleinerer Durchlassspannung.';
  rsErrNoStd = 'Kein Normwert gefunden.';
  rsCopyTitle = 'LedPreResistor %s – Vorwiderstand';
  rsCopyInput = 'Speisespannung %s, %d × LED %s mit U_F = %s, Sollstrom %s';
  rsCopyStd = 'Vorwiderstand: %s (%s, %s), berechnet %s';
  rsCopyCurrent = 'Tatsächlicher Strom: %s';
  rsCopyPower = 'Leistung Widerstand: %s, LEDs: %s, gesamt: %s';
  rsCopyRating = 'Empfohlene Bauform: %s (%s zu %s ausgelastet)';
  rsLedInfoFailed = 'Die LED-Info konnte nicht geöffnet werden.';
  { Stränge parallel (Reiter Vorwiderstand) }
  rsLabelStrings = 'Stränge parallel';
  rsErrStrings = 'Bitte 1 bis %d Stränge angeben (ganze Zahl).';
  rsSchemStrings = '%d Stränge parallel, je eigener R';
  rsSchemString1 = 'Strang 1';
  rsSchemString2 = 'Strang 2';
  rsSchemStringN = '… Strang %d';
  rsSchemIString = 'I = %s je Strang';
  rsSchemITotal = 'I = %s gesamt (%d × %s)';
  rsCardCurrentSubStrings = 'je Strang; %d Stränge: gesamt %s';
  rsCardPowerSubStrings = 'je Widerstand (%d Stück)';
  rsStep4Strings = 'Verlustleistung je Widerstand: P = U_R × I = %s × %s = **%s** → %s zu %s ausgelastet%s → **%s**';
  rsStep4NoneStrings = 'Verlustleistung je Widerstand: P = U_R × I = %s × %s = **%s** → mehr als 0,5 W: **Konstantstromquelle oder grössere Bauform**';
  rsStep3Strings = 'Tatsächlicher Strom: I = %s / %s = **%s** je Strang · %d Stränge: gesamt **%s**';
  rsStep6 = 'Aufteilung der Leistung: LEDs **%s (%s)** · Widerstand %s (%s) · gesamt aus der Quelle %s';
  rsStep6Strings = 'Aufteilung der Leistung (alle Stränge): LEDs **%s (%s)** · Widerstände %s (%s) · gesamt %s';
  rsStatusStrings = '(%d Stränge)';
  rsCopyStrings = 'Stränge parallel: %d, jeder mit eigenem Vorwiderstand; Strom gesamt %s';
  rsCopyCurrentStrings = 'Tatsächlicher Strom: %s je Strang';
  rsCopyPowerStrings = 'Leistung je Widerstand: %s; alle Widerstände: %s, alle LEDs: %s, gesamt: %s';
  { Beschriftungen, die im Formular (uMain.lfm) deutsch stehen; sie werden
    in ApplyLanguage zur Laufzeit gesetzt }
  rsHeadInputs = 'EINGABEN';
  rsLabelU = 'Speisespannung';
  rsLabelColor = 'LED-Farbe';
  rsLabelUd = 'Durchlassspannung';
  rsLabelI = 'LED-Strom';
  rsLabelSeries = 'E-Reihe';
  rsLabelN = 'LEDs in Reihe';
  rsUnitN = 'Stk.';
  rsHeadPreview = 'LED-VORSCHAU';
  { Blinkschaltung }
  rsTabResistor = 'Vorwiderstand';
  rsTabBlink = 'Blinkschaltung';
  rsHeadCircuit = 'SCHALTUNG';
  rsHeadTiming = 'ZEITGLIED';
  rsHeadLed = 'LED AM AUSGANG';
  rsHeadLeds = 'LEDS';
  rsCircuit555 = 'NE555 (astabil)';
  rsCircuitMulti = 'Multivibrator (2 Transistoren)';
  rsModeParts = 'aus Bauteilen';
  rsModeFreq = 'aus Frequenz';
  rsModeTimes = 'aus Zeiten';
  rsLabelLed1 = 'LED 1 an';
  rsLabelLed2 = 'LED 2 an';
  rsErrBTimes = 'Bitte für LED 1 und LED 2 Zeiten grösser als 0 eingeben.';
  rsLabelFreq = 'Frequenz';
  rsLabelDuty = 'LED an';
  rsDiode = 'Diode über R2 (unter 50 % an)';
  rsSym = 'Symmetrisch 1:1 (gleich lang an)';
  rsLabelConn = 'Anschluss am Ausgang';
  rsConnGnd = 'nach Masse (leuchtet bei High)';
  rsConnVcc = 'nach +Ub (leuchtet bei Low)';
  rsConnBoth = 'beide (Wechselblinker)';
  rsLed1 = 'LED 1';
  rsLed2 = 'LED 2';
  rsBlinkInfo = '%s · an %s, aus %s';
  rsBlinkInfoMulti = '%s · LED 1: %s, LED 2: %s';
  rsBlinkInfoFast = '%s: zu schnell fürs Auge, wirkt wie Dauerlicht (%s hell)';
  rsBlinkInfoInvalid = 'blinkt, sobald die Werte stimmen';
  rsBCardFreq = 'Blinkfrequenz';
  rsBCardFreqSub = 'Periode %s';
  rsBCardFreqSubAlt = 'Wechselblinker, Periode %s';
  rsBCardFreqFast = 'wirkt wie Dauerlicht';
  rsBCardTimes = 'LED an / aus';
  rsBCardTimesMulti = 'LED 1 / LED 2 an';
  rsBCardDuty = 'Tastgrad (LED an)';
  rsBCardDutySub = 'ohne Diode immer über 50 %';
  rsBCardDutySubDiode = 'mit Diode über R2';
  rsBCardDutySubVcc = 'LED leuchtet bei Low';
  rsBCardBase = 'Basisstrom';
  rsBCardBaseSub = '%s-fach übersteuert (β = %d)';
  rsBCardBaseSubLow = 'nur %s-fach des Nötigen (β = %d)';
  rsBCardRv = 'Vorwiderstand (%s)';
  rsBCardRvSub = '%s · %s → %s';
  rsErrBR1 = 'Bitte R1 grösser als 0 eingeben.';
  rsErrBR2 = 'Bitte R2 grösser als 0 eingeben.';
  rsErrBRB1 = 'Bitte RB1 grösser als 0 eingeben.';
  rsErrBRB2 = 'Bitte RB2 grösser als 0 eingeben.';
  rsErrBC = 'Bitte einen Kondensator grösser als 0 eingeben.';
  rsErrBF = 'Bitte eine Frequenz grösser als 0 eingeben.';
  rsErrBDuty = 'Bitte für «LED an» einen Wert zwischen 0 und 100 % eingeben.';
  rsErrBDiode = 'Ohne Diode ist der Ausgang immer mehr als die Hälfte der Zeit High: Diode über R2 einschalten oder mehr als 50 % wählen.';
  rsErrBUTooLow = 'Die Speisespannung reicht nicht: am Ausgang bleibt %s, die LED braucht %s.';
  rsChipSupply = 'NE555: unter 4,5 V';
  rsWarnSupply = 'Speisespannung %s liegt unter 4,5 V: die CMOS-Version (TLC555, ICM7555) nehmen';
  rsChipBase = 'Basis −%s';
  rsWarnBase = 'Basis wird mit −%s gesperrt, der BC547 verträgt 6 V: die grau gezeichneten 1N4148 einbauen oder Ub senken';
  rsHintBase = 'Tipp: Basis bis −%s gesperrt (BC547: 6 V); läuft meist, geschützt mit den grauen 1N4148';
  rsChipSat = 'Basisstrom knapp';
  rsWarnSat = 'Der Transistor schaltet nicht sicher durch: RB kleiner und dafür C grösser wählen';
  rsChipR1 = 'R1 unter 1 kΩ';
  rsWarnR1 = 'R1 sollte mindestens 1 kΩ haben, sonst wird der Entladetransistor (Pin 7) überlastet';
  rsErrBSupply555 = 'Der NE555 verträgt höchstens 16 V: Speisespannung bis 16 V wählen.';
  rsErrBCurrent555 = 'Der Ausgang des NE555 liefert höchstens 200 mA: LED-Strom bis 200 mA wählen.';
  rsErrBMultiU = 'Der BC547 verträgt höchstens 45 V: Speisespannung bis 45 V wählen.';
  rsErrBMultiI = 'Der BC547 schaltet höchstens 100 mA: LED-Strom bis 100 mA wählen.';
  rsChipRHigh = 'R über 1 MΩ';
  rsWarnRHigh = 'Ein Zeitwiderstand über 1 MΩ: der Leckstrom des Elkos verfälscht die Zeit, lieber C grösser wählen';
  rsChipFast = 'über 50 Hz';
  rsWarnFast = 'Ab etwa 50 Hz sieht das Auge kein Flimmern mehr: die LED wirkt wie Dauerlicht mit weniger Helligkeit (PWM)';
  rsChipOk555 = 'NE555 passt';
  rsChipOkMulti = 'Transistoren schalten sicher';
  rsOkTolerance = 'Elkos haben oft ±20 % Toleranz: die echte Frequenz kann entsprechend abweichen';
  rsMoreHints = ' (+%d weitere)';
  rsBStep555High = 'Ausgang High (Laden über R1 + R2): t_H = ln 2 · (R1 + R2) · C = 0,693 × %s × %s = **%s**';
  rsBStep555HighD = 'Ausgang High (Laden über R1, Diode überbrückt R2): t_H = ln 2 · R1 · C = 0,693 × %s × %s = **%s**';
  rsBStep555Low = 'Ausgang Low (Entladen über R2): t_L = ln 2 · R2 · C = 0,693 × %s × %s = **%s**';
  rsBStep555Rev1 = 'Aus f und C: R1 + 2 · R2 = 1 / (ln 2 · f · C) = 1 / (0,693 × %s × %s) = **%s**';
  rsBStep555Rev1D = 'Aus f und C: R1 + R2 = 1 / (ln 2 · f · C) = 1 / (0,693 × %s × %s) = **%s**';
  rsBStep555Rev2 = 'Aufteilen für %s High: R1 = %s → **%s**, R2 = %s → **%s** (nächste %s-Werte)';
  rsBStepFreq = 'Frequenz: f = 1 / (t_H + t_L) = 1 / %s = **%s** · LED an: **%s**';
  rsBStepFreqRev = 'Mit den Normwerten: t_H = %s, t_L = %s → f = **%s** · LED an: **%s**';
  rsBStepOut = 'Ausgang High: U_O_U_T ≈ U_B − 1,7 V = %s − 1,7 V = **%s** (Spannungsabfall im NE555)';
  rsBStepOutVcc = 'LED nach +U_B: sie leuchtet, wenn der Ausgang Low ist (≈ 0,1 V); an LED und R bleiben %s − 0,1 V';
  rsBStepRv = 'Vorwiderstand: R = (%s − %s) / %s = %s → nächster %s-Wert darüber: **%s** → I = **%s**';
  rsBStepRvBoth = 'Vorwiderstände: LED 1 (nach Masse) **%s**, LED 2 (nach +U_B, Ausgang Low ≈ 0,1 V) **%s** → I = **%s** / **%s**';
  rsBStepMultiK = 'Sprung am Kollektor: ΔU = U_B − U_F − 0,2 V = **%s** → k = ln((U_B − 0,6 V + ΔU) / (U_B − 0,6 V)) = **%s**';
  rsBStepMultiT = 'LED 1 an (T2 gesperrt): t_1 = k · R_B_2 · C = %s × %s × %s = **%s** · LED 2 an: t_2 = k · R_B_1 · C = **%s**';
  rsBStepMultiRev = 'Aus t_1 = %s (LED 1) und t_2 = %s (LED 2): R_B_2 = t_1 / (k · C) = %s → **%s**, R_B_1 = t_2 / (k · C) = %s → **%s** (nächste %s-Werte)';
  rsBStepMultiF = 'Frequenz: f = 1 / (t_1 + t_2) = 1 / %s = **%s** · LED 1 an: **%s**';
  rsBStepMultiBase = 'Basisstrom: I_B = (U_B − 0,6 V) / R_B = %s / %s = **%s** → I_B · β / I_C = **%s-fach** (β = %d)';
  rsBStepMultiRv = 'Vorwiderstand: R = (U_B − U_F − 0,2 V) / I = %s / %s = %s → nächster %s-Wert darüber: **%s** → I = **%s**';
  rsBCopyTitle = 'LedPreResistor %s – Blinkschaltung: %s';
  rsBCopyInput = 'Speisespannung %s, LED %s mit U_F = %s, Sollstrom %s';
  rsBCopyParts = 'Bauteile: %s = %s, %s = %s, C = %s';
  rsBCopyTimes = 'LED an %s, aus %s, Frequenz %s, Tastgrad %s';
  rsBCopyRv = 'Vorwiderstand: %s';
  rsBCopyRv2 = 'Vorwiderstände: LED 1 %s, LED 2 %s';
  rsBCopyTimes2 = 'LED 1 an %s, LED 2 an %s, Frequenz %s, Tastgrad LED 1 %s';
  rsBCardDuty1 = 'Tastgrad (LED 1 an)';
  rsBStepFreq1 = 'Frequenz: f = 1 / (t_H + t_L) = 1 / %s = **%s** · LED 1 an: **%s**';
  rsBStepFreqRev1 = 'Mit den Normwerten: t_H = %s, t_L = %s → f = **%s** · LED 1 an: **%s**';
  rsBCardRvSub2 = '%s / %s · bis %s → %s';
  { Konstantstrom }
  rsTabKsq = 'Konstantstrom';
  rsHeadSupply = 'SPEISESPANNUNG';
  rsLabelFrom = 'von';
  rsLabelTo = 'bis';
  rsKsqLM317 = 'LM317 (Regler, bis 1,5 A)';
  rsKsqTrans = '2 Transistoren (T1 je nach Strom)';
  rsKCardR = 'Messwiderstand (%s)';
  rsKCardRSub = '%s · %s (%s)';
  rsKCardI = 'LED-Strom';
  rsKCardISubL = 'Soll %s; gleich von %s bis %s';
  rsKCardISubLFix = 'Soll %s; bleibt gleich';
  rsKCardISubT = 'Soll %s; −%s je 10 °C wärmer';
  rsKCardLossL = 'Verlust im Regler';
  rsKCardLossT = 'Verlust in T1';
  rsKCardLossSubT = '%s; RB = %s';
  rsKCardNeed = 'Mindestspannung';
  rsKCardNeedSubL = '%s + 1,25 V + 2 V Regler';
  rsKCardNeedSubT = '%s + 0,6 V + 0,6 V an T1';
  rsKPartLM317L = 'LM317L (TO-92) reicht, ohne Kühlkörper';
  rsKPartLM317 = 'LM317 (TO-220) ohne Kühlkörper';
  rsKPartFree = '%s ohne Kühlkörper';
  rsKPartHeatsink = '%s mit Kühlkörper ≤ %s K/W';
  rsKPartTooHot = '%s: zu viel Verlust';
  rsKPartShortHeat = '%s + Kühlkörper ≤ %s K/W';
  rsKStepL1 = 'Der LM317 hält zwischen OUT und ADJ 1,25 V: R = 1,25 V / I = 1,25 V / %s = **%s** → nächster %s-Wert darüber: **%s**';
  rsKStepL2 = 'Tatsächlicher Strom: I = 1,25 V / %s = **%s** · Leistung am R: P = 1,25 V × %s = **%s** → %s';
  rsKStepL3 = 'Mindestspannung: U_m_i_n = %s + 1,25 V + ca. 2 V (Regler) = **%s** → Reserve bei %s: **%s**';
  rsKStepL4 = 'Verlust im Regler: P = (U_B − U_L_E_D − 1,25 V) · I = (%s − %s − 1,25 V) × %s = **%s** → **%s**';
  rsKStepL5 = 'Zum Vergleich ein Vorwiderstand: R = (%s − %s) / %s = %s; bei %s flösse **%s mehr** Strom, der LM317 hält ihn';
  rsKStepL5Fix = 'Aus ADJ fliessen zusätzlich ca. 50 µA durch die LEDs (vernachlässigbar). Der Strom bleibt auch bei schwankender Spannung gleich.';
  rsKStepT1 = 'T2 leitet ab ca. 0,6 V an R_S: R_S = 0,6 V / I = 0,6 V / %s = **%s** → nächster %s-Wert darüber: **%s**';
  rsKStepT2 = 'Tatsächlicher Strom: I = 0,6 V / %s = **%s** · Leistung an R_S: **%s** → %s · U_B_E sinkt um ca. 2 mV/K: pro 10 °C ca. %s weniger';
  rsKStepT3 = 'Basiswiderstand für %s (T1 %s braucht I / β = %s): R_B = (%s − 0,6 V − 0,7 V) / %s = %s → Normwert darunter: **%s**';
  rsKStepT4 = 'Mindestspannung: U_m_i_n = %s + 0,6 V + ca. 0,6 V (T1) = **%s** → Reserve bei %s: **%s**';
  rsKStepT5 = 'Verlust in T1: P = (U_B − U_L_E_D − 0,6 V) · I = (%s − %s − 0,6 V) × %s = **%s** → **%s**';
  rsErrKUTooLow = 'Die Speisespannung (von) %s reicht nicht: die Schaltung braucht mindestens %s.';
  rsErrKCurrent = 'Mehr als 1,5 A schafft weder der LM317 noch der BD139: Strom kleiner wählen.';
  rsKChipOk = 'Konstantstrom passt';
  rsKOkRangeL = 'Mit Vorwiderstand: +%s Strom bei %s, mit dem LM317 bleibt er gleich';
  rsKOkRangeT = 'Mit Vorwiderstand: +%s Strom bei %s, hier nur ca. +%s';
  rsKOkFix = 'Tipp: bei «bis» die höchste Spannung eingeben (Auto z. B. 14,4 V)';
  rsKChipHeat = 'Kühlkörper nötig';
  rsKWarnHeat = '%s verheizt bis %s: Kühlkörper mit höchstens %s K/W, Kühlfahne liegt an %s (isoliert montieren)';
  rsKTabOut = 'OUT';
  rsKTabCollector = 'Kollektor';
  rsKChipTooHot = 'zu viel Verlust';
  rsKWarnTooHot = 'Bis %s Verlust ist zu viel: weniger Spannung, mehr LEDs in Reihe oder kleinerer Strom';
  rsKChipMinLoad = 'unter 10 mA';
  rsKWarnMinLoad = 'Unter ca. 10 mA regelt der LM317 nicht sicher (Mindestlaststrom): lieber die Schaltung mit 2 Transistoren';
  rsErrKVoltL = 'Der LM317 verträgt höchstens 40 V zwischen IN und OUT: bis 40 V wählen oder LM317HV nehmen.';
  rsErrKVoltT = 'T1 verträgt höchstens 45 V (bei Kurzschluss der LEDs liegt alles an T1): bis 45 V wählen.';
  rsKChipBase = 'RB wird warm';
  rsKWarnBase = 'T1 braucht viel Basisstrom: RB (%s) verheizt bis %s, %s nehmen – bei grossem Strom ist der LM317 einfacher';
  rsKChipRPower = 'Mess-R über 1 W';
  rsKWarnRPower = 'Der Messwiderstand verheizt %s: einen Leistungswiderstand (2–5 W) nehmen';
  rsKCopyTitle = 'LedPreResistor %s – Konstantstrom: %s';
  rsKCopyR = 'Messwiderstand: %s (%s, %s), berechnet %s';
  rsKCopyLoss = 'Verlust: %s → %s';
  rsKCopyNeed = 'Mindestspannung: %s';
  rsKCopyRB = 'Basiswiderstand RB: %s (%s)';
  { Wechselstrom }
  rsTabAc = 'Wechselstrom';
  rsLabelTrafo = 'Trafospannung';
  rsAcSimple = 'Einfach (mit Schutzdiode)';
  rsAcBridge = 'Ohne Flackern (mit Elko)';
  rsACardIAvg = 'Mittlerer LED-Strom';
  rsACardIAvgSub = 'Spitze %s; etwa %s der Helligkeit mit %s Gleichstrom';
  rsACardISubB = 'Soll %s; schwankt um ±%s (100 Hz, nicht sichtbar)';
  rsACardPeak = 'Spitzenspannung';
  rsACardPeakSub = '%s × √2; ein Trafo ohne Last liefert oft etwas mehr';
  rsACardDiode = 'Schutzdiode';
  rsACardDiodeSub = 'antiparallel zu den LEDs: Sperrspannung nur %s statt %s';
  rsACardCap = 'Elko';
  rsACardCapSub = 'mindestens %s; Plus an «+» des Gleichrichters';
  rsACardBridge = 'Gleichrichter';
  rsACardBridgeSub = 'oder 4 × %s; am Elko bis %s';
  rsAStepS1 = 'Spitzenspannung: Û = U × √2 = %s × 1,414 = **%s**';
  rsAStepS2 = 'In der Spitze höchstens %s: R = (Û − U_L_E_D) / I = (%s − %s) / %s = %s → nächster %s-Wert darüber: **%s**';
  rsAStepS3 = 'Strom nur in einer Halbwelle, solange mehr als %s anliegen: Spitze Î = **%s**, Mittelwert **%s** (ca. %s von %s)';
  rsAStepS4 = 'Leistung am R über beide Halbwellen (die negative fliesst über D): **%s** → %s';
  rsAStepS5 = 'Schutzdiode D: LEDs vertragen oft nur 5 V Sperrspannung, mit D liegen nur %s an · Strom durch D bis %s → **%s**';
  rsAStepB1 = 'Gleichrichter (2 Dioden im Stromweg): U_D_C = U × √2 − 2 × 0,7 V = %s − 1,4 V = **%s**';
  rsAStepB2 = 'Elko für ca. ±10 %% Stromschwankung: ΔU = 0,2 × (%s − %s) / 1,1 = %s → C = I / (2 × 50 Hz × ΔU) = %s → **%s**';
  rsAStepB3 = 'Mittlere Spannung am Elko: U_D_C − ΔU′ / 2 = %s − %s / 2 = **%s** · Elko-Spannung mindestens 1,25 × %s → **%s**';
  rsAStepB4 = 'R = (%s − %s) / %s = %s → nächster %s-Wert darüber: **%s** → I = **%s**';
  rsAStepB5 = 'Leistung am R: P = %s × %s = **%s** → %s · in den LEDs: %s';
  rsLegendAcS = 'U Trafospannung (Effektivwert) · Û Spitzenspannung · U_L_E_D Spannung aller LEDs · I eingegebener Spitzenstrom · Î Spitzenstrom mit dem Normwert · D Schutzdiode';
  rsLegendAcB = 'U Trafospannung (Effektivwert) · U_D_C Spannung am Elko (Spitze) · ΔU Brummspannung · ΔU′ Brummspannung mit dem Normwert · C Elko · U_L_E_D Spannung aller LEDs · I LED-Strom';
  rsErrAU = 'Bitte eine Trafospannung über 0 bis %s~ eingeben (Kleinspannung).';
  rsErrAUTooLow = 'Trafospannung %s~ reicht nicht für %s an den LEDs: mindestens %s~ nötig oder weniger LEDs (höchstens %d).';
  rsErrAUTooLowN = 'Trafospannung %s~ reicht nicht für %s an den LEDs: weniger LEDs in Reihe (höchstens %d).';
  rsErrAUTooLow1 = 'Trafospannung %s~ reicht nicht für %s an den LEDs: mindestens %s~ nötig.';
  rsErrACurrent = 'Mehr als 1 A ist für diese Schaltungen zu viel: Strom kleiner wählen.';
  rsAChipOk = 'Schaltung passt';
  rsAOkSimple = 'Flackert sichtbar (50 Hz) und leuchtet schwächer: für volle Helligkeit «Ohne Flackern» wählen';
  rsAOkBridge = 'Kein sichtbares Flackern; Elko richtig herum einbauen (Plus an «+»)';
  rsAChipRPower = 'Leistungs-R nötig';
  rsAWarnRPower = 'R verheizt %s (vor allem in der negativen Halbwelle): Bauform %s nehmen oder den Strom kleiner wählen';
  rsAChipBigCap = 'grosser Elko';
  rsAWarnBigCap = 'Der Elko wird sehr gross (%s): kleinerer Strom, weniger LEDs in Reihe oder mehr Trafospannung helfen';
  rsACopyTitle = 'LedPreResistor %s – Wechselstrom: %s';
  rsACopyInput = 'Trafospannung %s~, %d × LED %s mit U_F = %s, Strom %s';
  rsACopyISimple = 'LED-Strom: Spitze %s, Mittelwert %s';
  rsACopyDiode = 'Schutzdiode antiparallel zu den LEDs: %s';
  rsACopyCap = 'Elko: %s, mindestens %s';
  rsACopyBridge = 'Gleichrichter: %s (oder 4 × %s)';
  rsACopyPower = 'Leistung am Widerstand: %s → %s';
  rsErrAAlsoCurrent = ' Dann zusätzlich den Spitzenstrom auf höchstens %s senken (Rückstrom durch die Schutzdiode).';
  rsAWarnDim3 = 'Nur %s der Helligkeit: weniger LEDs in Reihe';
  rsAWarnDim4 = 'Nur %s der Helligkeit: mehr Trafospannung';
  rsAOkSimple2 = 'Flackert sichtbar (50 Hz) und leuchtet schwächer; für «Ohne Flackern» reicht die Trafospannung nicht';
  rsErrARev2 = 'In der negativen Halbwelle flössen %s durch die Schutzdiode (zulässig höchstens %s): Spitzenstrom auf höchstens %s senken.';
  rsErrAUTooLow42 = 'Trafospannung %s~ reicht nicht für %s an den LEDs: auch mit %s~ nur weniger LEDs (höchstens %d).';
  rsAWarnDim2 = 'Nur %s der Helligkeit: «Ohne Flackern» wählen';
  rsAWarnDim1 = 'Nur %s der Helligkeit: mehr Trafospannung oder «Ohne Flackern» wählen';
  rsAWarnRPowerB = 'R verheizt %s: Bauform %s nehmen, mehr LEDs in Reihe oder weniger Trafospannung';
  rsErrAUTooLowMax = 'Für %s an den LEDs reichen auch %s~ nicht: LEDs mit kleinerer Durchlassspannung wählen.';
  rsErrAUMax = 'Höchstens %s~ (Kleinspannung): Netzspannung nie direkt an eine LED-Schaltung anschliessen.';
  rsErrARev = 'In der negativen Halbwelle flössen %s durch die Schutzdiode (zulässig höchstens %s): Spitzenstrom auf höchstens %s senken oder «Ohne Flackern» wählen.';
  rsAChipDim = 'sehr dunkel';
  rsAWarnDim = 'Nur %s der Helligkeit: weniger LEDs in Reihe oder «Ohne Flackern» wählen';
  rsLabelIPeak = 'Spitzenstrom';
  rsSchemBridgeAlt = 'oder 4 × %s';
  rsSchemNoRoom = 'Zu wenig Platz für den Schaltplan: Rechenweg zuklappen';
  rsPrivacy = 'Datenschutz';
  rsAbout = 'LedPreResistor %s' + LineEnding + 'Vorwiderstand für LEDs berechnen.' + LineEnding + LineEnding +
    '© 2026 Elospeed – freie Software (MIT-Lizenz)' + LineEnding +
    'Neuauflage der Freeware «LED Pre-Resistor» von 2004.';

implementation

uses
  Math, Clipbrd, LCLIntf, Dialogs, IniFiles, uTheme, uFormat, uLedView, uSchematic, uRichText,
  uLedInfo, uKofiButton, uBlinkSchematic, uKsqSchematic, uAcSchematic, uSmooth{$IFDEF WINDOWS}, MMSystem{$ENDIF};

{$R *.lfm}

{------------------------------------------------------------------------------
  ElkoVoltText
------------------------------------------------------------------------------
  Spannungsfestigkeit für einen Elko (ab 1 µF): nächste übliche Nennspannung
  mit mindestens 20 % Reserve über U_B, z. B. bei 12 V «22 µF/16 V». Unter
  1 µF (Keramik/Folie, meist 50 V und mehr) und ohne gültige Spannung leer.
  Parameter: C - Kapazität in F
             U - Speisespannung in V
------------------------------------------------------------------------------}
function ElkoVoltText(C, U: Double): string;
const
  ELKO_VOLTS: array[0..8] of Double = (6.3, 10, 16, 25, 35, 50, 63, 80, 100);  // übliche Nennspannungen
var
  I: Integer;                                            // Index in ELKO_VOLTS
begin
  Result := '';
  if (C < 1e-6 * 0.999) or not (U > 0) then Exit;
  for I := Low(ELKO_VOLTS) to High(ELKO_VOLTS) do
    if ELKO_VOLTS[I] >= U * 1.2 then
      Exit('/' + FormatNum(ELKO_VOLTS[I], 1, 0) + ' V');
end;

{------------------------------------------------------------------------------
  ExactStd
------------------------------------------------------------------------------
  Rechenweg: Ist der ideale Widerstand schon genau ein Normwert (z. B.
  2,4 V / 20 mA = 120 Ω), heisst es «genau ein E12-Wert: 120 Ω» statt
  «nächster E12-Wert darüber: 120 Ω».
  Parameter: Line  - fertige Zeile
             Ser   - Name der Reihe, z. B. «E12»
             Ideal - berechneter Widerstand in Ω
             Std   - gewählter Normwert in Ω
------------------------------------------------------------------------------}
function ExactStd(const Line, Ser: string; Ideal, Std: Double): string;
begin
  Result := Line;
  if (Std > 0) and (Abs(Ideal - Std) <= 1e-6 * Std) then
    Result := StringReplace(Line, Format(_(rsNextUp), [Ser]), Format(_(rsExactStd), [Ser]), []);
end;

{------------------------------------------------------------------------------
  BaseSubText
------------------------------------------------------------------------------
  Zweite Zeile der Karte «Basisstrom»: ab 1-fach «1,9-fach übersteuert», darunter
  «zu wenig: nur 0,7-fach des Nötigen», damit niemand einen zu kleinen
  Basisstrom als «übersteuert» liest.
  Parameter: Overdrive - I_B · β / I_C
------------------------------------------------------------------------------}
function BaseSubText(Overdrive: Double): string;
begin
  if Overdrive < 1 then
    Result := Format(_(rsBCardBaseSubLow), [FormatNum(Overdrive, 1, 1), Round(BJT_BETA)])
  else
    Result := Format(_(rsBCardBaseSub), [FormatNum(Overdrive, 1, 1), Round(BJT_BETA)]);
end;

{------------------------------------------------------------------------------
  CurrentSubText
------------------------------------------------------------------------------
  Zweite Zeile der Karte «Tatsächlicher Strom» bzw. «LED-Strom»: welcher
  Normwert statt des idealen Werts eingesetzt ist und welcher Strom gewollt
  war, z. B. «100 Ω statt ideal 90 Ω (Soll 20,0 mA)». So liest niemand
  den Sollstrom als tatsächlichen Strom.
  Parameter: R     - eingesetzter Normwert in Ω
             RCalc - idealer (berechneter) Wert in Ω
             I     - Sollstrom in A
------------------------------------------------------------------------------}
function CurrentSubText(R, RCalc, I: Double): string;
begin
  if FormatOhm(R) = FormatOhm(RCalc) then
    Result := Format(_(rsCardCurrentSubExact), [FormatMilliAmp(I)])
  else
    Result := Format(_(rsCardCurrentSub), [FormatOhm(R), FormatOhm(RCalc), FormatMilliAmp(I)]);
end;

{==============================================================================
  HILFSFUNKTIONEN UND EINSTELLUNGEN
==============================================================================}
const
  { Kürzeste An- oder Aus-Zeit, die die Vorschau noch sauber blinken kann.
    Beim Blinken läuft der Timer mit feiner Auflösung (1 ms statt etwa
    16 ms) und meldet sich etwa alle 10 ms. Der Bildschirm zeigt bei 60 Hz
    ein Bild alle 16,7 ms, jede Phase kann darum um ein Bild länger oder
    kürzer erscheinen. Ab 50 ms (bei 50 % Tastgrad 10 Hz) fällt das kaum
    auf; bei kürzeren Phasen stockt das Blinken sichtbar (unter Windows
    ab etwa 12 Hz beobachtet). Kürzere Zeiten zeigt die Vorschau als
    gedimmtes Dauerlicht mit der Helligkeit des Tastgrads. }
  BLINK_ANIM_MIN_PHASE = 0.05;                            // s, kürzeste angezeigte Phase der Vorschau (kurzes Aufblitzen)

{------------------------------------------------------------------------------
  BlinkClockMs
------------------------------------------------------------------------------
  Laufende Zeit in ms mit feiner Auflösung. GetTickCount64 springt unter
  Windows nur in Schritten von etwa 16 ms, timeGetTime ist bei
  eingeschalteter feiner Auflösung auf 1 ms genau. Gerechnet wird nur mit
  Differenzen in 32 Bit, darum stört der Überlauf nach 49 Tagen nicht.
------------------------------------------------------------------------------}
function BlinkClockMs: LongWord;
begin
  {$IFDEF WINDOWS}
  Result := timeGetTime;
  {$ELSE}
  Result := LongWord(GetTickCount64);
  {$ENDIF}
end;

const
  // Einstellungen in LedPreResistor.ini, Abschnitt [Ansicht]
  INI_SECTION_VIEW = 'Ansicht';                          // Abschnitt
  INI_KEY_TAB = 'Reiter';                                // zuletzt gewählter Reiter (0 ... 3)
  INI_KEY_CIRCUIT = 'Schaltung';                         // Blinkschaltung (0 = NE555, 1 = Multivibrator)
  INI_KEY_KSQ = 'Konstantstrom';                         // 0 = LM317, 1 = zwei Transistoren
  INI_KEY_AC = 'Wechselstrom';                           // 0 = Einfach, 1 = Ohne Flackern
  INI_KEY_THANKS = 'DankHinweis';                        // Version, für die das Dankfenster schon kam
  { Das Dankfenster erscheint einmal pro neuer Haupt- oder Unterversion
    (2.7 = 207). Bei 2.8 auf 208 erhöhen, bei Fehlerbehebungen (2.7.1) nicht. }
  THANKS_VERSION = 207;

{------------------------------------------------------------------------------
  ReadViewSetting
------------------------------------------------------------------------------
  Zahl aus der Einstellungsdatei lesen (Fehler: Vorgabe)
------------------------------------------------------------------------------}
function ReadViewSetting(const Key: string; Default: Integer): Integer;
var
  Ini: TIniFile;                                         // Einstellungen
begin
  Result := Default;
  try
    Ini := TIniFile.Create(IniFileName);
    try
      Result := Ini.ReadInteger(INI_SECTION_VIEW, Key, Default);
    finally
      Ini.Free;
    end;
  except
    Result := Default;
  end;
end;

{------------------------------------------------------------------------------
  WriteViewSetting
------------------------------------------------------------------------------
  Zahl in die Einstellungsdatei schreiben (Fehler werden still übergangen,
  z. B. bei einem schreibgeschützten Ordner)
------------------------------------------------------------------------------}
procedure WriteViewSetting(const Key: string; Value: Integer);
var
  Ini: TIniFile;                                         // Einstellungen
begin
  try
    ForceDirectories(ExtractFilePath(IniFileName));
    Ini := TIniFile.Create(IniFileName);
    try
      Ini.WriteInteger(INI_SECTION_VIEW, Key, Value);
    finally
      Ini.Free;
    end;
  except
  end;
end;

const
  { Vorgaben der Zeitglied-Felder je Schaltung und Richtung:
    vorwärts R1/R_B1 in kΩ, R2/R_B2 in kΩ, C in µF;
    rückwärts Frequenz in Hz, LED an in %, C in µF (NE555) bzw.
    Zeit LED 1 und LED 2 in s, C in µF (Multivibrator) }
  BLINK_DEFAULTS: array[TBlinkCircuit, Boolean, 0..2] of string = (
    (('1', '68', '10'), ('1', '55', '10')),
    (('33', '33', '22'), ('0,5', '0,5', '22')));

  { Normwerte für Pfeiltasten und Mausrad: E12 für Widerstände, E6 für Kondensatoren }
  E6_DIGITS: array[0..5] of Integer = (10, 15, 22, 33, 47, 68);

{------------------------------------------------------------------------------
  StepStd
------------------------------------------------------------------------------
  nächster Wert der Reihe (Ziffern Digits, zweistellig) über bzw. unter V
------------------------------------------------------------------------------}
function StepStd(V: Double; Up: Boolean; const Digits: array of Integer): Double;
var
  E, I: Integer;                                         // Zehnerpotenz und Index
  W: Double;                                             // Kandidat
begin
  if not (V > 0) then
    Exit(Digits[0] / 10);
  if Up then
  begin
    for E := Floor(Log10(V)) - 1 to Floor(Log10(V)) + 2 do
      for I := 0 to High(Digits) do
      begin
        W := Digits[I] * IntPower(10, E - 1);
        if W > V * (1 + 1e-9) then Exit(W);
      end;
  end
  else
    for E := Floor(Log10(V)) + 1 downto Floor(Log10(V)) - 2 do
      for I := High(Digits) downto 0 do
      begin
        W := Digits[I] * IntPower(10, E - 1);
        if W < V * (1 - 1e-9) then Exit(W);
      end;
  Result := V;
end;

{------------------------------------------------------------------------------
  KeepUnits
------------------------------------------------------------------------------
  Ersetzt den Leerschlag zwischen Zahl und Einheit durch einen geschützten
  Leerschlag (U+00A0). So bricht der Untertext einer Karte nie zwischen
  «20,0» und «mA» oder zwischen «½» und «W» um.
  Parameter: S - Text (UTF-8)
  Rückgabe:  Text mit geschützten Leerschlägen nach Ziffern, ¼ und ½
------------------------------------------------------------------------------}
function KeepUnits(const S: string): string;
var
  I: Integer;                                            // Position im Text
  Prev: Boolean;                                         // davor steht eine Ziffer, ¼, ½ oder ⅛
begin
  Result := '';
  for I := 1 to Length(S) do
  begin
    Prev := (I > 1) and ((S[I - 1] in ['0'..'9']) or
      ((I > 2) and (S[I - 2] = #$C2) and (S[I - 1] in [#$BC, #$BD, #$BE])) or  // ¼ ½ ¾ = C2 BC/BD/BE
      ((I > 3) and (S[I - 3] = #$E2) and (S[I - 2] = #$85)));          // ⅛ = E2 85 9B (Brüche U+2150..)
    // Leerzeichen vor und nach «→» und «=» ebenfalls schützen («157,4 mW → ½ W», «β = 100»)
    if (S[I] = ' ') and (((I + 3 <= Length(S)) and (Copy(S, I + 1, 3) = '→')) or
       ((I > 3) and (Copy(S, I - 3, 3) = '→')) or
       ((I < Length(S)) and (S[I + 1] = '=')) or ((I > 1) and (S[I - 1] = '='))) then
      Result := Result + #$C2#$A0
    else if (S[I] = ' ') and Prev and (I < Length(S)) and not (S[I + 1] in ['0'..'9', ' ']) then
      Result := Result + #$C2#$A0                         // geschützter Leerschlag
    else
      Result := Result + S[I];
  end;
end;

{------------------------------------------------------------------------------
  DrawCardSub
------------------------------------------------------------------------------
  Untertext einer Karte mit Zeilenumbruch, immer 8 pt (lesbar). Die Texte
  sind so kurz gehalten, dass sie bei 100 bis 200 % in zwei Zeilen passen;
  Details stehen im Rechenweg.
  Parameter: C    - Zeichenfläche (Schriftname und Farbe schon gesetzt)
             Area - verfügbarer Bereich
             S    - Text (mit geschützten Leerzeichen, siehe KeepUnits)
------------------------------------------------------------------------------}
procedure DrawCardSub(C: TCanvas; Area: TRect; const S: string);
var
  TS: TTextStyle;                                        // Textausrichtung mit Zeilenumbruch
begin
  C.Font.Size := 8;
  TS := C.TextStyle;
  TS.Wordbreak := True;
  TS.SingleLine := False;
  TS.Clipping := True;
  C.TextRect(Area, Area.Left, Area.Top, S, TS);
end;

{------------------------------------------------------------------------------
  MixColor
------------------------------------------------------------------------------
  Farbe C mit dem Hintergrund Back mischen (A = Anteil von C, 0..1)
------------------------------------------------------------------------------}
function MixColor(C, Back: TColor; A: Double): TColor;
var
  C1, C2: LongInt;                                       // RGB-Werte
begin
  C1 := ColorToRGB(C);
  C2 := ColorToRGB(Back);
  Result := RGBToColor(
    Round(Red(C1) * A + Red(C2) * (1 - A)),
    Round(Green(C1) * A + Green(C2) * (1 - A)),
    Round(Blue(C1) * A + Blue(C2) * (1 - A)));
end;

{==============================================================================
  FENSTER: ERZEUGEN, FARBEN, SPRACHE
==============================================================================}

{------------------------------------------------------------------------------
  Px
------------------------------------------------------------------------------
  Rechnet einen Wert aus 96-dpi-Pixeln (100 %) auf die aktuelle Bildschirm-
  Skalierung um. Beispiel: Px(10) = 15 bei 150 %.
------------------------------------------------------------------------------}
function TFormMain.Px(V: Integer): Integer;
begin
  Result := Scale96ToForm(V);
end;

{------------------------------------------------------------------------------
  FormCreate
------------------------------------------------------------------------------
  Fenster wird erzeugt: Sprache laden, Bilder und Timer anlegen,
  Auswahllisten füllen, gespeicherte Wahl (Reiter, Schaltung) laden, Farben
  setzen und zum ersten Mal rechnen.
  Ablauf:
    1. Sprache laden (vor allen Beschriftungen)
    2. Bilder, Timer und Anfangszustand anlegen
    3. Auswahllisten füllen und gespeicherte Wahl setzen
    4. Beschriften, Farben setzen, rechnen
    5. Zuletzt gewählten Reiter öffnen
------------------------------------------------------------------------------}
procedure TFormMain.FormCreate(Sender: TObject);
begin
  // ----- 1. Sprache (INI, sonst Sprache von Windows) -----
  LangLoad(LangStartCode);
  // ----- 2. Bilder, Timer, Anfangszustand -----
  FIcoHover := -1;
  FLedOn := TBitmap.Create;
  FLedOff := TBitmap.Create;
  FLedLit := True;
  FLedDirty := True;
  FRechenwegOpen := True;
  FCopyTimer := TTimer.Create(Self);
  FCopyTimer.Enabled := False;
  FCopyTimer.Interval := 1500;                           // «Kopiert ✓» 1,5 s lang
  FCopyTimer.OnTimer := @CopyTimerTimer;
  FDankTimer := TTimer.Create(Self);
  FDankTimer.Enabled := False;
  FDankTimer.Interval := 3000;                           // 3 s Ruhe nach der Eingabe
  FDankTimer.OnTimer := @DankTimerTimer;
  FDankDone := ReadViewSetting(INI_KEY_THANKS, 0) >= THANKS_VERSION;
  FOnLevel := 1.0;
  FBTexts := BLINK_DEFAULTS;                             // Vorgaben der Zeitglied-Felder
  FCircuitShown := bcNE555;
  FReverseShown := False;
  // ----- 3. Auswahllisten und gespeicherte Wahl -----
  FUpdating := True;                                     // währenddessen nicht rechnen
  try
    FillCombos;
    ComboColor.ItemIndex := Ord(lcWhite);
    ComboSeries.ItemIndex := Ord(esE12);
    ComboCircuit.ItemIndex := EnsureRange(ReadViewSetting(INI_KEY_CIRCUIT, 0), 0, Ord(High(TBlinkCircuit)));
    ComboConn.ItemIndex := Ord(cnGnd);
    ComboKsq.ItemIndex := EnsureRange(ReadViewSetting(INI_KEY_KSQ, 0), 0, Ord(High(TKsqCircuit)));
    ComboAc.ItemIndex := EnsureRange(ReadViewSetting(INI_KEY_AC, 0), 0, Ord(High(TAcCircuit)));
    LoadTimingTexts;
  finally
    FUpdating := False;
  end;
  // ----- 4. Beschriften, Farben, rechnen -----
  ApplyLanguage;
  ApplyTheme;
  UpdateRechenwegHeight;
  Recalc;
  // ----- 5. Zuletzt gewählten Reiter wieder öffnen -----
  SwitchMode(EnsureRange(ReadViewSetting(INI_KEY_TAB, 0), 0, 3), False);
  OnShow := @FormShowPlatz;                              // Platz prüfen, wenn sichtbar
  PanelLeft.OnResize := @PanelLeftResize;                // LED-Vorschau füllt die Spalte
end;

{------------------------------------------------------------------------------
  FormDestroy
------------------------------------------------------------------------------
  Fenster wird geschlossen: feine Timer-Auflösung ausschalten, LED-Bilder
  freigeben.
------------------------------------------------------------------------------}
procedure TFormMain.FormDestroy(Sender: TObject);
begin
  SetFineTimer(False);
  FLedOn.Free;
  FLedOff.Free;
end;

{------------------------------------------------------------------------------
  ApplyTheme
------------------------------------------------------------------------------
  Farben und Schriften aus uTheme auf alle Bedienelemente anwenden
  Ablauf:
    1. Fenster und Bereiche
    2. Eingabefelder, Auswahllisten und Beschriftungen der linken Spalte
    3. Einheiten und Überschriften gedämpft
    4. Breite des Ko-fi-Knopfs
------------------------------------------------------------------------------}
procedure TFormMain.ApplyTheme;
var
  I: Integer;                                            // Zähler über die Bedienelemente der linken Spalte
  C: TControl;                                           // aktuelles Bedienelement
begin
  // ----- 1. Fenster und Bereiche -----
  Color := clrWindow;
  Font.Name := FONT_UI;
  Font.Color := clrText;
  PanelLeft.Color := clrPanel;
  PanelRight.Color := clrWindow;
  PanelRechenweg.Color := clrWindow;
  PanelStatus.Color := clrBar;
  PanelPreview.Color := clrDeep;

  // ----- 2. Linke Spalte -----
  for I := 0 to PanelLeft.ControlCount - 1 do
  begin
    C := PanelLeft.Controls[I];
    if C is TEdit then
    begin
      {$IFDEF WINDOWS}
      TEdit(C).Color := clrDeep;
      TEdit(C).Font.Color := clrTextBright;
      {$ELSE}
      // Linux (GTK2): Viele Themes (z. B. Yaru bei Ubuntu) zeichnen den
      // Feldhintergrund selbst und übergehen die eigene Farbe; helle Schrift
      // stünde dann weiss auf weiss. Darum dort Farben des Themes nehmen
      // (clDefault, nicht die helle Schrift des Fensters erben).
      TEdit(C).Font.Color := clDefault;
      {$ENDIF}
      TEdit(C).Font.Name := FONT_MONO;                   // Zahlen in fester Breite
      TEdit(C).Font.Size := 10;
    end
    else if C is TComboBox then
    begin
      TComboBox(C).Color := clrDeep;
      TComboBox(C).Font.Color := clrTextBright;
    end
    else if C is TLabel then
      TLabel(C).Font.Color := clrText;
  end;
  // ----- 3. Einheiten und Überschriften gedämpft -----
  LabelUUnit.Font.Color := clrTextDim;
  LabelUdUnit.Font.Color := clrTextDim;
  LabelIUnit.Font.Color := clrTextDim;
  LabelNUnit.Font.Color := clrTextDim;
  LabelU2Unit.Font.Color := clrTextDim;
  LabelStringsUnit.Font.Color := clrTextDim;
  LabelHeadSupply.Font.Color := clrTextDim;
  LabelHeadSupply.Font.Size := 8;
  LabelHeadInputs.Font.Color := clrTextDim;
  LabelHeadPreview.Font.Color := clrTextDim;
  LabelHeadInputs.Font.Size := 8;
  LabelHeadPreview.Font.Size := 8;
  LabelHeadTiming.Font.Color := clrTextDim;
  LabelHeadTiming.Font.Size := 8;
  LabelHeadLed.Font.Color := clrTextDim;
  LabelHeadLed.Font.Size := 8;
  LabelT1Unit.Font.Color := clrTextDim;
  LabelT2Unit.Font.Color := clrTextDim;
  LabelT3Unit.Font.Color := clrTextDim;
  LabelBlinkInfo.Font.Color := clrTextSoft;
  LabelBlinkInfo.Font.Size := 8;
  // ----- 4. Breite des Ko-fi-Knopfs: Symbol + Herz + Text + Rand -----
  PaintKofi.Canvas.Font.Name := FONT_UI;
  PaintKofi.Canvas.Font.Size := 9;
  PaintKofi.Canvas.Font.Style := [fsBold];
  { das Fenster steht hier noch auf 96 dpi und wird danach umgerechnet:
    darum mit 96 dpi messen, nicht mit Screen.PixelsPerInch (sonst ist der
    Rand bei 150 % doppelt skaliert) }
  PaintKofi.Width := KofiButtonWidth(PaintKofi.Canvas, _(rsKofi), PixelsPerInch);
end;

{------------------------------------------------------------------------------
  SetLanguage
------------------------------------------------------------------------------
  Sprache wechseln ('de' oder 'en'), merken und alles neu beschriften
------------------------------------------------------------------------------}
procedure TFormMain.SetLanguage(const Code: string);
begin
  if Code = LangCode then Exit;                          // schon gewählt
  LangLoad(Code);
  LangSaveChoice(Code);                                  // in der INI merken
  ApplyLanguage;
end;

{------------------------------------------------------------------------------
  ApplyLanguage
------------------------------------------------------------------------------
  alle Beschriftungen in der aktuellen Sprache setzen; Zahlen in den
  Eingabefeldern bekommen das passende Dezimalzeichen
  Ablauf:
    1. Zahlenformat der Sprache (Komma / Punkt, Leerschlag vor %)
    2. Beschriftungen der linken Spalte, Titel, Reiter
    3. Auswahllisten neu füllen, Dezimalzeichen in den Feldern tauschen
    4. Breite des Ko-fi-Knopfs anpassen
    5. LED-Beschriftung neu, neu rechnen
------------------------------------------------------------------------------}
procedure TFormMain.ApplyLanguage;
var
  OldKofi: string;                                       // Ko-fi-Text vor dem Wechsel (für die Breite)
  OldDec: Char;                                          // Dezimalzeichen vor dem Wechsel
  Idx: array[0..6] of Integer;                           // gewählte Einträge der Listen
  BC: TBlinkCircuit;                                     // Schaltung
  BR: Boolean;                                           // Richtung
  K: Integer;                                            // Feld

  {----------------------------------------------------------------------------
    SwapDecimal
  ----------------------------------------------------------------------------
    Dezimalzeichen in einem Eingabefeld tauschen
  ----------------------------------------------------------------------------}
  procedure SwapDecimal(E: TEdit);
  begin
    E.Text := StringReplace(E.Text, OldDec, DisplayDecimal, [rfReplaceAll]);
  end;

begin
  // ----- 1. Zahlen: Komma auf Deutsch, Punkt auf Englisch; Prozent mit/ohne Leerschlag -----
  OldDec := DisplayDecimal;
  if LangCode = 'en' then
  begin
    DisplayDecimal := '.';
    PercentSpace := '';
  end
  else
  begin
    DisplayDecimal := ',';
    PercentSpace := ' ';
  end;
  OldKofi := KofiCaptionShown;
  KofiCaptionShown := _(rsKofi);

  // ----- 2. Beschriftungen -----
  Caption := Format(_(rsCaption), [APP_VER]);            // Titelleiste mit Version
  LabelHeadInputs.Caption := _(rsHeadInputs);
  LabelU.Caption := _(rsLabelU);
  LabelColor.Caption := _(rsLabelColor);
  LabelUd.Caption := _(rsLabelUd);
  LabelI.Caption := _(rsLabelI);
  LabelSeries.Caption := _(rsLabelSeries);
  LabelN.Caption := _(rsLabelN);
  LabelNUnit.Caption := _(rsUnitN);
  LabelHeadPreview.Caption := _(rsHeadPreview);
  LabelStrings.Caption := _(rsLabelStrings);
  LabelStringsUnit.Caption := _(rsUnitN);
  LabelHeadSupply.Caption := _(rsHeadSupply);
  LabelU2.Caption := _(rsLabelTo);
  LabelHeadTiming.Caption := _(rsHeadTiming);
  LabelDiode.Caption := _(rsDiode);
  LabelSym.Caption := _(rsSym);
  LabelConn.Caption := _(rsLabelConn);
  UpdateTimingLabels;
  ModeCaptions;
  PaintTabs.Invalidate;
  PaintMode.Invalidate;

  // ----- 3. Auswahllisten neu füllen, gewählte Einträge behalten -----
  FUpdating := True;
  try
    Idx[0] := ComboColor.ItemIndex;
    Idx[1] := ComboSeries.ItemIndex;
    Idx[3] := ComboCircuit.ItemIndex;
    Idx[4] := ComboConn.ItemIndex;
    Idx[5] := ComboKsq.ItemIndex;
    Idx[6] := ComboAc.ItemIndex;
    FillCombos;
    ComboColor.ItemIndex := Idx[0];
    ComboSeries.ItemIndex := Idx[1];
    ComboCircuit.ItemIndex := Idx[3];
    ComboConn.ItemIndex := Idx[4];
    ComboKsq.ItemIndex := Idx[5];
    ComboAc.ItemIndex := Idx[6];
    if OldDec <> DisplayDecimal then
    begin
      SwapDecimal(EditU);
      SwapDecimal(EditUd);
      SwapDecimal(EditI);
      SwapDecimal(EditN);
      SwapDecimal(EditU2);
      SwapDecimal(EditT1);
      SwapDecimal(EditT2);
      SwapDecimal(EditT3);
      for BC := Low(TBlinkCircuit) to High(TBlinkCircuit) do
        for BR := False to True do
          for K := 0 to 2 do
            FBTexts[BC, BR, K] := StringReplace(FBTexts[BC, BR, K], OldDec, DisplayDecimal, [rfReplaceAll]);
    end;
  finally
    FUpdating := False;
  end;

  // ----- 4. Ko-fi-Knopf -----
  // Nur beim Wechsel zur Laufzeit um den Unterschied der Textbreite
  // anpassen. Beim Start setzt ApplyTheme die Breite (dort noch vor der
  // DPI-Umrechnung). So wird nichts doppelt skaliert.
  if (OldKofi <> '') and (OldKofi <> KofiCaptionShown) then
  begin
    PaintKofi.Canvas.Font.Name := FONT_UI;
    PaintKofi.Canvas.Font.Size := 9;
    PaintKofi.Canvas.Font.Style := [fsBold];
    PaintKofi.Width := PaintKofi.Width + PaintKofi.Canvas.TextWidth(KofiCaptionShown)
      - PaintKofi.Canvas.TextWidth(OldKofi);
    PaintKofi.Invalidate;
  end;

  // ----- 5. LED-Beschriftung (Anode/Kathode) neu, neu rechnen -----
  FLedDirty := True;
  PaintLed.Invalidate;
  ComboColor.Invalidate;
  Recalc;
end;

{------------------------------------------------------------------------------
  FillCombos
------------------------------------------------------------------------------
  Auswahllisten mit den (übersetzbaren) Texten füllen
------------------------------------------------------------------------------}
procedure TFormMain.FillCombos;
begin
  ComboColor.Items.Clear;
  ComboColor.Items.Add(_(rsLedRed));
  ComboColor.Items.Add(_(rsLedYellow));
  ComboColor.Items.Add(_(rsLedGreen));
  ComboColor.Items.Add(_(rsLedBlue));
  ComboColor.Items.Add(_(rsLedWhite));
  ComboColor.Items.Add(_(rsLedInfrared));
  ComboSeries.Items.Clear;
  ComboSeries.Items.Add(_(rsSeriesE12));
  ComboSeries.Items.Add(_(rsSeriesE24));
  ComboSeries.Items.Add(_(rsSeriesE96));
  ComboCircuit.Items.Clear;
  ComboCircuit.Items.Add(_(rsCircuit555));
  ComboCircuit.Items.Add(_(rsCircuitMulti));
  ComboConn.Items.Clear;
  ComboConn.Items.Add(_(rsConnGnd));
  ComboConn.Items.Add(_(rsConnVcc));
  ComboConn.Items.Add(_(rsConnBoth));
  ComboKsq.Items.Clear;
  ComboKsq.Items.Add(_(rsKsqLM317));
  ComboKsq.Items.Add(_(rsKsqTrans));
  ComboAc.Items.Clear;
  ComboAc.Items.Add(_(rsAcSimple));
  ComboAc.Items.Add(_(rsAcBridge));
end;

{------------------------------------------------------------------------------
  CurrentLed
------------------------------------------------------------------------------
  Gewählte LED-Farbe
------------------------------------------------------------------------------}
function TFormMain.CurrentLed: TLedColor;
begin
  if ComboColor.ItemIndex < 0 then
    Result := lcWhite
  else
    Result := TLedColor(ComboColor.ItemIndex);
end;

{------------------------------------------------------------------------------
  SeriesName
------------------------------------------------------------------------------
  Name der Normreihe, z. B. "E12"
------------------------------------------------------------------------------}
function TFormMain.SeriesName(S: TESeries): string;
begin
  case S of
    esE12: Result := 'E12';
    esE24: Result := 'E24';
  else
    Result := 'E96';
  end;
end;

{------------------------------------------------------------------------------
  BandNames
------------------------------------------------------------------------------
  Farbnamen der Ringe, z. B. "gelb · violett · braun · gold"
------------------------------------------------------------------------------}
function TFormMain.BandNames(const B: TBandArray; const Sep: string): string;
var
  I: Integer;                                            // Ring-Zähler
  N: string;                                             // Name eines Rings
begin
  Result := '';
  for I := 0 to High(B) do
  begin
    case B[I] of
      bcBlack: N := _(rsBlack);
      bcBrown: N := _(rsBrown);
      bcRed: N := _(rsRed);
      bcOrange: N := _(rsOrange);
      bcYellow: N := _(rsYellow);
      bcGreen: N := _(rsGreen);
      bcBlue: N := _(rsBlue);
      bcViolet: N := _(rsViolet);
      bcGrey: N := _(rsGrey);
      bcWhite: N := _(rsWhite);
      bcGold: N := _(rsGold);
    else
      N := _(rsSilver);
    end;
    if I > 0 then
      Result := Result + Sep;
    Result := Result + N;
  end;
end;

{------------------------------------------------------------------------------
  StatusText
------------------------------------------------------------------------------
  Fehlertext zum Status der Rechnung
------------------------------------------------------------------------------}
function TFormMain.StatusText(S: TCalcStatus): string;
var
  MaxN: Integer;                                         // LEDs in Reihe, die die Spannung noch schafft
begin
  case S of
    csInvalidU: Result := Format(_(rsErrU), [FormatVolt(MAX_U)]);
    csInvalidUd: Result := _(rsErrUd);
    csInvalidI: Result := _(rsErrI);
    csInvalidN: Result := Format(_(rsErrN), [MAX_LEDS]);
    csUTooLow:
      begin
        Result := Format(_(rsErrUTooLow), [FormatVolt(FInput.U), FInput.N,
          FormatVolt(FInput.Ud), FormatVolt(FInput.N * FInput.Ud)]);
        // Lösungshinweis: wie viele LEDs in Reihe die Spannung noch schafft
        // (U muss echt grösser sein als n × U_F, darum Ceil − 1)
        MaxN := Ceil(FInput.U / FInput.Ud - 1e-9) - 1;
        if MaxN > 1 then
          Result := Result + Format(_(rsErrUTooLowMaxN), [MaxN])
        else if MaxN = 1 then
          Result := Result + _(rsErrUTooLowMax1)
        else
          Result := Result + _(rsErrUTooLowNoLed);
      end;
    csNoStdValue: Result := _(rsErrNoStd);
    csInvalidStrings: Result := Format(_(rsErrStrings), [MAX_STRINGS]);
  else
    Result := '';
  end;
end;

{==============================================================================
  REITER VORWIDERSTAND: RECHNEN
==============================================================================}

{------------------------------------------------------------------------------
  Recalc
------------------------------------------------------------------------------
  Eingaben lesen, rechnen und alles neu zeichnen. Rechnet alle drei
  Reiter, damit beim Wechsel sofort alles stimmt.
  Ablauf:
    1. Eingaben des Reiters «Vorwiderstand» lesen (mA -> A)
    2. Vorwiderstand rechnen (uCalc), Farbringe bestimmen
    3. Blinkschaltung und Konstantstrom rechnen
    4. Anzeige neu zeichnen
------------------------------------------------------------------------------}
procedure TFormMain.Recalc;
var
  V: Double;                                             // umgewandelte Eingabe
begin
  if FUpdating then Exit;                                // Felder werden gerade per Code gesetzt
  // ----- 1. Eingaben lesen; ungültig bleibt 0 (uCalc meldet den Fehler) -----
  FInput := Default(TCalcInput);
  // Speisespannung U_B in V; über MAX_U ungültig (0), damit uCalc den Fehler meldet
  if ParseDecimal(EditU.Text, V) and (V <= MAX_U) then FInput.U := V;
  if ParseDecimal(EditUd.Text, V) then FInput.Ud := V;   // Durchlassspannung U_F in V
  if ParseDecimal(EditI.Text, V) then FInput.I := V / 1000;  // Strom: Feld in mA, Rechnung in A
  // Anzahl nur als ganze Zahl gültig
  if ParseDecimal(EditN.Text, V) and (Frac(V) = 0) and (V >= 1) and (V <= MAX_LEDS) then
    FInput.N := Round(V)
  else
    FInput.N := 0;
  if ComboSeries.ItemIndex >= 0 then
    FInput.Series := TESeries(ComboSeries.ItemIndex);
  FInput.RatingW := RATING_REFERENCE;                    // Bezugsgrösse für die Belastung
  // Stränge parallel: ganze Zahl 1..MAX_STRINGS, sonst ungültig (-1)
  if ParseDecimal(EditStrings.Text, V) and (Frac(V) = 0) and (V >= 1) and (V <= MAX_STRINGS) then
    FInput.Strings := Round(V)
  else
    FInput.Strings := -1;

  // ----- 2. Rechnen -----
  FRes := Calculate(FInput);
  if (FRes.Status <> csOk) or not ColorBands(FRes.Std, FInput.Series, FBands) then
    FBands := nil;

  // ----- 3. Die anderen Reiter -----
  RecalcBlink;
  RecalcKsq;
  RecalcAc;

  // ----- 4. Neu zeichnen -----
  PaintSchematic.Invalidate;
  PaintCards.Invalidate;
  PaintRechenweg.Invalidate;
  PaintStatus.Invalidate;
end;

{==============================================================================
  EINGABEFELDER
==============================================================================}

{------------------------------------------------------------------------------
  InputChange
------------------------------------------------------------------------------
  Eine Eingabe hat sich geändert: neu rechnen (ausser, die Felder werden
  gerade per Code gesetzt).
------------------------------------------------------------------------------}
procedure TFormMain.InputChange(Sender: TObject);
begin
  Recalc;
  if not FUpdating then DankAnstossen;                   // eigene Eingabe des Benutzers
end;

{------------------------------------------------------------------------------
  ComboColorChange
------------------------------------------------------------------------------
  Andere LED-Farbe gewählt: typische Durchlassspannung U_F der Farbe
  eintragen, LED-Bilder neu rechnen, neu rechnen.
------------------------------------------------------------------------------}
procedure TFormMain.ComboColorChange(Sender: TObject);
begin
  if FUpdating then Exit;
  // Vorgabe der Durchlassspannung für die gewählte Farbe übernehmen
  FUpdating := True;
  try
    EditUd.Text := FormatNum(LED_DEFAULT_UD[CurrentLed], 2, 1);
  finally
    FUpdating := False;
  end;
  FLedDirty := True;
  PaintLed.Invalidate;
  ComboColor.Invalidate;
  Recalc;
  DankAnstossen;                                         // eigene Eingabe des Benutzers
end;

{------------------------------------------------------------------------------
  ComboDrawItem
------------------------------------------------------------------------------
  Zeichnet einen Eintrag einer Auswahlliste selbst (Farben des Themas, bei
  der LED-Farbe mit Farbpunkt).
------------------------------------------------------------------------------}
procedure TFormMain.ComboDrawItem(Control: TWinControl; Index: Integer;
  ARect: TRect; State: TOwnerDrawState);
var
  Cb: TComboBox;                                         // die Liste, die gezeichnet wird
  X, D: Integer;                                         // Textposition und Durchmesser des Farbpunkts
begin
  Cb := Control as TComboBox;
  with Cb.Canvas do
  begin
    if odSelected in State then
      Brush.Color := clrBorder
    else
      Brush.Color := clrDeep;
    FillRect(ARect);
    X := ARect.Left + Px(6);
    // Farbpunkt vor jeder LED-Farbe
    if (Cb = ComboColor) and (Index >= 0) then
    begin
      D := Px(10);
      Brush.Color := LedGlowColor(TLedColor(Index));
      Pen.Color := clrEditBorder;
      Ellipse(X, (ARect.Top + ARect.Bottom - D) div 2, X + D, (ARect.Top + ARect.Bottom + D) div 2);
      Inc(X, D + Px(6));
    end;
    Brush.Style := bsClear;
    Font.Color := clrTextBright;
    if Index >= 0 then
      TextOut(X, (ARect.Top + ARect.Bottom - TextHeight('Ag')) div 2, Cb.Items[Index]);
    Brush.Style := bsSolid;
  end;
end;

{------------------------------------------------------------------------------
  EditKeyDown
------------------------------------------------------------------------------
  Pfeiltaste hoch/runter in einem Eingabefeld: Wert ändern. Widerstände und
  Kondensatoren springen zum nächsten Normwert (Tag -1 = E12, -2 = E6),
  andere Felder um einen sinnvollen Schritt.
------------------------------------------------------------------------------}
procedure TFormMain.EditKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  E: TEdit;                                              // Eingabefeld
  V, Step: Double;                                       // Wert und Schrittweite
begin
  if not (Key in [VK_UP, VK_DOWN]) then Exit;
  E := Sender as TEdit;
  if not ParseDecimal(E.Text, V) then V := 0;
  if E.Tag < 0 then
  begin
    // Tag -1: Widerstand (E12), -2: Kondensator (E6) – zum nächsten Normwert
    if E.Tag = -2 then
      V := StepStd(V, Key = VK_UP, E6_DIGITS)
    else
      V := StepStd(V, Key = VK_UP, [10, 12, 15, 18, 22, 27, 33, 39, 47, 56, 68, 82]);
    E.Text := FormatNum(V, 3, 0);
    E.SelStart := Length(E.Text);
    Key := 0;
    Exit;
  end;
  Step := E.Tag / 1000;                                  // Tag = Schrittweite in Tausendsteln
  if ssShift in Shift then Step := Step * 10;
  if Key = VK_UP then V := V + Step else V := V - Step;
  if E = EditN then V := EnsureRange(V, 1, MAX_LEDS)          // Pfeiltasten bleiben im gültigen Bereich
  else if E = EditStrings then V := EnsureRange(V, 1, MAX_STRINGS)
  else if (E = EditU) or (E = EditU2) then V := EnsureRange(V, 0, MAX_U)
  else V := Max(0, V);
  E.Text := FormatNum(V, 2, 0);
  E.SelStart := Length(E.Text);
  Key := 0;
end;

{------------------------------------------------------------------------------
  EditKeyPress
------------------------------------------------------------------------------
  Nur Ziffern und ein Dezimalzeichen zulassen. Punkt und Komma werden zum
  Dezimalzeichen der Sprache; die Anzahl LEDs nimmt nur Ziffern an.
  Steuerzeichen (Rücktaste, Kopieren, Einfügen) bleiben erlaubt.
------------------------------------------------------------------------------}
procedure TFormMain.EditKeyPress(Sender: TObject; var Key: Char);
var
  E: TEdit;                                              // Eingabefeld
begin
  if (Key < ' ') or (Key in ['0'..'9']) then Exit;
  E := Sender as TEdit;
  if (Key in [',', '.']) and (E <> EditN) and (E <> EditStrings) then
  begin
    // nur ein Dezimalzeichen; ein markiertes darf ersetzt werden
    if (Pos(DisplayDecimal, E.Text) = 0) or (Pos(DisplayDecimal, E.SelText) > 0) then
      Key := DisplayDecimal
    else
      Key := #0;
    Exit;
  end;
  Key := #0;
end;

{------------------------------------------------------------------------------
  EditMouseWheel
------------------------------------------------------------------------------
  Mausrad über einem Eingabefeld wirkt wie die Pfeiltasten.
------------------------------------------------------------------------------}
procedure TFormMain.EditMouseWheel(Sender: TObject; Shift: TShiftState;
  WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
var
  K: Word;                                               // simulierte Pfeiltaste
begin
  if WheelDelta > 0 then K := VK_UP else K := VK_DOWN;
  EditKeyDown(Sender, K, Shift);
  Handled := True;
end;

{==============================================================================
  LED-VORSCHAU UND BLINKEN
==============================================================================}

{------------------------------------------------------------------------------
  RenderLedBitmaps
------------------------------------------------------------------------------
  LED-Bilder für die aktuelle Farbe und Grösse neu rechnen
------------------------------------------------------------------------------}
procedure TFormMain.RenderLedBitmaps;
var
  L: TLedLabels;                                         // Beschriftung
begin
  L.Anode := _(rsAnode);
  L.AnodeHint := _(rsAnodeHint);
  L.Cathode := _(rsCathode);
  L.CathodeHint1 := _(rsCathodeHint1);
  L.CathodeHint2 := _(rsCathodeHint2);
  L.Flat := _(rsFlat);
  RenderLed(FLedOn, PaintLed.Width, PaintLed.Height, LedGlowColor(CurrentLed), clrDeep, FOnLevel, L, clrTextSoft);
  RenderLed(FLedOff, PaintLed.Width, PaintLed.Height, LedGlowColor(CurrentLed), clrDeep, 0.0, L, clrTextSoft);
  FLedDirty := False;
end;

{------------------------------------------------------------------------------
  PaintLedPaint
------------------------------------------------------------------------------
  Zeichnet die LED-Vorschau: das gerechnete LED-Bild (an oder aus) mittig in
  die Fläche.
------------------------------------------------------------------------------}
procedure TFormMain.PaintLedPaint(Sender: TObject);
var
  Y: Integer;                                            // Zeile der Frequenzanzeige
begin
  if FLedDirty or (FLedOn.Width <> PaintLed.Width) or (FLedOn.Height <> PaintLed.Height) then
    RenderLedBitmaps;
  if FLedLit or not TimerBlink.Enabled then
    PaintLed.Canvas.Draw(0, 0, FLedOn)
  else
    PaintLed.Canvas.Draw(0, 0, FLedOff);
  // Blinkschaltung: Frequenz gross oben links in der Vorschau
  if (FMode = 1) and (FBRes.Status = bsOk) then
    with PaintLed.Canvas do
    begin
      Brush.Style := bsClear;
      Font.Name := FONT_UI;
      Font.Style := [];
      Font.Size := 8;
      Font.Color := clrTextDim;
      TextOut(Px(8), Px(6), _(rsBCardFreq));
      Y := Px(6) + TextHeight('Ag');
      Font.Size := 14;
      Font.Style := [fsBold];
      Font.Color := clrAccent;
      TextOut(Px(8), Y, FormatFreq(FBRes.F));
      Font.Style := [];
    end;
end;

{------------------------------------------------------------------------------
  PaintLedResize
------------------------------------------------------------------------------
  Grösse der LED-Vorschau hat sich geändert: Bilder beim nächsten Zeichnen
  neu rechnen.
------------------------------------------------------------------------------}
procedure TFormMain.PaintLedResize(Sender: TObject);
begin
  FLedDirty := True;
end;

{------------------------------------------------------------------------------
  UpdateBlink
------------------------------------------------------------------------------
  Blink-Timer je nach Häkchen und Frequenz einstellen
  Ablauf:
    1. Reiter Blinkschaltung: Helligkeit und Takt aus der Rechnung; zu schnell fürs Auge = gedimmtes Dauerlicht, sehr kurze Phasen als kurzes Aufblitzen, sonst Timer starten
    2. Andere Reiter: Dauerlicht, Timer aus (Wechselstrom einfach: schwächer)
------------------------------------------------------------------------------}
procedure TFormMain.UpdateBlink;
var
  Level: Double;                                         // Helligkeit der leuchtenden LED
begin
  // ----- 1. Reiter Blinkschaltung -----
  if FMode = 1 then
  begin
    // Blinkschaltung: Takt aus der Rechnung
    Level := 1.0;
    if FBRes.Status <> bsOk then
    begin
      TimerBlink.Enabled := False;
      LabelBlinkInfo.Caption := _(rsBlinkInfoInvalid);
    end
    else if bwTooFast in FBRes.Warnings then
    begin
      TimerBlink.Enabled := False;
      // Dauerlicht mit der mittleren Helligkeit
      Level := Max(0.15, FBRes.Duty1);
      LabelBlinkInfo.Caption := Format(_(rsBlinkInfoFast), [FormatFreq(FBRes.F), FormatPercent(FBRes.Duty1)]);
    end
    else
    begin
      // Der Timer fragt oft nach und rechnet an/aus aus der Zeit seit dem
      // Start. So summieren sich Verspätungen einzelner Timer-Meldungen
      // nicht auf, der Takt bleibt gleichmässig.
      FBlinkStart := BlinkClockMs;
      TimerBlink.Interval := 10;
      TimerBlink.Enabled := True;
      SetFineTimer(True);
      if (FBInput.Circuit = bcMulti) or (FBInput.Conn = cnBoth) then  // zwei LEDs: Leuchtzeit je LED
        LabelBlinkInfo.Caption := Format(_(rsBlinkInfoMulti), [FormatFreq(FBRes.F),
          FormatSeconds(FBRes.TOn1), FormatSeconds(FBRes.TOff1)])
      else
        LabelBlinkInfo.Caption := Format(_(rsBlinkInfo), [FormatFreq(FBRes.F),
          FormatSeconds(FBRes.TOn1), FormatSeconds(FBRes.TOff1)]);
    end;
    if not SameValue(Level, FOnLevel) then
    begin
      FOnLevel := Level;
      FLedDirty := True;
    end;
    if not TimerBlink.Enabled then
      SetFineTimer(False);
    FLedLit := True;
    PaintLed.Invalidate;
    Exit;
  end;
  // ----- 2. Andere Reiter: Dauerlicht -----
  // Wechselstrom einfach: nur eine Halbwelle, die LED leuchtet schwächer
  if (FMode = 3) and (FARes.Status = asOk) and (FAInput.Circuit = acSimple) then
    Level := EnsureRange(FARes.Brightness, 0.15, 1.0)
  else if (FMode = 3) and (FARes.Status <> asOk) then
    Level := 0.15                                        // Fehler: LED fast aus
  else
    Level := 1.0;
  if not SameValue(FOnLevel, Level) then
  begin
    FOnLevel := Level;
    FLedDirty := True;
  end;
  // Vorwiderstand: LED leuchtet dauernd, geblinkt wird nur im Reiter Blinkschaltung
  TimerBlink.Enabled := False;
  SetFineTimer(False);
  FLedLit := True;
  PaintLed.Invalidate;
end;

{------------------------------------------------------------------------------
  SetFineTimer
------------------------------------------------------------------------------
  Feine Timer-Auflösung (1 ms) nur während die Vorschau blinkt. Ohne sie
  kommen Timer-Meldungen unter Windows nur etwa alle 16 ms.
------------------------------------------------------------------------------}
procedure TFormMain.SetFineTimer(AOn: Boolean);
begin
  if AOn = FFineTimer then Exit;
  FFineTimer := AOn;
  {$IFDEF WINDOWS}
  if AOn then
    timeBeginPeriod(1)
  else
    timeEndPeriod(1);
  {$ENDIF}
end;

{------------------------------------------------------------------------------
  SchemNoRoom
------------------------------------------------------------------------------
  Hinweis mitten in der Schaltplan-Fläche, wenn sie zu klein ist
------------------------------------------------------------------------------}
procedure TFormMain.SchemNoRoom;
var
  C: TCanvas;                                            // Zeichenfläche
  TR: TRect;                                             // Bereich für den Hinweis
  TS: TTextStyle;                                        // Umbruch und Mitte
begin
  C := PaintSchematic.Canvas;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [];
  C.Font.Color := clrTextDim;
  TS := C.TextStyle;
  TS.Wordbreak := True;
  TS.SingleLine := False;
  TS.Alignment := taCenter;
  TS.Layout := tlCenter;
  TR := PaintSchematic.ClientRect;
  InflateRect(TR, -Px(12), -Px(6));
  C.TextRect(TR, TR.Left, TR.Top, _(rsSchemNoRoom), TS);
end;

{------------------------------------------------------------------------------
  TimerBlinkTimer
------------------------------------------------------------------------------
  Blink-Timer: je nach verstrichener Zeit seit dem Start die LED an- oder
  ausschalten und neu zeichnen.
------------------------------------------------------------------------------}
procedure TFormMain.TimerBlinkTimer(Sender: TObject);
var
  OnMs, PeriodMs: QWord;                                 // An-Zeit und Periode in ms
  Lit: Boolean;                                          // LED soll jetzt leuchten
begin
  if FMode <> 1 then
  begin
    TimerBlink.Enabled := False;
    SetFineTimer(False);
    Exit;
  end;
  // Sehr kurze Phasen (z. B. 7 ms Aufblitzen beim NE555 mit Diode) werden
  // auf BLINK_ANIM_MIN_PHASE verlängert, damit sie auf dem Bildschirm als
  // kurzes Aufblitzen sichtbar sind. Ob die Schaltung zu schnell fürs Auge
  // ist, entscheidet die Frequenz (bwTooFast), nicht die kürzeste Phase.
  OnMs := Max(Round(BLINK_ANIM_MIN_PHASE * 1000), Round(FBRes.TOn1 * 1000));
  PeriodMs := OnMs + Max(Round(BLINK_ANIM_MIN_PHASE * 1000), Round(FBRes.TOff1 * 1000));
  Lit := QWord(LongWord(BlinkClockMs - FBlinkStart)) mod PeriodMs < OnMs;
  if Lit = FLedLit then Exit;                            // nur beim Umschalten neu zeichnen
  FLedLit := Lit;
  PaintSchematic.Invalidate;                             // LEDs im Schaltplan blinken mit
  PaintLed.Invalidate;
end;

{==============================================================================
  REITER VORWIDERSTAND: SCHALTPLAN
==============================================================================}

{------------------------------------------------------------------------------
  PaintSchematicPaint
------------------------------------------------------------------------------
  Zeichnet den Schaltplan des aktuellen Reiters (geglättet über uSmooth).
  Ablauf:
    1. Rahmen und Hintergrund
    2. Anderer Reiter: dessen Schaltplan zeichnen
    3. Texte für den Schaltplan zusammenstellen («–» wenn ungültig)
    4. Geglättet zeichnen (uSchematic, uSmooth)
------------------------------------------------------------------------------}
procedure TFormMain.PaintSchematicPaint(Sender: TObject);
var
  BC: TCanvas;                                           // Leinwand für das geglättete Zeichnen
  BR: TRect;                                             // Zeichenfläche darauf
  V: TSchematicValues;                                   // Texte und Farben für den Schaltplan
  R: TRect;                                              // Zeichenfläche
  LedName: string;                                       // Farbname der LED im Text
  Dash: string;                                          // Platzhalter bei ungültigen Eingaben
begin
  // ----- 1. Rahmen und Hintergrund -----
  R := PaintSchematic.ClientRect;
  with PaintSchematic.Canvas do
  begin
    Brush.Color := clrDeep;
    Pen.Color := clrBorder;
    Pen.Width := 1;
    Rectangle(R);
  end;
  // ----- 1b. Zu wenig Platz (offener Rechenweg bei 200 % auf Full HD) -----
  // Der Schaltplan würde so klein, dass die Beschriftungen übereinander
  // liegen. Statt eines unlesbaren Bilds steht dann ein kurzer Hinweis
  // (VM-Test 24.11.2026). Px(180) wie in RechenwegZuBeiPlatzmangel.
  if FRechenwegOpen and (PaintSchematic.Height < Px(180)) then
  begin
    SchemNoRoom;
    Exit;
  end;
  // ----- 2. Anderer Reiter: dessen Schaltplan -----
  if FMode = 1 then
  begin
    PaintBlinkSchematic;
    Exit;
  end;
  if FMode = 2 then
  begin
    PaintKsqSchematic;
    Exit;
  end;
  if FMode = 3 then
  begin
    PaintAcSchematic;
    Exit;
  end;
  // ----- 3. Texte zusammenstellen -----
  LedName := LedColorName;
  Dash := '–';
  V := Default(TSchematicValues);
  V.LedColor := LedGlowColor(CurrentLed);
  V.LedCount := FInput.N;                                // Säule im Schaltplan
  V.StringCount := FInput.Strings;                       // zweiter Strang angedeutet (auch bei Fehlern)
  if FInput.U > 0 then V.UBText := 'U_B = ' + FormatVolt(FInput.U) else V.UBText := 'U_B = ' + Dash;
  if FInput.N > 1 then
  begin
    V.LedText := Format(_(rsSchemLedN), [FInput.N, LedName]);
    V.UFText := Format(_(rsSchemUFN), [FInput.N, FormatVolt(FInput.Ud)]);
  end
  else
  begin
    V.LedText := Format(_(rsSchemLed), [LedName]);
    V.UFText := Format(_(rsSchemUF), [FormatVolt(FInput.Ud)]);
  end;
  if FInput.Strings > 1 then
  begin
    // Gezeichnet sind der erste und der letzte Strang (ab 3 mit «…» davor)
    V.String1Text := _(rsSchemString1);
    if FInput.Strings = 2 then
      V.StringLastText := _(rsSchemString2)
    else
      V.StringLastText := Format(_(rsSchemStringN), [FInput.Strings]);
  end;
  if FRes.Status = csOk then
  begin
    V.RText := 'R = ' + FormatOhm(FRes.R);
    V.URText := 'U_R = ' + FormatVolt(FRes.UR);
    V.IText := 'I = ' + FormatMilliAmp(FRes.IAct);
    V.Bands := FBands;
    if FRes.Strings > 1 then
    begin
      // Der Pfeil unten liegt auf der gemeinsamen Rückleitung: dort fliesst
      // der Strom aller Stränge. Der Strom je Strang steht bei «k Stränge parallel».
      V.StringsText := Format(_(rsSchemStrings), [FRes.Strings]);
      V.IStringText := Format(_(rsSchemIString), [FormatMilliAmp(FRes.IAct)]);
      V.IText := Format(_(rsSchemITotal), [FormatMilliAmp(FRes.ITotal), FRes.Strings,
        FormatMilliAmp(FRes.IAct)]);
    end;
  end
  else
  begin
    V.RText := 'R = ' + Dash;
    V.URText := 'U_R = ' + Dash;
    V.IText := 'I = ' + Dash;
  end;
  // ----- 4. Geglättet zeichnen -----
  InflateRect(R, -Px(20), -Px(20));
  if BeginSmooth(PaintSchematic.Canvas, R, clrDeep, '', BC, BR) then
  begin
    DrawSchematic(BC, BR, V, clrLine, clrLine, clrAccent, clrPanel);
    EndSmooth;
  end;
end;

{==============================================================================
  RESULTATKARTEN
==============================================================================}

{------------------------------------------------------------------------------
  PaintCardsPaint
------------------------------------------------------------------------------
  Zeichnet die vier Resultatkarten des aktuellen Reiters (Normwert, Strom,
  Leistung, Bauform bzw. die Karten der Blinkschaltung und des
  Konstantstroms).
  Ablauf:
    1. Anderer Reiter: dessen Karten zeichnen
    2. Breite der vier Karten (1,15 : 1 : 1 : 1)
    3. Jede Karte zeichnen, abgeschnitten am Kartenrand: Normwert mit Farbringen, tatsächlicher Strom, Verlustleistung, empfohlene Bauform mit Auslastungsbalken
------------------------------------------------------------------------------}
procedure TFormMain.PaintCardsPaint(Sender: TObject);
var
  C: TCanvas;                                            // Zeichenfläche
  Gap, W, X: Integer;                                    // Abstand, Gesamtbreite, laufende Position
  CW: array[0..3] of Integer;                            // Breite der Karten
  I: Integer;                                            // Kartenzähler
  R: TRect;                                              // aktuelle Karte
  Pad: Integer;                                          // Innenabstand
  ValueColor: TColor;                                    // Farbe des Hauptwerts
  Lvl: TLoadLevel;                                       // Bewertung der Referenz-Bauform
  BarR: TRect;                                           // Balken der Auslastung
  Ok: Boolean;                                           // Resultat gültig
  Ringe: string;                                         // Farbnamen der Ringe
  K: Integer;                                            // Trennstelle für zwei Zeilen

  {----------------------------------------------------------------------------
    Card
  ----------------------------------------------------------------------------
    Kartenrahmen, Titel, grosser Wert und Untertext
  ----------------------------------------------------------------------------}
  procedure Card(const ATitle, AValue, ASub: string; AValueColor: TColor);
  var
    Y: Integer;                                          // laufende Zeile
    TS: TTextStyle;                                      // Textausrichtung mit Zeilenumbruch
  begin
    C.Brush.Style := bsSolid;
    C.Brush.Color := clrPanel;
    C.Pen.Color := clrBorder;
    C.Pen.Width := 1;
    C.Rectangle(R);
    C.Brush.Style := bsClear;
    Y := R.Top + Pad;
    C.Font.Name := FONT_UI;
    C.Font.Size := 8;
    C.Font.Style := [];
    C.Font.Color := clrTextDim;
    C.TextOut(R.Left + Pad, Y, ATitle);
    Inc(Y, C.TextHeight('Ag') + Px(2));
    C.Font.Size := 15;
    C.Font.Style := [fsBold];
    C.Font.Color := AValueColor;
    C.TextOut(R.Left + Pad, Y, AValue);
    Inc(Y, C.TextHeight('Ag'));
    C.Font.Size := 8;
    C.Font.Style := [];
    C.Font.Color := clrTextSoft;
    if ASub <> '' then
    begin
      // Untertext darf auf zwei Zeilen umbrechen
      TS := C.TextStyle;
      TS.Wordbreak := True;
      TS.SingleLine := False;
      TS.Clipping := True;
      DrawCardSub(C, Types.Rect(R.Left + Pad, Y, R.Right - Pad, R.Bottom - Pad - Px(8)), KeepUnits(ASub));
    end;
  end;

begin
  // ----- 1. Anderer Reiter -----
  if FMode = 1 then
  begin
    PaintBlinkCards;
    Exit;
  end;
  if FMode = 2 then
  begin
    PaintKsqCards;
    Exit;
  end;
  if FMode = 3 then
  begin
    PaintAcCards;
    Exit;
  end;
  // ----- 2. Kartenbreiten -----
  C := PaintCards.Canvas;
  C.Brush.Color := clrWindow;
  C.FillRect(PaintCards.ClientRect);
  Gap := Px(8);
  Pad := Px(10);
  W := PaintCards.Width - 3 * Gap;
  // Verhältnis 1,15 : 1 : 1 : 1 wie im Entwurf
  CW[0] := Round(W * 1.15 / 4.15);
  CW[1] := (W - CW[0]) div 3;
  CW[2] := CW[1];
  CW[3] := W - CW[0] - 2 * CW[1];
  // ----- 3. Karten zeichnen -----
  Ok := FRes.Status = csOk;
  X := 0;
  for I := 0 to 3 do
  begin
    R := Types.Rect(X, 0, X + CW[I], PaintCards.Height);
    { nichts über den Kartenrand hinaus zeichnen (schmales Fenster, 150 %) }
    C.ClipRect := R;
    C.Clipping := True;
    case I of
      0:
        if Ok then
        begin
          Card(Format(_(rsCardStd), [SeriesName(FInput.Series)]), FormatOhm(FRes.R), '', clrTextBright);
          // Widerstand mit Farbringen und Farbnamen darunter
          C.Font.Size := 8;
          C.Font.Color := clrTextSoft;
          C.Brush.Style := bsClear;
          Ringe := BandNames(FBands, ' · ');
          K := 0;
          if C.TextWidth(Ringe) > R.Right - R.Left - 2 * Pad then
          begin
            // zu schmal: nach dem zweiten Ring umbrechen
            K := Pos(' · ', Ringe);
            K := Pos(' · ', Ringe, K + 1);
            if K = 0 then K := Pos(' · ', Ringe);
          end;
          // Oberkante der Farbnamen (eine oder zwei Zeilen)
          if K > 0 then
            BarR.Top := R.Bottom - Pad - 2 * C.TextHeight('Ag')
          else
            BarR.Top := R.Bottom - Pad - C.TextHeight('Ag');
          // Widerstand mit Farbringen, nie über den Farbnamen
          BarR.Bottom := Min(R.Top + Px(80), BarR.Top - Px(4));
          // und nie über dem Wert: dann lieber flacher zeichnen
          BarR.Left := Max(R.Top + Px(58), BarR.Bottom - Px(24));  // hier: Oberkante des Widerstands
          if BarR.Bottom - BarR.Left >= Px(10) then
            DrawResistor(C, Types.Rect(R.Left + Pad, BarR.Left,
              R.Left + Pad + Min(Px(150), R.Right - R.Left - 2 * Pad), BarR.Bottom), FBands);
          C.Font.Size := 8;
          C.Font.Color := clrTextSoft;
          C.Brush.Style := bsClear;
          if K = 0 then
            C.TextOut(R.Left + Pad, BarR.Top, Ringe)
          else
          begin
            C.TextOut(R.Left + Pad, BarR.Top, Copy(Ringe, 1, K - 1));
            C.TextOut(R.Left + Pad, BarR.Top + C.TextHeight('Ag'), Copy(Ringe, K + Length(' · '), MaxInt));
          end;
        end
        else
          Card(Format(_(rsCardStd), [SeriesName(FInput.Series)]), '–', '', clrTextBright);
      1:
        if Ok and (FRes.Strings > 1) then
          Card(_(rsCardCurrent), FormatMilliAmp(FRes.IAct),
            Format(_(rsCardCurrentSubStrings), [FRes.Strings, FormatMilliAmp(FRes.ITotal)]), clrTextBright)
        else if Ok then
          Card(_(rsCardCurrent), FormatMilliAmp(FRes.IAct),
            CurrentSubText(FRes.R, FRes.RCalc, FInput.I), clrTextBright)
        else
          Card(_(rsCardCurrent), '–', '', clrTextBright);
      2:
        if Ok and (FRes.Strings > 1) then
          Card(_(rsCardPower), FormatPower(FRes.PR), Format(_(rsCardPowerSubStrings), [FRes.Strings]), clrTextBright)
        else if Ok then
          Card(_(rsCardPower), FormatPower(FRes.PR), _(rsCardPowerSub), clrTextBright)
        else
          Card(_(rsCardPower), '–', '', clrTextBright);
      3:
        if Ok then
        begin
          Lvl := LoadLevelOf(FRes.Load);
          if FRes.RecommendedW = 0 then
            Card(_(rsCardRating), _(rsCardRatingNone), _(rsCardRatingNoneSub), clrError)
          else
          begin
            case Lvl of
              llOk: ValueColor := clrOk;
              llWarning: ValueColor := clrWarn;
            else
              ValueColor := clrError;
            end;
            if Lvl = llOk then
              Card(_(rsCardRating), FormatRating(FRes.RecommendedW),
                Format(_(rsCardRatingSubOk), [FormatRating(FRes.RefW), FormatPercent(FRes.Load)]), ValueColor)
            else
              Card(_(rsCardRating), FormatRating(FRes.RecommendedW),
                Format(_(rsCardRatingSub), [FormatRating(FRes.RefW), FormatPercent(FRes.Load)]), ValueColor);
          end;
          // Balken: Auslastung der Bezugs-Bauform (RefW), Markierung bei 50 %
          BarR := Types.Rect(R.Left + Pad, R.Bottom - Pad - Px(6), R.Right - Pad, R.Bottom - Pad);
          C.Brush.Style := bsSolid;
          C.Brush.Color := clrDeep;
          C.FillRect(BarR);
          case Lvl of
            llOk: C.Brush.Color := clrOk;
            llWarning: C.Brush.Color := clrWarn;
          else
            C.Brush.Color := clrError;
          end;
          C.FillRect(Types.Rect(BarR.Left, BarR.Top,
            BarR.Left + Round((BarR.Right - BarR.Left) * Min(1, FRes.Load)), BarR.Bottom));
          C.Pen.Color := clrTextDim;
          C.Line((BarR.Left + BarR.Right) div 2, BarR.Top - Px(2), (BarR.Left + BarR.Right) div 2, BarR.Bottom + Px(2));
        end
        else
          Card(_(rsCardRating), '–', '', clrTextBright);
    end;
    C.Clipping := False;
    Inc(X, CW[I] + Gap);
  end;
end;

{==============================================================================
  RECHENWEG
==============================================================================}

{------------------------------------------------------------------------------
  RechenwegLines
------------------------------------------------------------------------------
  Schritte des Rechenwegs mit den aktuellen Zahlen
------------------------------------------------------------------------------}
function TFormMain.RechenwegLines: TStringArray;
var
  Over: string;                                          // Zusatz "(> 50 %)"
  StepW: Double;                                         // Bauform, die Schritt 4 nennt (¼ W oder die empfohlene)
  StepLoad: Double;                                      // deren Auslastung
  Step4: string;                                         // Vorlage Schritt 4 (ein Strang / je Widerstand)
  Step4None: string;                                     // ... wenn keine Bauform reicht
  Step6: string;                                         // Vorlage Schritt 6 (ein Strang / alle Stränge)
  PLedPct: Integer;                                      // Anteil der LEDs an der Gesamtleistung in ganzen %
begin
  Result := nil;
  if FRes.Status <> csOk then
  begin
    SetLength(Result, 1);
    Result[0] := StatusText(FRes.Status);
    Exit;
  end;
  SetLength(Result, 6);
  if FInput.N > 1 then
    Result[0] := Format(_(rsStep1N), [FormatVolt(FInput.U), FInput.N, FormatVolt(FInput.Ud), FormatVolt(FRes.UR)])
  else
    Result[0] := Format(_(rsStep1), [FormatVolt(FInput.U), FormatVolt(FInput.Ud), FormatVolt(FRes.UR)]);
  Result[1] := ExactStd(Format(_(rsStep2), [FormatVolt(FRes.UR), FormatNum(FInput.I, 4, 3),
    FormatOhm(FRes.RCalc), SeriesName(FInput.Series), FormatOhm(FRes.R)]),
    SeriesName(FInput.Series), FRes.RCalc, FRes.R);
  if FRes.Strings > 1 then
    Result[2] := Format(_(rsStep3Strings), [FormatVolt(FRes.UR), FormatOhm(FRes.R), FormatMilliAmp(FRes.IAct),
      FRes.Strings, FormatMilliAmp(FRes.ITotal)])
  else
    Result[2] := Format(_(rsStep3), [FormatVolt(FRes.UR), FormatOhm(FRes.R), FormatMilliAmp(FRes.IAct)]);
  // Braucht es mehr als ¼ W, begründet der Rechenweg die Empfehlung mit der
  // Auslastung von ¼ W («¼ W zu 66 % ausgelastet (> 50 %) → ½ W»), sonst
  // nennt er die empfohlene Bauform selbst («⅛ W zu 26 % ausgelastet → ⅛ W»).
  if FRes.RecommendedW > FInput.RatingW then
  begin
    StepW := FInput.RatingW;
    StepLoad := FRes.LoadStd;
  end
  else
  begin
    StepW := FRes.RefW;
    StepLoad := FRes.Load;
  end;
  if StepLoad > LOAD_WARN then Over := _(rsStep4Over50) else Over := '';
  // Liegt die Empfehlung zwei Stufen über ¼ W (z. B. 1 W), auch die Stufe
  // dazwischen begründen: «¼ W zu 144 % (> 50 %; ½ W: 72 %) → 1 W»
  if (FRes.RecommendedW > 2 * FInput.RatingW + 1e-9) and (FRes.PR > 0) then
    Over := Format(_(rsStep4Over50Next), [FormatRating(FRes.RecommendedW / 2),
      FormatPercent(FRes.PR / (FRes.RecommendedW / 2))]);
  // bei Strängen parallel gilt die Leistung je Widerstand (jeder Strang hat seinen eigenen)
  if FRes.Strings > 1 then
  begin
    Step4 := rsStep4Strings;
    Step4None := rsStep4NoneStrings;
  end
  else
  begin
    Step4 := rsStep4;
    Step4None := rsStep4None;
  end;
  if FRes.RecommendedW = 0 then
    Result[3] := Format(_(Step4None), [FormatVolt(FRes.UR), FormatMilliAmp(FRes.IAct), FormatPower(FRes.PR)])
  else
    Result[3] := Format(_(Step4), [FormatVolt(FRes.UR), FormatMilliAmp(FRes.IAct), FormatPower(FRes.PR),
      FormatRating(StepW), FormatPercent(StepLoad), Over, FormatRating(FRes.RecommendedW)]);
  Result[4] := Format(_(rsStep5), [FormatPower(FRes.PR), Round(RTH_QUARTER_WATT * 0.25 / Max(FRes.RefW, 0.001)),  // R_th der Bezugs-Bauform
    Round(FRes.TempRise), FormatRating(FRes.RefW)]);
  // Aufteilung: was in den LEDs ankommt und was die Widerstände verheizen.
  // Der Widerstand bekommt den Rest auf 100 %, damit die Summe immer stimmt.
  if FRes.PTotal > 0 then PLedPct := Round(FRes.PLed / FRes.PTotal * 100) else PLedPct := 0;
  if FRes.Strings > 1 then Step6 := rsStep6Strings else Step6 := rsStep6;
  Result[5] := Format(_(Step6), [FormatPower(FRes.PLed), FormatPercent(PLedPct / 100),
    FormatPower(FRes.PTotal - FRes.PLed), FormatPercent((100 - PLedPct) / 100), FormatPower(FRes.PTotal)]);
end;

{------------------------------------------------------------------------------
  RechenwegLegend
------------------------------------------------------------------------------
  Erklärung der Zeichen im Rechenweg des aktuellen Reiters (mit
  Auszeichnung)
------------------------------------------------------------------------------}
function TFormMain.RechenwegLegend: string;
begin
  if FMode = 1 then
  begin
    if FBRes.Status <> bsOk then Exit('');
    if FBInput.Circuit = bcMulti then Result := _(rsLegendMulti) else Result := _(rsLegend555);
  end
  else if FMode = 2 then
  begin
    if FKRes.Status <> ksOk then Exit('');
    if FKInput.Circuit = kcLM317 then Result := _(rsLegendLM) else Result := _(rsLegendKT);
  end
  else if FMode = 3 then
  begin
    if FARes.Status <> asOk then Exit('');
    if FAInput.Circuit = acSimple then Result := _(rsLegendAcS) else Result := _(rsLegendAcB);
  end
  else
  begin
    if FRes.Status <> csOk then Exit('');
    if FInput.N > 1 then Result := _(rsLegendRN) else Result := _(rsLegendR);
  end;
end;

{------------------------------------------------------------------------------
  CopyText
------------------------------------------------------------------------------
  Resultat, kompletter Rechenweg und Zeichen-Erklärung als einfacher Text
------------------------------------------------------------------------------}
function TFormMain.CopyText: string;
var
  SL: TStringList;                                       // Zeilen
  L: TStringArray;                                       // Schritte des Rechenwegs
  Legend: string;                                        // Zeichen-Erklärung
  Ok: Boolean;                                           // Rechnung gültig
  I: Integer;                                            // Zähler
begin
  if FMode = 1 then
  begin
    Result := BlinkSummary;
    L := BlinkRechenwegLines;
    Ok := FBRes.Status = bsOk;
  end
  else if FMode = 2 then
  begin
    Result := KsqSummary;
    L := KsqRechenwegLines;
    Ok := FKRes.Status = ksOk;
  end
  else if FMode = 3 then
  begin
    Result := AcSummary;
    L := AcRechenwegLines;
    Ok := FARes.Status = asOk;
  end
  else
  begin
    Result := ResultSummary;
    L := RechenwegLines;
    Ok := FRes.Status = csOk;
  end;
  if not Ok then Exit;                                   // nur die Fehlermeldung
  SL := TStringList.Create;
  try
    SL.Text := Result;
    SL.Add('');
    SL.Add(_(rsCopySteps));
    for I := 0 to High(L) do
      SL.Add(IntToStr(I + 1) + '. ' + RichPlain(L[I]));
    Legend := RechenwegLegend;
    if Legend <> '' then
    begin
      SL.Add('');
      SL.Add(_(rsCopyLegend) + ' ' + RichPlain(Legend));
    end;
    Result := SL.Text;
  finally
    SL.Free;
  end;
end;

{------------------------------------------------------------------------------
  UpdateRechenwegHeight
------------------------------------------------------------------------------
  Höhe des Rechenweg-Bereichs je nach auf-/zugeklappt setzen
------------------------------------------------------------------------------}
procedure TFormMain.UpdateRechenwegHeight;
var
  NeuH, Mehr: Integer;                                   // neue Höhe, zusätzlicher Platzbedarf
begin
  if FRechenwegOpen and (FMode = 0) then
    NeuH := Px(223)                                      // sechs Schritte (mit Aufteilung der Leistung) und Zeichen-Erklärung
  else if FRechenwegOpen then
    NeuH := Px(200)                                      // fünf Schritte und die Zeichen-Erklärung (zwei Zeilen)
  else
    NeuH := Px(30);
  Mehr := NeuH - PanelRechenweg.Height;
  { Unterkante behalten und nach oben wachsen: nur Height setzen schiebt
    das Feld unter die Statuszeile (alBottom ordnet nach Top) }
  PanelRechenweg.SetBounds(PanelRechenweg.Left, PanelRechenweg.Top - Mehr,
    PanelRechenweg.Width, NeuH);
  { Die Fensterhöhe bleibt gleich: der Rechenweg nimmt den Platz von
    Schaltplan und LED-Vorschau (die linke Spalte rollt, wenn es eng wird).
    Ein Mitwachsen des Fensters lief mit Mindesthöhe und Bildschirmgrenze
    bei 150-200 % aus dem Ruder (Live-Test 30.10.) }
end;

{------------------------------------------------------------------------------
  PanelLeftResize
------------------------------------------------------------------------------
  LED-Vorschau füllt die linke Spalte bis unten; reicht die Höhe nicht,
  rollt die Spalte (Mindesthöhe der Vorschau)
------------------------------------------------------------------------------}
procedure TFormMain.PanelLeftResize(Sender: TObject);
var
  W: Integer;                                            // nötige Breite der Spalte
begin
  // Reicht die Höhe nicht (z. B. Konstantstrom bei 150-200 %), erscheint eine
  // Bildlaufleiste. Dann wird die Spalte um deren Breite breiter, damit die
  // Auswahllisten rechts nicht angeschnitten sind (VM-Test 17.11.2026).
  W := Px(270);
  if PanelPreview.Top + PanelPreview.Constraints.MinHeight + Px(8) > PanelLeft.ClientHeight then
    Inc(W, GetSystemMetrics(SM_CXVSCROLL));
  if PanelLeft.Width <> W then
    PanelLeft.Width := W;
  PanelPreview.Height := Max(PanelPreview.Constraints.MinHeight,
    PanelLeft.ClientHeight - PanelPreview.Top - Px(8));
end;

{------------------------------------------------------------------------------
  FormShowPlatz
------------------------------------------------------------------------------
  beim ersten Anzeigen: zu wenig Platz für die LED-Vorschau prüfen
------------------------------------------------------------------------------}
procedure TFormMain.FormShowPlatz(Sender: TObject);
begin
  OnShow := nil;
  FShown := True;                                        // ab jetzt rechnet der Benutzer
  { erst nach dem Anzeigen: dann ist das Fenster schon auf den Bildschirm
    begrenzt (uSkalierung) und die Höhen stimmen }
  Application.QueueAsyncCall(@RechenwegZuBeiPlatzmangel, 0);
end;

{------------------------------------------------------------------------------
  RechenwegZuBeiPlatzmangel
------------------------------------------------------------------------------
  Rechenweg zuklappen, wenn das Fenster auf einen kleinen Bildschirm
  begrenzt wurde und die LED-Vorschau sonst verschwindet (200 %)
------------------------------------------------------------------------------}
procedure TFormMain.RechenwegZuBeiPlatzmangel(Data: PtrInt);
begin
  // zu wenig Platz für LED-Vorschau oder Schaltplan (z. B. 200 % auf Full HD)
  if FRechenwegOpen and ((PaintLed.Height < Px(120)) or (PaintSchematic.Height < Px(180))) then
  begin
    FRechenwegOpen := False;
    UpdateRechenwegHeight;
    PaintRechenweg.Invalidate;
  end;
end;

{------------------------------------------------------------------------------
  PaintRechenwegPaint
------------------------------------------------------------------------------
  Zeichnet den Rechenweg: Kopfzeile mit Pfeil und «Kopieren», darunter die
  Schritte mit den aktuellen Zahlen und die Zeichen-Erklärung.
  Ablauf:
    1. Rahmen und Kopfzeile: Dreieck auf/zu, «Rechenweg», Knopf «Kopieren», Hinweis auf das Datenblatt (Schrift wird kleiner, wenn der Platz nicht reicht)
    2. Zugeklappt: fertig
    3. Schritte des aktuellen Reiters mit den aktuellen Zahlen
    4. Zeichen-Erklärung, bei Bedarf auf zwei Zeilen umbrochen (nur zwischen den Einträgen « · »)
------------------------------------------------------------------------------}
procedure TFormMain.PaintRechenwegPaint(Sender: TObject);
var
  C: TCanvas;                                            // Zeichenfläche
  R: TRect;                                              // ganzer Bereich
  HeadH, LineH: Integer;                                 // Höhe Kopfzeile und Textzeile
  L: TStringArray;                                       // Schritte
  I, Y: Integer;                                         // Zähler und Zeile
  Mid: Integer;                                          // Mitte der Kopfzeile
  Ok: Boolean;                                           // Rechnung gültig
  HintText: string;                                      // Hinweis zum Datenblatt
  HintX: Integer;                                        // frühester Anfang des Hinweises
  HintRight: Integer;                                    // rechter Rand des Hinweises (vor dem Knopf)
  BtnText: string;                                       // Beschriftung des Kopier-Knopfs
  BtnW: Integer;                                         // Breite des Kopier-Knopfs
  Legend: string;                                        // Zeichen-Erklärung
  Teile: TStringArray;                                   // Einträge der Zeichen-Erklärung
  Zeile: string;                                         // Zeile der Zeichen-Erklärung im Aufbau
  Rest: string;                                          // noch nicht ausgegebener Teil eines Fehlertexts
  LegX, LegY, LegW: Integer;                             // Anfang, Zeile und Breite der Zeichen-Erklärung
begin
  // ----- 1. Rahmen und Kopfzeile -----
  C := PaintRechenweg.Canvas;
  R := PaintRechenweg.ClientRect;
  C.Brush.Color := RGBToColor($1A, $1D, $22);
  C.Pen.Color := clrBorder;
  C.Rectangle(R);
  C.Font.Name := FONT_UI;
  C.Font.Size := 9;
  C.Font.Style := [];
  HeadH := Px(28);
  // kleines Dreieck (auf = nach unten, zu = nach rechts) selbst zeichnen,
  // nicht jede Schrift hat die Pfeilzeichen
  C.Brush.Color := clrText;
  C.Pen.Color := clrText;
  Mid := R.Top + HeadH div 2;
  if FRechenwegOpen then
    C.Polygon([Point(R.Left + Px(10), Mid - Px(3)), Point(R.Left + Px(18), Mid - Px(3)), Point(R.Left + Px(14), Mid + Px(2))])
  else
    C.Polygon([Point(R.Left + Px(12), Mid - Px(4)), Point(R.Left + Px(17), Mid), Point(R.Left + Px(12), Mid + Px(4))]);
  C.Brush.Style := bsClear;
  C.Font.Color := clrText;
  C.TextOut(R.Left + Px(24), R.Top + (HeadH - C.TextHeight('Ag')) div 2, _(rsRechenweg));
  // Hinweis rechts in der Kopfzeile, auch zugeklappt sichtbar: Vorgaben sind
  // nur Richtwerte. Schrift wird kleiner, wenn der Platz nicht reicht.
  HintX := R.Left + Px(24) + C.TextWidth(_(rsRechenweg)) + Px(24);
  // Knopf «Kopieren» ganz rechts (auch zugeklappt): kopiert Resultat und Rechenweg
  if FCopied then BtnText := _(rsCopiedBtn) else BtnText := _(rsCopyBtn);
  BtnW := Max(C.TextWidth(_(rsCopyBtn)), C.TextWidth(_(rsCopiedBtn))) + Px(20);
  FCopyBtn := Rect(R.Right - Px(8) - BtnW, R.Top + Px(4), R.Right - Px(8), R.Top + HeadH - Px(4));
  C.Brush.Style := bsSolid;
  C.Brush.Color := clrPanel;
  C.Pen.Color := clrBorder;
  C.RoundRect(FCopyBtn, Px(8), Px(8));
  C.Brush.Style := bsClear;
  if FCopied then C.Font.Color := clrOk else C.Font.Color := clrText;
  C.TextOut((FCopyBtn.Left + FCopyBtn.Right - C.TextWidth(BtnText)) div 2,
    (FCopyBtn.Top + FCopyBtn.Bottom - C.TextHeight('Ag')) div 2, BtnText);
  HintRight := FCopyBtn.Left - Px(14);
  HintText := _(rsHintDatasheet);
  C.Font.Color := clrTextSoft;
  while (C.Font.Size > 7) and (C.TextWidth(HintText) > HintRight - HintX) do
    C.Font.Size := C.Font.Size - 1;
  if C.TextWidth(HintText) <= HintRight - HintX then
    C.TextOut(HintRight - C.TextWidth(HintText),
      R.Top + (HeadH - C.TextHeight('Ag')) div 2, HintText);
  C.Font.Size := 9;
  C.Font.Color := clrText;
  // ----- 2. Zugeklappt: fertig -----
  if not FRechenwegOpen then Exit;
  // ----- 3. Schritte -----
  C.Line(R.Left, R.Top + HeadH, R.Right, R.Top + HeadH);

  if FMode = 1 then
  begin
    L := BlinkRechenwegLines;
    Ok := FBRes.Status = bsOk;
  end
  else if FMode = 2 then
  begin
    L := KsqRechenwegLines;
    Ok := FKRes.Status = ksOk;
  end
  else if FMode = 3 then
  begin
    L := AcRechenwegLines;
    Ok := FARes.Status = asOk;
  end
  else
  begin
    L := RechenwegLines;
    Ok := FRes.Status = csOk;
  end;
  LineH := Px(23);
  Y := R.Top + HeadH + Px(6);
  for I := 0 to High(L) do
  begin
    if Ok then
    begin
      C.Font.Color := clrAccent;
      C.TextOut(R.Left + Px(14), Y, IntToStr(I + 1));
      DrawRich(C, R.Left + Px(40), Y, L[I], clrText, clrTextBright);
    end
    else
    begin
      // Fehlertext mit Abhilfe kann länger sein als eine Zeile: an Leerzeichen umbrechen
      Rest := L[I];
      while Rest <> '' do
      begin
        Zeile := Rest;
        while (RichWidth(C, Zeile) > R.Right - R.Left - Px(28)) and (Pos(' ', Zeile) > 0) do
          Zeile := Copy(Zeile, 1, LastDelimiter(' ', Zeile) - 1);
        DrawRich(C, R.Left + Px(14), Y, Zeile, clrError, clrError);
        Rest := TrimLeft(Copy(Rest, Length(Zeile) + 1, MaxInt));
        if Rest <> '' then Inc(Y, LineH);
      end;
    end;
    Inc(Y, LineH);
  end;
  // ----- 4. Erklärung der Zeichen -----
  // gleiche Schrift wie der Rechenweg, bei Bedarf
  // zweizeilig (Umbruch nur zwischen den Einträgen « · »)
  Legend := RechenwegLegend;
  if Legend <> '' then
  begin
    C.Font.Size := 9;
    C.Font.Color := clrAccent;
    C.TextOut(R.Left + Px(14), Y + Px(4), _(rsCopyLegend));
    LegX := R.Left + Px(14) + C.TextWidth(_(rsCopyLegend)) + Px(8);
    LegW := R.Right - Px(14) - LegX;
    Teile := Legend.Split([' · ']);
    Zeile := '';
    LegY := Y + Px(4);
    for I := 0 to High(Teile) do
    begin
      if (Zeile <> '') and (RichWidth(C, Zeile + ' · ' + Teile[I]) > LegW) then
      begin
        DrawRich(C, LegX, LegY, Zeile, clrText, clrTextBright);
        Inc(LegY, Px(19));
        Zeile := Teile[I];
      end
      else if Zeile = '' then
        Zeile := Teile[I]
      else
        Zeile := Zeile + ' · ' + Teile[I];
    end;
    if Zeile <> '' then
      DrawRich(C, LegX, LegY, Zeile, clrText, clrTextBright);
  end;
end;

{==============================================================================
  DANKFENSTER
==============================================================================
  Einmal pro neuer Haupt- oder Unterversion (THANKS_VERSION) nach der ersten
  erfolgreichen Berechnung des Benutzers, nie beim Start: kleines, nicht
  modales Fenster oben rechts über dem Schaltplan mit Dank, Ko-fi-Knopf und
  «Schliessen». Es erscheint erst nach 3 s ohne neue Eingabe, damit es niemanden
  beim Tippen stört, und kommt in dieser Version nicht wieder.
==============================================================================}

{------------------------------------------------------------------------------
  DankErgebnisOk
------------------------------------------------------------------------------
  Liefert True, wenn der aktive Reiter ein gültiges Resultat zeigt.
------------------------------------------------------------------------------}
function TFormMain.DankErgebnisOk: Boolean;
begin
  case FMode of
    1: Result := FBRes.Status = bsOk;
    2: Result := FKRes.Status = ksOk;
    3: Result := FARes.Status = asOk;
  else
    Result := FRes.Status = csOk;
  end;
end;

{------------------------------------------------------------------------------
  DankAnstossen
------------------------------------------------------------------------------
  Nach jeder eigenen Eingabe des Benutzers (nicht bei Sprachwechsel, Reiter
  oder Zurücksetzen): Ist das Fenster schon sichtbar, das Dankfenster für
  diese Version noch nicht gekommen und das Resultat gültig, den 3-s-Timer
  neu starten (jede weitere Eingabe schiebt ihn hinaus).
------------------------------------------------------------------------------}
procedure TFormMain.DankAnstossen;
begin
  if FDankDone or not FShown or (FDankTimer = nil) then Exit;
  FDankTimer.Enabled := False;
  if DankErgebnisOk then
    FDankTimer.Enabled := True;
end;

{------------------------------------------------------------------------------
  DankTimerTimer
------------------------------------------------------------------------------
  3 s Ruhe: Dankfenster zeigen, wenn das Resultat noch gültig ist und das
  Hauptfenster vorne ist; sonst bei der nächsten Berechnung erneut versuchen.
------------------------------------------------------------------------------}
procedure TFormMain.DankTimerTimer(Sender: TObject);
var
  L, T: Integer;                                         // Lage des Dankfensters
begin
  FDankTimer.Enabled := False;
  if FDankDone or not DankErgebnisOk or not Active then Exit;
  // kein freier Platz (z. B. 200 % mit offenem Rechenweg): nicht zeigen und
  // nichts merken, bei der nächsten Eingabe erneut versuchen
  if not DankLage(L, T) then Exit;
  FDankDone := True;
  WriteViewSetting(INI_KEY_THANKS, THANKS_VERSION);      // in dieser Version nicht wieder
  DankZeigen(L, T);
end;

{------------------------------------------------------------------------------
  DankLage
------------------------------------------------------------------------------
  Sucht die Lage des Dankfensters (Bildschirmpunkte der linken oberen Ecke),
  ohne Karten, Statuszeile und deren Knöpfe zu verdecken:
    1. Rechenweg offen: unten rechts darin, unterhalb seiner Kopfzeile
    2. sonst oben rechts im Schaltplan, wenn er hoch genug ist
  Liefert False, wenn beides nicht geht (VM-Test 24.11.2026: bei 125-200 %
  wurde das Fenster sonst über «Kopieren» und die Statuszeile geschoben).
------------------------------------------------------------------------------}
function TFormMain.DankLage(out ALeft, ATop: Integer): Boolean;
var
  W, H, TB: Integer;                                     // Grösse samt Titelleiste und Rahmen
  P: TPoint;                                             // Bezugspunkt auf dem Bildschirm
  T: Integer;                                            // Unterkante der Rechenweg-Kopfzeile auf dem Bildschirm
  WA: TRect;                                             // nutzbarer Bildschirmbereich (ohne Taskleiste)
begin
  W := Px(380);
  H := Px(178);
  TB := Px(40);                                          // ungefähre Höhe der Titelleiste samt Rahmen
  WA := Screen.MonitorFromWindow(Handle).WorkareaRect;
  // ----- 1. im offenen Rechenweg -----
  if FRechenwegOpen then
  begin
    P := PaintRechenweg.ClientToScreen(Point(PaintRechenweg.Width, PaintRechenweg.Height));
    T := PaintRechenweg.ClientToScreen(Point(0, Px(28) + Px(6))).Y;
    ALeft := Max(Left, P.X - W - Px(24));
    ATop := Max(T, P.Y - H - TB - Px(8));
    if ATop + H + TB > WA.Bottom then
      ATop := WA.Bottom - H - TB;
    if ATop >= T then
      Exit(True);
  end;
  // ----- 2. oben rechts im Schaltplan -----
  P := PaintSchematic.ClientToScreen(Point(PaintSchematic.Width, 0));
  ALeft := Max(Left, P.X - W - Px(16));
  ATop := P.Y + Px(8);
  Result := (PaintSchematic.Height >= H + TB + Px(16)) and (ATop + H + TB <= WA.Bottom);
end;

{------------------------------------------------------------------------------
  DankZeigen
------------------------------------------------------------------------------
  Legt das Dankfenster an und zeigt es an der Stelle, die DankLage gefunden hat.
  Ablauf:
    1. Fenster ohne Grössenänderung, dunkel wie das Programm
    2. eine Zeichenfläche für Text und Knöpfe
    3. Grösse und Lage
------------------------------------------------------------------------------}
procedure TFormMain.DankZeigen(ALeft, ATop: Integer);
var
  W, H: Integer;                                         // Grösse des Fensters
begin
  // ----- 1. Fenster -----
  FDank := TForm.CreateNew(Self);
  FDank.BorderStyle := bsDialog;
  FDank.Caption := 'LedPreResistor';
  FDank.Color := clrPanel;
  FDank.KeyPreview := True;
  FDank.OnKeyDown := @DankKeyDown;
  FDank.OnClose := @DankClose;
  FDank.PopupParent := Self;
  FDank.PopupMode := pmExplicit;
  // ----- 2. Zeichenfläche -----
  FDankBox := TPaintBox.Create(FDank);
  FDankBox.Parent := FDank;
  FDankBox.Align := alClient;
  FDankBox.OnPaint := @DankPaint;
  FDankBox.OnMouseMove := @DankMouseMove;
  FDankBox.OnMouseUp := @DankMouseUp;
  FDankHover := 0;
  // ----- 3. Grösse und Lage -----
  W := Px(380);
  H := Px(178);
  FDank.ClientWidth := W;
  FDank.ClientHeight := H;
  FDank.Position := poDesigned;
  FDank.Left := ALeft;                                   // Lage aus DankLage
  FDank.Top := ATop;
  FDank.Show;
end;

{------------------------------------------------------------------------------
  DankPaint
------------------------------------------------------------------------------
  Zeichnet das Dankfenster: Titel, Kernsatz (umbrochen), kleiner Fusstext,
  unten rechts Ko-fi-Knopf (Elospeed-Standard) und «Schliessen».
------------------------------------------------------------------------------}
procedure TFormMain.DankPaint(Sender: TObject);
var
  C: TCanvas;                                            // Zeichenfläche
  R, TR: TRect;                                          // ganzer Bereich, Textbereich
  TS: TTextStyle;                                        // Umbruch für den Text
  Y, BtnH, KW, SW: Integer;                              // Zeile, Knopfhöhe, Knopfbreiten
begin
  C := FDankBox.Canvas;
  R := FDankBox.ClientRect;
  C.Brush.Color := clrPanel;
  C.FillRect(R);
  // Titel
  C.Brush.Style := bsClear;
  C.Font.Name := FONT_UI;
  C.Font.Size := 12;
  C.Font.Style := [fsBold];
  C.Font.Color := clrTextBright;
  Y := Px(14);
  C.TextOut(Px(18), Y, _(rsDankTitel));
  Inc(Y, C.TextHeight('Ag') + Px(6));
  // Kernsatz, bei Bedarf umbrochen
  C.Font.Size := 10;
  C.Font.Style := [];
  C.Font.Color := clrText;
  TS := C.TextStyle;
  TS.Wordbreak := True;
  TS.SingleLine := False;
  TR := Rect(Px(18), Y, R.Right - Px(18), Y + 2 * C.TextHeight('Ag') + Px(2));
  C.TextRect(TR, TR.Left, TR.Top, _(rsDankText), TS);
  Y := TR.Bottom + Px(8);
  // Knöpfe unten: rechts «Schliessen», links daneben Ko-fi
  BtnH := Px(26);
  C.Font.Size := 9;
  C.Font.Style := [];
  SW := C.TextWidth(_(rsDankSchliessen)) + Px(24);
  FDankClose := Rect(R.Right - Px(14) - SW, R.Bottom - Px(14) - BtnH, R.Right - Px(14), R.Bottom - Px(14));
  C.Brush.Style := bsSolid;
  if FDankHover = 2 then C.Brush.Color := clrBorder else C.Brush.Color := clrBar;
  C.Pen.Color := clrBorder;
  C.RoundRect(FDankClose, Px(8), Px(8));
  C.Brush.Style := bsClear;
  C.Font.Color := clrText;
  C.TextOut((FDankClose.Left + FDankClose.Right - C.TextWidth(_(rsDankSchliessen))) div 2,
    (FDankClose.Top + FDankClose.Bottom - C.TextHeight('Ag')) div 2, _(rsDankSchliessen));
  C.Font.Style := [fsBold];
  KW := KofiButtonWidth(C, _(rsKofi), Screen.PixelsPerInch);
  FDankKofi := Rect(FDankClose.Left - Px(10) - KW, FDankClose.Top, FDankClose.Left - Px(10), FDankClose.Bottom);
  DrawKofiButton(C, FDankKofi, _(rsKofi), FDankHover = 1, clrPanel, Screen.PixelsPerInch, Application.Icon);
  // Fusstext klein, zwischen Kernsatz und Knöpfen
  C.Brush.Style := bsClear;
  C.Font.Size := 8;
  C.Font.Style := [];
  C.Font.Color := clrTextDim;
  TR := Rect(Px(18), Y, R.Right - Px(18), FDankClose.Top - Px(6));
  C.TextRect(TR, TR.Left, TR.Top, _(rsDankFuss), TS);
end;

{------------------------------------------------------------------------------
  DankMouseMove
------------------------------------------------------------------------------
  Hand-Zeiger und Hervorhebung über den beiden Knöpfen
------------------------------------------------------------------------------}
procedure TFormMain.DankMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
var
  H: Integer;                                            // neuer Zustand
begin
  if PtInRect(FDankKofi, Point(X, Y)) then H := 1
  else if PtInRect(FDankClose, Point(X, Y)) then H := 2
  else H := 0;
  if H > 0 then FDankBox.Cursor := crHandPoint else FDankBox.Cursor := crDefault;
  if H <> FDankHover then
  begin
    FDankHover := H;
    FDankBox.Invalidate;
  end;
end;

{------------------------------------------------------------------------------
  DankMouseUp
------------------------------------------------------------------------------
  Ko-fi: Seite im Browser öffnen und schliessen; «Schliessen»: schliessen
------------------------------------------------------------------------------}
procedure TFormMain.DankMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if Button <> mbLeft then Exit;
  if PtInRect(FDankKofi, Point(X, Y)) then
  begin
    OpenURL(KOFI_URL);
    FDank.Close;
  end
  else if PtInRect(FDankClose, Point(X, Y)) then
    FDank.Close;
end;

{------------------------------------------------------------------------------
  DankKeyDown
------------------------------------------------------------------------------
  Esc oder Eingabe schliesst das Dankfenster
------------------------------------------------------------------------------}
procedure TFormMain.DankKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_ESCAPE) or (Key = VK_RETURN) then
  begin
    Key := 0;
    FDank.Close;
  end;
end;

{------------------------------------------------------------------------------
  DankClose
------------------------------------------------------------------------------
  Fenster freigeben und Fokus zurück ins Hauptfenster
------------------------------------------------------------------------------}
procedure TFormMain.DankClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  CloseAction := caFree;
  FDank := nil;
  FDankBox := nil;
  Self.SetFocus;
end;

{------------------------------------------------------------------------------
  PaintRechenwegMouseUp
------------------------------------------------------------------------------
  Klick in die Kopfzeile des Rechenwegs: auf «Kopieren» kopieren, sonst auf-
  oder zuklappen.
------------------------------------------------------------------------------}
procedure TFormMain.PaintRechenwegMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if Button <> mbLeft then Exit;
  // Klick auf den Knopf kopiert, sonst klappt die Kopfzeile auf oder zu
  if PtInRect(FCopyBtn, Point(X, Y)) then
    CopyClick(Sender)
  else if Y <= Px(28) then
    RechenwegToggle(Sender);
end;

{------------------------------------------------------------------------------
  PaintRechenwegMouseMove
------------------------------------------------------------------------------
  Hand-Zeiger über der Kopfzeile des Rechenwegs
------------------------------------------------------------------------------}
procedure TFormMain.PaintRechenwegMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
begin
  if (Y <= Px(28)) then
    PaintRechenweg.Cursor := crHandPoint
  else
    PaintRechenweg.Cursor := crDefault;
end;

{------------------------------------------------------------------------------
  RechenwegToggle
------------------------------------------------------------------------------
  Rechenweg auf- oder zuklappen
------------------------------------------------------------------------------}
procedure TFormMain.RechenwegToggle(Sender: TObject);
begin
  FRechenwegOpen := not FRechenwegOpen;
  UpdateRechenwegHeight;
  PaintRechenweg.Invalidate;
end;

{==============================================================================
  STATUSZEILE UND KO-FI-KNOPF
==============================================================================}

{------------------------------------------------------------------------------
  PaintStatusPaint
------------------------------------------------------------------------------
  Zeichnet die Statuszeile: farbiges Kästchen (OK / Hinweis / Fehler) und
  den Text dazu.
  Ablauf:
    1. Hintergrund mit Trennlinie oben
    2. Kästchen-Text, Statustext und Farben je Reiter bestimmen: Fehler (rot), Hinweis (gelb) oder OK (grün) mit Auslastung
    3. Kästchen mit selbst gezeichnetem Symbol (Haken, Warndreieck, Kreuz) und Text daneben
------------------------------------------------------------------------------}
procedure TFormMain.PaintStatusPaint(Sender: TObject);
var
  Avail: Integer;                                        // Platz für den Text rechts vom Chip
  C: TCanvas;                                            // Zeichenfläche
  R, Chip: TRect;                                        // Bereich und Hinweis-Kästchen
  ChipText, Txt: string;                                 // Texte
  Fore, Back: TColor;                                    // Farben des Kästchens
  Lvl: TLoadLevel;                                       // Bewertung
  X: Integer;                                            // laufende Position
  Sym: Integer;                                          // Symbol: 0 = Haken, 1 = Warndreieck, 2 = Kreuz
  IconW: Integer;                                        // Platz für das Symbol
  IX, IY: Integer;                                       // Lage des Symbols
begin
  // ----- 1. Hintergrund -----
  C := PaintStatus.Canvas;
  R := PaintStatus.ClientRect;
  C.Brush.Color := clrBar;
  C.FillRect(R);
  C.Pen.Color := clrBorder;
  C.Line(R.Left, R.Top, R.Right, R.Top);
  C.Font.Name := FONT_UI;
  C.Font.Size := 9;
  C.Font.Style := [];
  // ----- 2. Text und Farben bestimmen -----
  X := R.Left + Px(10);
  if FMode = 1 then
    BlinkStatus(ChipText, Txt, Sym, Fore, Back)
  else if FMode = 2 then
    KsqStatus(ChipText, Txt, Sym, Fore, Back)
  else if FMode = 3 then
    AcStatus(ChipText, Txt, Sym, Fore, Back)
  else if FRes.Status <> csOk then
  begin
    ChipText := '';
    Sym := 2;
    Fore := clrError;
    Back := clrErrorBack;
    Txt := StatusText(FRes.Status);
  end
  else
  begin
    Lvl := LoadLevelOf(FRes.Load);
    case Lvl of
      llOk: begin Fore := clrOk; Back := clrOkBack; Sym := 0; end;
      llWarning: begin Fore := clrWarn; Back := clrWarnBack; Sym := 1; end;
    else
      begin Fore := clrError; Back := clrErrorBack; Sym := 1; end;
    end;
    ChipText := Format(_(rsStatusLoad), [FormatPercent(FRes.Load)]);
    if FRes.RecommendedW = 0 then
      Txt := Format(_(rsStatusNone), [FormatRating(FRes.RefW), Round(FRes.TempRise)])
    else if (Lvl = llOk) and (FRes.RecommendedW > FInput.RatingW) then
      Txt := Format(_(rsStatusOkStd), [FormatRating(FRes.RefW), Round(FRes.TempRise),
        FormatPercent(FRes.LoadStd)])
    else if Lvl = llOk then
      Txt := Format(_(rsStatusOk), [FormatRating(FRes.RefW), Round(FRes.TempRise)])
    else
      Txt := Format(_(rsStatusWarn), [FormatRating(FRes.RefW), Round(FRes.TempRise),
        FormatRating(FRes.RecommendedW)]);
    Txt := Txt + '   ·   ' + Format(_(rsStatusTotal), [FormatPower(FRes.PTotal)]);
    if FRes.Strings > 1 then
      Txt := Txt + ' ' + Format(_(rsStatusStrings), [FRes.Strings]);
  end;
  // ----- 3. Hinweis-Kästchen mit selbst gezeichnetem Symbol (Haken, Warndreieck, Kreuz) -----
  IconW := Px(14);
  Chip := Types.Rect(X, R.Top + Px(4), X + IconW + C.TextWidth(ChipText) + Px(14), R.Bottom - Px(3));
  C.Brush.Color := Back;
  C.Pen.Color := Fore;
  C.Pen.Width := 1;
  C.Rectangle(Chip);
  IX := Chip.Left + Px(5);
  IY := (Chip.Top + Chip.Bottom) div 2;
  C.Pen.Width := Max(1, Px(2));
  case Sym of
    0: C.PolyLine([Point(IX, IY), Point(IX + Px(3), IY + Px(3)), Point(IX + Px(9), IY - Px(4))]);
    1: begin
         C.Brush.Color := Fore;
         C.Pen.Width := 1;
         C.Polygon([Point(IX + Px(5), IY - Px(6)), Point(IX + Px(10), IY + Px(5)), Point(IX, IY + Px(5))]);
         C.Pen.Color := Back;
         C.Line(IX + Px(5), IY - Px(2), IX + Px(5), IY + Px(2));
         C.Line(IX + Px(5), IY + Px(3), IX + Px(5), IY + Px(4));
       end;
  else
    begin
      C.Line(IX, IY - Px(4), IX + Px(8), IY + Px(4));
      C.Line(IX, IY + Px(4), IX + Px(8), IY - Px(4));
    end;
  end;
  C.Pen.Width := 1;
  C.Brush.Style := bsClear;
  C.Font.Color := Fore;
  C.TextOut(Chip.Left + Px(6) + IconW, (Chip.Top + Chip.Bottom - C.TextHeight('Ag')) div 2, ChipText);
  C.Font.Color := clrText;
  // Zu lange Texte (z. B. Fehler mit Abhilfe) wortweise kürzen und mit «…»
  // abschliessen; der ganze Text steht umbrochen im Rechenweg.
  Avail := R.Right - (Chip.Right + Px(10)) - Px(6);
  if C.TextWidth(Txt) > Avail then
  begin
    while (Txt <> '') and (C.TextWidth(Txt + ' …') > Avail) and (Pos(' ', Txt) > 0) do
      Txt := Copy(Txt, 1, LastDelimiter(' ', Txt) - 1);
    Txt := TrimRight(Txt) + ' …';
  end;
  C.TextOut(Chip.Right + Px(10), (R.Top + R.Bottom - C.TextHeight('Ag')) div 2, Txt);
end;

{------------------------------------------------------------------------------
  KofiClick
------------------------------------------------------------------------------
  Klick auf den Ko-fi-Knopf: Ko-fi-Seite von Elospeed im Browser öffnen.
------------------------------------------------------------------------------}
procedure TFormMain.KofiClick(Sender: TObject);
begin
  OpenURL(KOFI_URL);
end;

{------------------------------------------------------------------------------
  PaintKofiPaint
------------------------------------------------------------------------------
  Ko-fi-Knopf unten rechts, Elospeed-Standard (gezeichnet in uKofiButton)
------------------------------------------------------------------------------}
procedure TFormMain.PaintKofiPaint(Sender: TObject);
var
  R: TRect;                                              // Bereich des Knopfs
begin
  R := PaintKofi.ClientRect;
  PaintKofi.Canvas.Font.Name := FONT_UI;
  PaintKofi.Canvas.Font.Size := 9;
  PaintKofi.Canvas.Font.Style := [fsBold];
  DrawKofiButton(PaintKofi.Canvas, R, _(rsKofi), FKofiHover, clrBar,
    Screen.PixelsPerInch, Application.Icon);
  // Trennlinie oben wie bei der übrigen Statuszeile
  PaintKofi.Canvas.Pen.Color := clrBorder;
  PaintKofi.Canvas.Line(R.Left, R.Top, R.Right, R.Top);
end;

{------------------------------------------------------------------------------
  PaintKofiMouseEnter
------------------------------------------------------------------------------
  Maus über dem Ko-fi-Knopf: Knopf etwas heller zeichnen.
------------------------------------------------------------------------------}
procedure TFormMain.PaintKofiMouseEnter(Sender: TObject);
begin
  FKofiHover := True;
  PaintKofi.Invalidate;
end;

{------------------------------------------------------------------------------
  PaintKofiMouseLeave
------------------------------------------------------------------------------
  Maus hat den Ko-fi-Knopf verlassen: wieder normal zeichnen.
------------------------------------------------------------------------------}
procedure TFormMain.PaintKofiMouseLeave(Sender: TObject);
begin
  FKofiHover := False;
  PaintKofi.Invalidate;
end;

{==============================================================================
  KOPIEREN, TASTEN, ZURÜCKSETZEN, INFO
==============================================================================}

{------------------------------------------------------------------------------
  ResultSummary
------------------------------------------------------------------------------
  Zusammenfassung für die Zwischenablage
------------------------------------------------------------------------------}
function TFormMain.ResultSummary: string;
var
  LedName: string;                                       // Farbname
  SL: TStringList;                                       // Zeilen
begin
  Result := '';
  if FRes.Status <> csOk then
    Exit(StatusText(FRes.Status));
  LedName := LedColorName;                               // klein wie im Schaltplan («LED weiss»)
  SL := TStringList.Create;
  try
    SL.Add(Format(_(rsCopyTitle), [APP_VER]));
    SL.Add(StringReplace(Format(_(rsCopyInput), [FormatVolt(FInput.U), FInput.N, LedName,
      FormatVolt(FInput.Ud), FormatMilliAmp(FInput.I)]), '_', '', [rfReplaceAll]));
    SL.Add(Format(_(rsCopyStd), [FormatOhm(FRes.R), SeriesName(FInput.Series),
      BandNames(FBands, '-'), FormatOhm(FRes.RCalc)]));
    if FRes.Strings > 1 then
    begin
      // Strom und Leistung je Strang bzw. Widerstand klar von den Summen trennen
      SL.Add(Format(_(rsCopyCurrentStrings), [FormatMilliAmp(FRes.IAct)]));
      SL.Add(Format(_(rsCopyStrings), [FRes.Strings, FormatMilliAmp(FRes.ITotal)]));
      SL.Add(Format(_(rsCopyPowerStrings), [FormatPower(FRes.PR), FormatPower(FRes.PTotal - FRes.PLed),
        FormatPower(FRes.PLed), FormatPower(FRes.PTotal)]));
    end
    else
    begin
      SL.Add(Format(_(rsCopyCurrent), [FormatMilliAmp(FRes.IAct)]));
      SL.Add(Format(_(rsCopyPower), [FormatPower(FRes.PR), FormatPower(FRes.PLed), FormatPower(FRes.PTotal)]));
    end;
    if FRes.RecommendedW > 0 then
      SL.Add(Format(_(rsCopyRating), [FormatRating(FRes.RecommendedW), FormatRating(FRes.RefW),
        FormatPercent(FRes.Load)]));
    Result := TrimRight(SL.Text);
  finally
    SL.Free;
  end;
end;

{------------------------------------------------------------------------------
  CopyClick
------------------------------------------------------------------------------
  Knopf «Kopieren» oder Strg+Umschalt+C: CopyText in die Zwischenablage
------------------------------------------------------------------------------}
procedure TFormMain.CopyClick(Sender: TObject);
begin
  Clipboard.AsText := CopyText;
  // kurz «Kopiert ✓» anzeigen
  FCopied := True;
  FCopyTimer.Enabled := False;
  FCopyTimer.Enabled := True;
  PaintRechenweg.Invalidate;
end;

{------------------------------------------------------------------------------
  CopyTimerTimer
------------------------------------------------------------------------------
  «Kopiert ✓» nach kurzer Zeit wieder zu «Kopieren» machen
------------------------------------------------------------------------------}
procedure TFormMain.CopyTimerTimer(Sender: TObject);
begin
  FCopyTimer.Enabled := False;
  FCopied := False;
  PaintRechenweg.Invalidate;
end;

{------------------------------------------------------------------------------
  FormKeyDown
------------------------------------------------------------------------------
  Tastenkürzel ohne Menü: Strg+1/2/3, F1, Strg+Umschalt+C
------------------------------------------------------------------------------}
procedure TFormMain.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  // Strg+Umschalt+C: wie der Knopf «Kopieren» im Rechenweg
  if (Key = VK_C) and (Shift = [ssCtrl, ssShift]) then
  begin
    CopyClick(Sender);
    Key := 0;
  end
  // Strg+1/2/3/4: Reiter wählen
  else if (Shift = [ssCtrl]) and (Key >= VK_1) and (Key <= VK_4) then
  begin
    if FMode <> Key - VK_1 then SwitchMode(Key - VK_1, True);
    Key := 0;
  end
  // F1: LED-Info
  else if (Key = VK_F1) and (Shift = []) then
  begin
    LedInfoClick(Sender);
    Key := 0;
  end;
end;

{------------------------------------------------------------------------------
  ResetClick
------------------------------------------------------------------------------
  Symbol ↺: alle Eingaben auf die Vorgaben zurücksetzen
------------------------------------------------------------------------------}
procedure TFormMain.ResetClick(Sender: TObject);
begin
  FUpdating := True;
  try
    EditU.Text := '12';
    ComboColor.ItemIndex := Ord(lcWhite);
    EditUd.Text := FormatNum(LED_DEFAULT_UD[lcWhite], 2, 1);
    EditI.Text := '20';
    EditN.Text := '1';
    EditStrings.Text := '1';
    EditU2.Text := FormatNum(14.4, 1, 1);
    ComboSeries.ItemIndex := Ord(esE12);
    // Blinkschaltung auf die Vorgaben
    FBTexts := BLINK_DEFAULTS;
    if FMode = 1 then
    begin
      // Reiter Blinkschaltung: rote LED mit 15 mA bei 9 V wie im Beispiel
      EditU.Text := '9';
      ComboColor.ItemIndex := Ord(lcRed);
      EditUd.Text := FormatNum(LED_DEFAULT_UD[lcRed], 2, 1);
      EditI.Text := '15';
    end;
    if FMode = 2 then
      EditN.Text := '2';                                 // Konstantstrom: zwei weisse LEDs im Auto wie im Beispiel
    if FMode = 3 then
      EditU.Text := '16';                                // Wechselstrom: Lichtausgang eines Modellbahn-Trafos
    CheckDiode.Checked := False;
    CheckSym.Checked := True;
    ComboConn.ItemIndex := Ord(cnGnd);
    LoadTimingTexts;
  finally
    FUpdating := False;
  end;
  FLedDirty := True;
  PaintLed.Invalidate;
  Recalc;
end;

{------------------------------------------------------------------------------
  AboutClick
------------------------------------------------------------------------------
  Symbol ⓘ: Fenster «Über LedPreResistor», dunkel wie das Hauptfenster.
  Ablauf: Fenster mit Symbol, Text und Knopf OK für 96 dpi aufbauen,
  mit SkaliereDialog umrechnen, anzeigen, freigeben.
------------------------------------------------------------------------------}
procedure TFormMain.AboutClick(Sender: TObject);
var
  F: TForm;                                              // das Info-Fenster
  Img: TImage;                                           // Programm-Symbol links
  L: TLabel;                                             // Text
  P: TLabel;                                             // Link «Datenschutz»
  B: TButton;                                            // Knopf OK
begin
  // dunkel wie das Hauptfenster (MessageDlg wäre hell); Masse für 96 dpi,
  // SkaliereDialog rechnet sie danach auf die Windows-Skalierung um
  F := TForm.CreateNew(nil);
  try
    F.Caption := _(rsTipAbout);
    F.BorderStyle := bsDialog;
    F.Position := poOwnerFormCenter;
    F.Color := clrPanel;
    F.Font.Name := FONT_UI;
    F.Font.Color := clrText;
    F.Font.Height := -13;
    F.SetBounds(0, 0, 460, 192);
    Img := TImage.Create(F);
    Img.Parent := F;
    Img.SetBounds(20, 20, 48, 48);
    Img.Stretch := True;
    Img.AntialiasingMode := amOn;                        // falls doch gerechnet wird: geglättet
    Img.Picture.Icon.Assign(Application.Icon);
    L := TLabel.Create(F);
    L.Parent := F;
    L.SetBounds(88, 20, 352, 112);                       // Platz für sechs Zeilen
    L.AutoSize := False;
    L.WordWrap := True;
    L.Font.Color := clrTextBright;
    L.Caption := Format(_(rsAbout), [APP_VER]);
    P := TLabel.Create(F);
    P.Parent := F;
    P.SetBounds(88, 154, 200, 18);
    P.Caption := _(rsPrivacy);
    P.Font.Color := clrAccent;
    P.Font.Style := [fsUnderline];
    P.Cursor := crHandPoint;
    P.OnClick := @PrivacyClick;
    B := TButton.Create(F);
    B.Parent := F;
    B.Caption := 'OK';
    B.ModalResult := mrOK;
    B.Default := True;
    B.Cancel := True;                                    // Esc schliesst auch
    B.SetBounds(356, 148, 84, 28);
    SkaliereDialog(F);
    // erst jetzt ist die Grösse in Bildschirm-Pixeln bekannt: die passende
    // Fassung aus der ICO-Datei nehmen (16 bis 256 px), sonst würde die
    // erste hochgerechnet
    Img.Picture.Icon.Current := Img.Picture.Icon.GetBestIndexForSize(Size(Img.Width, Img.Height));
    F.ShowModal;
  finally
    F.Free;
  end;
end;

{------------------------------------------------------------------------------
  PrivacyClick
------------------------------------------------------------------------------
  Link «Datenschutz» im Info-Fenster: Datenschutzerklärung in der gewählten
  Sprache im Standard-Browser öffnen (nach Sprachcode, nicht nach Text)
------------------------------------------------------------------------------}
procedure TFormMain.PrivacyClick(Sender: TObject);
begin
  if LangCode = 'en' then
    OpenURL(PRIVACY_URL_EN)
  else
    OpenURL(PRIVACY_URL_DE);
end;

{------------------------------------------------------------------------------
  LedInfoClick
------------------------------------------------------------------------------
  LED-Symbol oder F1: LED-Info im Browser öffnen
------------------------------------------------------------------------------}
procedure TFormMain.LedInfoClick(Sender: TObject);
begin
  if not ShowLedInfo then
    MessageDlg(_(rsLedInfoFailed), mtError, [mbOK], 0);
end;

{==============================================================================
  REITER UND LINKE SPALTE
==============================================================================}

{------------------------------------------------------------------------------
  LedColorName
------------------------------------------------------------------------------
  Farbname der LED, z. B. "rot"
------------------------------------------------------------------------------}
function TFormMain.LedColorName: string;
begin
  case CurrentLed of
    lcRed: Result := _(rsLedNameRed);
    lcYellow: Result := _(rsLedNameYellow);
    lcGreen: Result := _(rsLedNameGreen);
    lcBlue: Result := _(rsLedNameBlue);
    lcWhite: Result := _(rsLedNameWhite);
  else
    Result := _(rsLedNameInfrared);
  end;
end;

{------------------------------------------------------------------------------
  SwitchMode
------------------------------------------------------------------------------
  Reiter wechseln: 0 = Vorwiderstand, 1 = Blinkschaltung, 2 = Konstantstrom,
  3 = Wechselstrom
------------------------------------------------------------------------------}
procedure TFormMain.SwitchMode(M: Integer; Save: Boolean);
begin
  FMode := M;
  LabelBlinkInfo.Visible := M = 1;
  // Platz unter der LED nur im Blinkmodus (Takt-Angabe)
  if M = 1 then
    PaintLed.BorderSpacing.Bottom := Px(36)
  else
    PaintLed.BorderSpacing.Bottom := 0;
  ModeCaptions;
  LayoutLeft;
  UpdateRechenwegHeight;                                 // Vorwiderstand hat einen Schritt mehr
  UpdateBlink;
  FLedDirty := True;
  PaintTabs.Invalidate;
  PaintLed.Invalidate;
  PaintSchematic.Invalidate;
  PaintCards.Invalidate;
  PaintRechenweg.Invalidate;
  PaintStatus.Invalidate;
  if Save then
    WriteViewSetting(INI_KEY_TAB, M);
end;

{------------------------------------------------------------------------------
  LayoutLeft
------------------------------------------------------------------------------
  Bedienelemente der linken Spalte je nach Reiter anordnen
  Ablauf:
    1. Sichtbarkeit der Felder je Reiter (Vorwiderstand, Blinkschaltung, Konstantstrom, Wechselstrom)
    2. Felder von oben nach unten setzen (Put) und die Tab-Reihenfolge festlegen (Tab)
    3. Zuunterst die LED-Vorschau; danach füllt sie die Spalte bis unten
------------------------------------------------------------------------------}
procedure TFormMain.LayoutLeft;
var
  Blink: Boolean;                                        // Reiter Blinkschaltung
  Ksq: Boolean;                                          // Reiter Konstantstrom
  Ac: Boolean;                                           // Reiter Wechselstrom
  Is555: Boolean;                                        // Schaltung NE555
  Y: Integer;                                            // laufende Zeile (96 dpi)
  Order: Integer;                                        // laufende Tab-Reihenfolge

  {----------------------------------------------------------------------------
    Put
  ----------------------------------------------------------------------------
    Bedienelement an (X, Top) in 96-dpi-Punkten setzen; W = 0 behält die Breite
  ----------------------------------------------------------------------------}
  procedure Put(C: TControl; X, Top, W: Integer);
  begin
    // Feldbeschriftungen der zwei Spalten bekommen die ganze Spalte (bis
    // kurz vor die zweite Spalte bei 140 bzw. bis zum rechten Rand bei 253).
    // Sonst bleibt die Breite aus dem Formular, und Wörter wie
    // «Durchlassspannung» werden bei 100 % abgeschnitten.
    if (W = 0) and ((C = LabelU) or (C = LabelU2) or (C = LabelUd) or (C = LabelI) or
      (C = LabelSeries) or (C = LabelN) or (C = LabelColor) or (C = LabelStrings)) then
    begin
      TLabel(C).AutoSize := False;
      if X < 140 then W := 140 - X - 4 else W := 253 - X;
      // Ohne AutoSize bleibt sonst die Höhe aus dem Formular (15 Punkte);
      // die Schrift braucht mit Unterlängen (g, p) etwa 16 Punkte, und bei
      // 150 und 200 % wurde der untere Rand abgeschnitten. 17 Punkte reichen
      // und stossen noch nicht an das Eingabefeld darunter (17–18 Punkte tiefer).
      C.SetBounds(Px(X), Px(Top), Px(W), Px(17));
      Exit;
    end;
    if W > 0 then
      C.SetBounds(Px(X), Px(Top), Px(W), C.Height)
    else
      C.SetBounds(Px(X), Px(Top), C.Width, C.Height);
  end;

  {----------------------------------------------------------------------------
    Tab
  ----------------------------------------------------------------------------
    nächste Stelle in der Tab-Reihenfolge
  ----------------------------------------------------------------------------}
  procedure Tab(C: TWinControl);
  begin
    C.TabOrder := Order;
    Inc(Order);
  end;

begin
  Blink := FMode = 1;
  Ksq := FMode = 2;
  Ac := FMode = 3;
  Is555 := ComboCircuit.ItemIndex <> Ord(bcMulti);
  // ----- 1. Sichtbarkeit je Reiter -----
  PanelLeft.VertScrollBar.Position := 0;
  PanelLeft.DisableAlign;
  try
    // nur im Reiter Vorwiderstand
    LabelColor.Visible := FMode = 0;
    LabelStrings.Visible := FMode = 0;
    EditStrings.Visible := FMode = 0;
    LabelStringsUnit.Visible := FMode = 0;
    // Vorwiderstand und Konstantstrom
    LabelN.Visible := not Blink;
    EditN.Visible := not Blink;
    LabelNUnit.Visible := not Blink;
    // nur im Reiter Wechselstrom
    ComboAc.Visible := Ac;
    // nur im Reiter Konstantstrom
    ComboKsq.Visible := Ksq;
    LabelHeadSupply.Visible := Ksq;
    LabelU2.Visible := Ksq;
    EditU2.Visible := Ksq;
    LabelU2Unit.Visible := Ksq;
    // nur im Reiter Blinkschaltung
    ComboCircuit.Visible := Blink;
    LabelHeadTiming.Visible := Blink;
    PaintMode.Visible := Blink;
    LabelT1.Visible := Blink;
    EditT1.Visible := Blink;
    LabelT1Unit.Visible := Blink;
    LabelT2.Visible := Blink;
    EditT2.Visible := Blink;
    LabelT2Unit.Visible := Blink;
    LabelT3.Visible := Blink;
    EditT3.Visible := Blink;
    LabelT3Unit.Visible := Blink;
    LabelHeadLed.Visible := Blink or Ksq or Ac;
    CheckDiode.Visible := Blink and Is555;
    LabelDiode.Visible := Blink and Is555;
    CheckSym.Visible := Blink and not Is555;
    LabelSym.Visible := Blink and not Is555;
    LabelConn.Visible := False;                          // die Auswahl erklärt sich selbst
    ComboConn.Visible := Blink and Is555;

    // ----- 2. Felder setzen, Tab-Reihenfolge -----
    Order := 0;
    Put(LabelHeadInputs, 16, 12, 0);
    if Ac then
    begin
      // Schaltung, Trafospannung und E-Reihe, LEDs
      Put(ComboAc, 16, 30, 237);
      Put(LabelU, 16, 62, 0);
      Put(EditU, 16, 79, 92);
      Put(LabelUUnit, 112, 83, 0);
      Put(LabelSeries, 140, 62, 0);
      Put(ComboSeries, 140, 79, 113);
      Put(LabelHeadLed, 16, 112, 0);
      Put(ComboColor, 16, 130, 237);
      Put(LabelUd, 16, 164, 0);
      Put(EditUd, 16, 182, 92);
      Put(LabelUdUnit, 112, 186, 0);
      Put(LabelI, 140, 164, 0);
      Put(EditI, 140, 182, 84);
      Put(LabelIUnit, 228, 186, 0);
      Put(LabelN, 16, 216, 0);
      Put(EditN, 16, 234, 92);
      Put(LabelNUnit, 112, 238, 0);
      Y := 270;
      Tab(ComboAc); Tab(EditU); Tab(ComboSeries); Tab(ComboColor); Tab(EditUd); Tab(EditI); Tab(EditN);
    end
    else if Ksq then
    begin
      // Schaltung, Speisespannung von … bis, LEDs
      Put(ComboKsq, 16, 30, 237);
      Put(LabelHeadSupply, 16, 64, 0);
      Put(LabelU, 16, 82, 0);
      Put(EditU, 16, 100, 92);
      Put(LabelUUnit, 112, 104, 0);
      Put(LabelU2, 140, 82, 0);
      Put(EditU2, 140, 100, 84);
      Put(LabelU2Unit, 228, 104, 0);
      Put(LabelHeadLed, 16, 134, 0);
      Put(ComboColor, 16, 152, 237);
      Put(LabelUd, 16, 186, 0);
      Put(EditUd, 16, 204, 92);
      Put(LabelUdUnit, 112, 208, 0);
      Put(LabelI, 140, 186, 0);
      Put(EditI, 140, 204, 84);
      Put(LabelIUnit, 228, 208, 0);
      Put(LabelSeries, 16, 238, 0);
      Put(ComboSeries, 16, 256, 113);
      Put(LabelN, 140, 238, 0);
      Put(EditN, 140, 256, 84);
      Put(LabelNUnit, 228, 260, 0);
      Y := 296;
      Tab(ComboKsq); Tab(EditU); Tab(EditU2); Tab(ComboColor); Tab(EditUd); Tab(EditI);
      Tab(ComboSeries); Tab(EditN);
    end
    else if not Blink then
    begin
      // Speisespannung und E-Reihe, LED, Anzahl in Reihe und Stränge parallel
      Put(LabelU, 16, 36, 0);
      Put(EditU, 16, 54, 92);
      Put(LabelUUnit, 112, 58, 0);
      Put(LabelSeries, 140, 36, 0);
      Put(ComboSeries, 140, 54, 113);
      Put(LabelColor, 16, 88, 0);
      Put(ComboColor, 16, 106, 237);
      Put(LabelUd, 16, 140, 0);
      Put(EditUd, 16, 158, 92);
      Put(LabelUdUnit, 112, 162, 0);
      Put(LabelI, 140, 140, 0);
      Put(EditI, 140, 158, 84);
      Put(LabelIUnit, 228, 162, 0);
      Put(LabelN, 16, 192, 0);
      Put(EditN, 16, 210, 92);
      Put(LabelNUnit, 112, 214, 0);
      Put(LabelStrings, 140, 192, 0);
      Put(EditStrings, 140, 210, 84);
      Put(LabelStringsUnit, 228, 214, 0);
      Y := 250;
      Tab(EditU); Tab(ComboSeries); Tab(ComboColor); Tab(EditUd); Tab(EditI); Tab(EditN); Tab(EditStrings);
    end
    else
    begin
      Put(ComboCircuit, 16, 30, 237);
      Put(LabelU, 16, 62, 0);
      Put(EditU, 16, 79, 92);
      Put(LabelUUnit, 112, 83, 0);
      Put(LabelSeries, 140, 62, 0);
      Put(ComboSeries, 140, 79, 113);
      Put(LabelHeadTiming, 16, 112, 0);
      Put(PaintMode, 16, 130, 237);
      Put(LabelT1, 16, 160, 0);
      Put(EditT1, 16, 177, 52);
      Put(LabelT1Unit, 71, 181, 0);
      Put(LabelT2, 98, 160, 0);
      Put(EditT2, 98, 177, 52);
      Put(LabelT2Unit, 153, 181, 0);
      Put(LabelT3, 180, 160, 0);
      Put(EditT3, 180, 177, 52);
      Put(LabelT3Unit, 235, 181, 0);
      Y := 208;
      Tab(ComboCircuit); Tab(EditU); Tab(ComboSeries); Tab(EditT1); Tab(EditT2); Tab(EditT3);
      if Is555 then
      begin
        Put(CheckDiode, 16, Y, 0);
        LabelDiode.AutoSize := False;                    // feste Breite bis zum Rand, sonst wird der Text unter Umständen abgeschnitten
        Put(LabelDiode, 36, Y + 2, 217);
        LabelDiode.Height := Px(19);                     // Höhe selbst setzen: bei 125-200 % war die Schrift unten abgeschnitten
        Tab(CheckDiode);
        Inc(Y, 26);
      end
      else
      begin
        Put(CheckSym, 16, Y, 0);
        LabelSym.AutoSize := False;                      // feste Breite bis zum Rand, sonst wird der Text unter Umständen abgeschnitten
        Put(LabelSym, 36, Y + 2, 217);
        LabelSym.Height := Px(19);                       // Höhe selbst setzen: bei 125-200 % war die Schrift unten abgeschnitten
        Tab(CheckSym);
        Inc(Y, 26);
      end;
      // Kopf «LED AM AUSGANG» (NE555) bzw. «LEDS» (Multivibrator)
      Put(LabelHeadLed, 16, Y, 0);
      Put(ComboColor, 16, Y + 18, 237);
      Put(LabelUd, 16, Y + 48, 0);
      Put(EditUd, 16, Y + 65, 92);
      Put(LabelUdUnit, 112, Y + 69, 0);
      Put(LabelI, 140, Y + 48, 0);
      Put(EditI, 140, Y + 65, 84);
      Put(LabelIUnit, 228, Y + 69, 0);
      Tab(ComboColor); Tab(EditUd); Tab(EditI);
      Inc(Y, 96);
      if Is555 then
      begin
        Put(ComboConn, 16, Y, 237);
        Tab(ComboConn);
        Inc(Y, 32);
      end;
      Inc(Y, 4);
    end;
    // ----- 3. LED-Vorschau zuunterst -----
    Put(LabelHeadPreview, 16, Y, 0);
    Put(PanelPreview, 16, Y + 20, 237);
    Tab(PanelPreview);
  finally
    PanelLeft.EnableAlign;
  end;
  PanelLeftResize(PanelLeft);
end;

{------------------------------------------------------------------------------
  UpdateTimingLabels
------------------------------------------------------------------------------
  Beschriftung und Einheiten der drei Zeitglied-Felder setzen
------------------------------------------------------------------------------}
procedure TFormMain.UpdateTimingLabels;
var
  Is555: Boolean;                                        // Schaltung NE555
begin
  Is555 := ComboCircuit.ItemIndex <> Ord(bcMulti);
  if FReverse and not Is555 then
  begin
    LabelT1.Caption := _(rsLabelLed1);
    LabelT1Unit.Caption := 's';
    EditT1.Tag := 100;                                   // 0,1 s pro Schritt
    LabelT2.Caption := _(rsLabelLed2);
    LabelT2Unit.Caption := 's';
    EditT2.Tag := 100;
  end
  else if FReverse then
  begin
    LabelT1.Caption := _(rsLabelFreq);
    LabelT1Unit.Caption := 'Hz';
    EditT1.Tag := 100;                                   // 0,1 Hz pro Schritt
    LabelT2.Caption := _(rsLabelDuty);
    LabelT2Unit.Caption := '%';
    EditT2.Tag := 1000;                                  // 1 % pro Schritt
  end
  else
  begin
    if Is555 then
    begin
      LabelT1.Caption := 'R1';
      LabelT2.Caption := 'R2';
    end
    else
    begin
      LabelT1.Caption := 'RB1';
      LabelT2.Caption := 'RB2';
    end;
    LabelT1Unit.Caption := 'kΩ';
    LabelT2Unit.Caption := 'kΩ';
    EditT1.Tag := -1;                                    // E12-Werte
    EditT2.Tag := -1;
  end;
  LabelT3.Caption := 'C';
  LabelT3Unit.Caption := 'µF';
  EditT3.Tag := -2;                                      // E6-Werte
  if FMode in [2, 3] then
    LabelHeadLed.Caption := _(rsHeadLeds)
  else if Is555 then
    LabelHeadLed.Caption := _(rsHeadLed)
  else
    LabelHeadLed.Caption := _(rsHeadLeds);
end;

{------------------------------------------------------------------------------
  StoreTimingTexts
------------------------------------------------------------------------------
  Feldinhalte der Zeitglied-Felder merken bzw. für Schaltung und Richtung
  wieder einsetzen
------------------------------------------------------------------------------}
procedure TFormMain.StoreTimingTexts;
begin
  FBTexts[FCircuitShown, FReverseShown, 0] := EditT1.Text;
  FBTexts[FCircuitShown, FReverseShown, 1] := EditT2.Text;
  FBTexts[FCircuitShown, FReverseShown, 2] := EditT3.Text;
end;

{------------------------------------------------------------------------------
  LoadTimingTexts
------------------------------------------------------------------------------
  Setzt die gemerkten Feldinhalte der Zeitglied-Felder für die gewählte
  Schaltung und Richtung wieder ein (Gegenstück zu StoreTimingTexts).
------------------------------------------------------------------------------}
procedure TFormMain.LoadTimingTexts;
var
  Old: Boolean;                                          // vorheriger Zustand von FUpdating
begin
  if ComboCircuit.ItemIndex = Ord(bcMulti) then
    FCircuitShown := bcMulti
  else
    FCircuitShown := bcNE555;
  FReverseShown := FReverse;
  Old := FUpdating;
  FUpdating := True;
  try
    EditT1.Text := FBTexts[FCircuitShown, FReverseShown, 0];
    EditT2.Text := FBTexts[FCircuitShown, FReverseShown, 1];
    EditT3.Text := FBTexts[FCircuitShown, FReverseShown, 2];
  finally
    FUpdating := Old;
  end;
  UpdateTimingLabels;
  SyncSymmetric;
end;

{------------------------------------------------------------------------------
  SyncSymmetric
------------------------------------------------------------------------------
  Multivibrator symmetrisch (1:1): das zweite Feld folgt dem ersten,
  RB2 = RB1 bzw. Zeit LED 2 = Zeit LED 1.
------------------------------------------------------------------------------}
procedure TFormMain.SyncSymmetric;
var
  Sym: Boolean;                                          // symmetrisch eingestellt
  T: string;                                             // Text für das zweite Feld
  Old: Boolean;                                          // vorheriger Zustand von FUpdating
begin
  Sym := (ComboCircuit.ItemIndex = Ord(bcMulti)) and CheckSym.Checked;
  EditT2.Enabled := not Sym;
  if not Sym then Exit;
  T := EditT1.Text;
  if EditT2.Text = T then Exit;
  Old := FUpdating;
  FUpdating := True;
  try
    EditT2.Text := T;
  finally
    FUpdating := Old;
  end;
end;

{------------------------------------------------------------------------------
  BlinkInputChange
------------------------------------------------------------------------------
  Eine Eingabe der Blinkschaltung hat sich geändert: beim symmetrischen
  Multivibrator das zweite Feld nachführen, dann neu rechnen.
------------------------------------------------------------------------------}
procedure TFormMain.BlinkInputChange(Sender: TObject);
begin
  if FUpdating then Exit;
  SyncSymmetric;
  Recalc;
  DankAnstossen;                                         // eigene Eingabe des Benutzers
end;

{------------------------------------------------------------------------------
  CircuitChange
------------------------------------------------------------------------------
  Andere Blinkschaltung gewählt (NE555 / Multivibrator): Feldinhalte der
  alten Schaltung merken, die der neuen einsetzen, linke Spalte neu
  anordnen, rechnen und die Wahl speichern.
------------------------------------------------------------------------------}
procedure TFormMain.CircuitChange(Sender: TObject);
begin
  if FUpdating then Exit;
  StoreTimingTexts;
  LoadTimingTexts;
  LayoutLeft;
  Recalc;
  WriteViewSetting(INI_KEY_CIRCUIT, ComboCircuit.ItemIndex);
end;

{------------------------------------------------------------------------------
  LabelDiodeClick
------------------------------------------------------------------------------
  Klick auf den Text neben dem Häkchen «Diode» schaltet das Häkchen um.
------------------------------------------------------------------------------}
procedure TFormMain.LabelDiodeClick(Sender: TObject);
begin
  CheckDiode.Checked := not CheckDiode.Checked;
end;

{------------------------------------------------------------------------------
  LabelSymClick
------------------------------------------------------------------------------
  Klick auf den Text neben dem Häkchen «symmetrisch» schaltet das Häkchen
  um.
------------------------------------------------------------------------------}
procedure TFormMain.LabelSymClick(Sender: TObject);
begin
  CheckSym.Checked := not CheckSym.Checked;
end;

{------------------------------------------------------------------------------
  PaintTabsPaint
------------------------------------------------------------------------------
  Zeichnet die Reiterzeile: «Vorwiderstand | Blinkschaltung | Konstantstrom»
  links, die Symbole oben rechts.
------------------------------------------------------------------------------}
procedure TFormMain.PaintTabsPaint(Sender: TObject);
var
  C: TCanvas;                                            // Zeichenfläche
  R: TRect;                                              // ganzer Bereich
  I, X, W: Integer;                                      // Reiter, Position, Breite
  T: string;                                             // Beschriftung
  TabTop: Integer;                                       // Oberkante der Reiter
begin
  C := PaintTabs.Canvas;
  R := PaintTabs.ClientRect;
  C.Brush.Color := clrWindow;
  C.FillRect(R);
  C.Font.Name := FONT_UI;
  C.Font.Size := 9;
  C.Font.Style := [];
  TabTop := R.Top + Px(6);
  X := R.Left + Px(16);
  FTabX[0] := X;
  // Linie unter den Reitern
  C.Pen.Color := clrBorder;
  C.Pen.Width := 1;
  C.Line(R.Left, R.Bottom - 1, R.Right, R.Bottom - 1);
  for I := 0 to 3 do
  begin
    case I of
      0: T := _(rsTabResistor);
      1: T := _(rsTabBlink);
      2: T := _(rsTabKsq);
    else
      T := _(rsTabAc);
    end;
    W := C.TextWidth(T) + Px(32);
    if I = FMode then
    begin
      // aktiver Reiter: Fläche wie die linke Spalte, oben ein blauer Strich
      C.Brush.Color := clrPanel;
      C.Pen.Color := clrBorder;
      C.Rectangle(X, TabTop, X + W, R.Bottom);
      C.Brush.Color := clrAccent;
      C.FillRect(Types.Rect(X, TabTop, X + W, TabTop + Max(2, Px(2))));
      C.Font.Color := clrTextBright;
    end
    else
      C.Font.Color := clrTextSoft;
    C.Brush.Style := bsClear;
    C.TextOut(X + Px(16), TabTop + (R.Bottom - TabTop - C.TextHeight('Ag')) div 2, T);
    C.Brush.Style := bsSolid;
    Inc(X, W + Px(2));
    FTabX[I + 1] := X;
  end;
  DrawTabIcons(C, R);
end;

{------------------------------------------------------------------------------
  PaintTabsMouseUp
------------------------------------------------------------------------------
  Klick in die Reiterzeile: auf einen Reiter (wechseln) oder auf ein Symbol
  oben rechts (zurücksetzen, DE/EN, LED-Info, Info).
------------------------------------------------------------------------------}
procedure TFormMain.PaintTabsMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if Button <> mbLeft then Exit;
  case TabIconAt(X, Y) of
    0: begin ResetClick(Sender); Exit; end;
    1: begin SetLanguage('de'); Exit; end;
    2: begin SetLanguage('en'); Exit; end;
    3: begin LedInfoClick(Sender); Exit; end;
    4: begin AboutClick(Sender); Exit; end;
  end;
  if (X >= FTabX[0]) and (X < FTabX[1]) and (FMode <> 0) then
    SwitchMode(0, True)
  else if (X >= FTabX[1]) and (X < FTabX[2]) and (FMode <> 1) then
    SwitchMode(1, True)
  else if (X >= FTabX[2]) and (X < FTabX[3]) and (FMode <> 2) then
    SwitchMode(2, True)
  else if (X >= FTabX[3]) and (X < FTabX[4]) and (FMode <> 3) then
    SwitchMode(3, True);
end;

{------------------------------------------------------------------------------
  TabIconAt
------------------------------------------------------------------------------
  Symbol an der Stelle X/Y in der Reiterzeile (-1 = keins)
------------------------------------------------------------------------------}
function TFormMain.TabIconAt(X, Y: Integer): Integer;
var
  I: Integer;                                            // Symbol
begin
  Result := -1;
  for I := 0 to High(FIco) do
    if PtInRect(FIco[I], Point(X, Y)) then Exit(I);
end;

{------------------------------------------------------------------------------
  PaintTabsMouseMove
------------------------------------------------------------------------------
  Maus über der Reiterzeile: Hand-Zeiger über Reitern und Symbolen, Symbol
  hervorheben und seinen Tooltip zeigen.
------------------------------------------------------------------------------}
procedure TFormMain.PaintTabsMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
var
  I: Integer;                                            // Symbol unter der Maus
begin
  I := TabIconAt(X, Y);
  if I = FIcoHover then Exit;
  FIcoHover := I;
  case I of
    0: PaintTabs.Hint := _(rsTipReset);
    1, 2: PaintTabs.Hint := _(rsTipLang);
    3: PaintTabs.Hint := _(rsTipLedInfo);
    4: PaintTabs.Hint := _(rsTipAbout);
  else
    PaintTabs.Hint := '';
  end;
  // Tooltip neu anzeigen, wenn die Maus auf ein anderes Symbol wechselt
  Application.CancelHint;
  if (I >= 0) or ((X >= FTabX[0]) and (X < FTabX[4])) then
    PaintTabs.Cursor := crHandPoint
  else
    PaintTabs.Cursor := crDefault;
  PaintTabs.Invalidate;
end;

{------------------------------------------------------------------------------
  PaintTabsMouseLeave
------------------------------------------------------------------------------
  Maus hat die Reiterzeile verlassen: Hervorhebung des Symbols entfernen.
------------------------------------------------------------------------------}
procedure TFormMain.PaintTabsMouseLeave(Sender: TObject);
begin
  if FIcoHover < 0 then Exit;
  FIcoHover := -1;
  PaintTabs.Invalidate;
end;

{------------------------------------------------------------------------------
  DrawTabIcons
------------------------------------------------------------------------------
  Symbole oben rechts in der Reiterzeile zeichnen
  Ablauf:
    1. Lage der Symbole von rechts nach links: Info, LED-Info, DE/EN, Zurücksetzen (für Mausklick und Tooltip in FIco gemerkt)
    2. Zu wenig Platz neben den Reitern: keine Symbole
    3. Zurücksetzen, LED-Info und Info zeichnen (Hintergrund nur beim Darüberfahren)
    4. Sprache als Pille «DE | EN», die aktive Sprache hervorgehoben
------------------------------------------------------------------------------}
procedure TFormMain.DrawTabIcons(C: TCanvas; const R: TRect);
var
  BH, BW, G: Integer;                                    // Höhe und Breite eines Knopfs, Grösse des Zeichens
  X, BTop: Integer;                                      // rechter Rand (läuft nach links), Oberkante der Knöpfe
  LangW: Integer;                                        // Breite eines Sprachfelds
  I: Integer;                                            // Symbol
  BC: TCanvas;                                           // grosse Zeichenfläche (geglättet)
  BR: TRect;                                             // Zeichen-Rechteck auf BC
  S: Double;                                             // Pixel von BC je Pixel des Zeichens
  F: TRect;                                              // Fläche des Zeichens

  {----------------------------------------------------------------------------
    Back
  ----------------------------------------------------------------------------
    Knopf-Hintergrund: nur beim Darüberfahren sichtbar
  ----------------------------------------------------------------------------}
  procedure Back(const B: TRect; Hover: Boolean);
  begin
    if not Hover then Exit;
    C.Brush.Style := bsSolid;
    C.Brush.Color := clrPanel;
    C.Pen.Color := clrBorder;
    C.Pen.Width := 1;
    C.RoundRect(B, Px(8), Px(8));
  end;

  {----------------------------------------------------------------------------
    GlyphRect
  ----------------------------------------------------------------------------
    Fläche des Zeichens mitten im Knopf
  ----------------------------------------------------------------------------}
  function GlyphRect(const B: TRect): TRect;
  begin
    Result.Left := (B.Left + B.Right - G) div 2;
    Result.Top := (B.Top + B.Bottom - G) div 2;
    Result.Right := Result.Left + G;
    Result.Bottom := Result.Top + G;
  end;

  {----------------------------------------------------------------------------
    GX
  ----------------------------------------------------------------------------
    Punkt im Zeichen (0..1 waagrecht/senkrecht) auf BC
  ----------------------------------------------------------------------------}
  function GX(V: Double): Integer;
  begin
    Result := BR.Left + Round(V * (BR.Right - BR.Left));
  end;
  function GY(V: Double): Integer;
  begin
    Result := BR.Top + Round(V * (BR.Bottom - BR.Top));
  end;

  {----------------------------------------------------------------------------
    Glyph
  ----------------------------------------------------------------------------
    geglättetes Zeichen I zeichnen
  ----------------------------------------------------------------------------}
  procedure Glyph(Idx: Integer; const B: TRect);
  var
    Col, BackCol: TColor;                                // Strichfarbe, Grund
    A: Double;                                           // Winkel
    CX, CY, Rad: Double;                                 // Kreis (Anteile der Fläche)
    DX, DY, EX, EY: Double;                              // Laufrichtung und Ende des Bogens
    Pts: array[0..24] of TPoint;                         // Punkte des Bogens
    K: Integer;                                          // Punkt
  begin
    F := GlyphRect(B);
    if FIcoHover = Idx then BackCol := clrPanel else BackCol := clrWindow;
    if FIcoHover = Idx then Col := clrTextBright else Col := clrText;
    if not BeginSmooth(C, F, BackCol, '', BC, BR) then Exit;
    S := (BR.Right - BR.Left) / G;
    BC.Pen.Color := Col;
    BC.Pen.Width := Max(1, Round(1.6 * S * G / 16));
    BC.Brush.Color := Col;
    case Idx of
      0:
        begin
          // Pfeil im Kreis gegen den Uhrzeigersinn (zurücksetzen): Bogen als
          // Linienzug (Arc mit Winkeln ist unter Windows/GTK nicht einheitlich)
          CX := 0.5; CY := 0.5; Rad := 0.34;
          for K := 0 to High(Pts) do
          begin
            A := (110 + K * 290 / High(Pts)) * Pi / 180;
            Pts[K] := Point(GX(CX + Rad * Cos(A)), GY(CY - Rad * Sin(A)));
          end;
          BC.Brush.Style := bsClear;
          BC.Polyline(Pts);
          // Pfeilspitze am Ende (oben rechts), zeigt in Laufrichtung
          A := 400 * Pi / 180;
          DX := -Sin(A); DY := Cos(A);                   // Laufrichtung (y nach oben)
          EX := CX + Rad * Cos(A); EY := CY - Rad * Sin(A);
          BC.Brush.Style := bsSolid;
          BC.Pen.Width := 1;
          BC.Polygon([Point(GX(EX + DX * 0.20), GY(EY - DY * 0.20)),
            Point(GX(EX + Cos(A) * 0.15 - DX * 0.03), GY(EY - Sin(A) * 0.15 + DY * 0.03)),
            Point(GX(EX - Cos(A) * 0.15 - DX * 0.03), GY(EY + Sin(A) * 0.15 + DY * 0.03))]);
        end;
      3:
        begin
          // 5-mm-LED: runde Kappe, Kragen, zwei Beine (das lange = Anode)
          BC.Brush.Style := bsSolid;
          BC.Brush.Color := RGBToColor($E5, $48, $4D);
          BC.Pen.Width := Max(1, Round(1.2 * S * G / 16));
          BC.Pen.Color := Col;
          BC.Pie(GX(0.28), GY(0.0), GX(0.72), GY(0.44), GX(0.72), GY(0.22), GX(0.28), GY(0.22));
          BC.Pen.Style := psClear;
          BC.FillRect(Types.Rect(GX(0.28), GY(0.22), GX(0.72), GY(0.56)));
          BC.Pen.Style := psSolid;
          BC.Line(GX(0.28), GY(0.22), GX(0.28), GY(0.56));
          BC.Line(GX(0.72), GY(0.22), GX(0.72), GY(0.56));
          // Kragen
          BC.Brush.Color := Col;
          BC.FillRect(Types.Rect(GX(0.22), GY(0.55), GX(0.78), GY(0.63)));
          // Beine
          BC.FillRect(Types.Rect(GX(0.37), GY(0.63), GX(0.44), GY(1.0)));
          BC.FillRect(Types.Rect(GX(0.56), GY(0.63), GX(0.63), GY(0.88)));
        end;
      4:
        begin
          // ⓘ: Kreis mit kleinem i
          BC.Brush.Style := bsClear;
          BC.Ellipse(GX(0.08), GY(0.08), GX(0.92), GY(0.92));
          BC.Brush.Style := bsSolid;
          BC.Pen.Style := psClear;
          BC.Ellipse(GX(0.43), GY(0.22), GX(0.57), GY(0.36));
          BC.FillRect(Types.Rect(GX(0.44), GY(0.42), GX(0.56), GY(0.76)));
          BC.Pen.Style := psSolid;
        end;
    end;
    EndSmooth;
  end;

begin
  // ----- 1. Lage der Symbole -----
  BH := R.Bottom - R.Top - Px(10);
  BW := BH + Px(4);
  G := Px(16);
  BTop := R.Top + Px(5);
  X := R.Right - Px(12);
  // von rechts: Info, LED-Info, Sprache, Zurücksetzen
  FIco[4] := Types.Rect(X - BW, BTop, X, BTop + BH);
  Dec(X, BW + Px(4));
  FIco[3] := Types.Rect(X - BW, BTop, X, BTop + BH);
  Dec(X, BW + Px(10));
  C.Font.Name := FONT_UI;
  C.Font.Size := 8;
  C.Font.Style := [fsBold];
  LangW := Max(C.TextWidth('DE'), C.TextWidth('EN')) + Px(14);
  FIco[2] := Types.Rect(X - LangW, BTop + Px(2), X, BTop + BH - Px(2));
  Dec(X, LangW);
  FIco[1] := Types.Rect(X - LangW, BTop + Px(2), X, BTop + BH - Px(2));
  Dec(X, LangW + Px(10));
  FIco[0] := Types.Rect(X - BW, BTop, X, BTop + BH);
  // ----- 2. Symbole nicht über die Reiter legen (sehr schmales Fenster) -----
  if FIco[0].Left < FTabX[4] + Px(8) then
  begin
    for I := 0 to High(FIco) do FIco[I] := Types.Rect(0, 0, 0, 0);
    Exit;
  end;

  // ----- 3. Symbole zeichnen -----
  Back(FIco[0], FIcoHover = 0);
  Glyph(0, FIco[0]);
  Back(FIco[3], FIcoHover = 3);
  Glyph(3, FIco[3]);
  Back(FIco[4], FIcoHover = 4);
  Glyph(4, FIco[4]);

  // ----- 4. Sprache: Pille «DE | EN», die aktive Sprache hervorgehoben -----
  C.Brush.Style := bsSolid;
  C.Brush.Color := clrWindow;
  C.Pen.Color := clrBorder;
  C.Pen.Width := 1;
  C.RoundRect(FIco[1].Left, FIco[1].Top, FIco[2].Right, FIco[2].Bottom, Px(8), Px(8));
  for I := 1 to 2 do
  begin
    if (I = 2) = (LangCode = 'en') then
    begin
      C.Brush.Color := clrAccent;
      C.Pen.Color := clrAccent;
      C.RoundRect(FIco[I].Left + Px(2), FIco[I].Top + Px(2), FIco[I].Right - Px(2),
        FIco[I].Bottom - Px(2), Px(6), Px(6));
      C.Font.Color := clrWindow;
    end
    else if FIcoHover = I then
      C.Font.Color := clrTextBright
    else
      C.Font.Color := clrTextSoft;
    C.Brush.Style := bsClear;
    if I = 1 then
      C.TextOut((FIco[I].Left + FIco[I].Right - C.TextWidth('DE')) div 2,
        (FIco[I].Top + FIco[I].Bottom - C.TextHeight('DE')) div 2, 'DE')
    else
      C.TextOut((FIco[I].Left + FIco[I].Right - C.TextWidth('EN')) div 2,
        (FIco[I].Top + FIco[I].Bottom - C.TextHeight('EN')) div 2, 'EN');
    C.Brush.Style := bsSolid;
  end;
  C.Font.Style := [];
  C.Font.Size := 9;
end;

{------------------------------------------------------------------------------
  PaintModePaint
------------------------------------------------------------------------------
  Zeichnet den Umschalter «aus Bauteilen / aus Frequenz» als zwei Knöpfe;
  der gewählte ist hervorgehoben.
------------------------------------------------------------------------------}
procedure TFormMain.PaintModePaint(Sender: TObject);
var
  C: TCanvas;                                            // Zeichenfläche
  R, H: TRect;                                           // ganzer Bereich und eine Hälfte
  I: Integer;                                            // Hälfte
  T: string;                                             // Beschriftung
begin
  C := PaintMode.Canvas;
  R := PaintMode.ClientRect;
  C.Font.Name := FONT_UI;
  C.Font.Size := 9;
  C.Font.Style := [];
  for I := 0 to 1 do
  begin
    if I = 0 then
    begin
      H := Types.Rect(R.Left, R.Top, (R.Left + R.Right) div 2, R.Bottom);
      T := _(rsModeParts);
    end
    else
    begin
      H := Types.Rect((R.Left + R.Right) div 2, R.Top, R.Right, R.Bottom);
      if ComboCircuit.ItemIndex = Ord(bcMulti) then
        T := _(rsModeTimes)
      else
        T := _(rsModeFreq);
    end;
    if (I = 1) = FReverse then
    begin
      C.Brush.Color := RGBToColor($1D, $4F, $86);
      C.Font.Color := clrTextBright;
    end
    else
    begin
      C.Brush.Color := clrDeep;
      C.Font.Color := clrTextSoft;
    end;
    C.FillRect(H);
    C.Brush.Style := bsClear;
    C.TextOut((H.Left + H.Right - C.TextWidth(T)) div 2,
      (H.Top + H.Bottom - C.TextHeight('Ag')) div 2, T);
    C.Brush.Style := bsSolid;
  end;
  C.Brush.Style := bsClear;
  C.Pen.Color := clrEditBorder;
  C.Pen.Width := 1;
  C.Rectangle(R);
  C.Brush.Style := bsSolid;
end;

{------------------------------------------------------------------------------
  PaintModeMouseUp
------------------------------------------------------------------------------
  Klick auf den Umschalter «aus Bauteilen / aus Frequenz» (Blinkschaltung):
  Richtung wechseln, Feldinhalte tauschen, neu rechnen.
------------------------------------------------------------------------------}
procedure TFormMain.PaintModeMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  Rev: Boolean;                                          // gewählte Richtung
begin
  if Button <> mbLeft then Exit;
  Rev := X >= PaintMode.Width div 2;
  if Rev = FReverse then Exit;
  StoreTimingTexts;
  FReverse := Rev;
  LoadTimingTexts;
  PaintMode.Invalidate;
  Recalc;
end;

{==============================================================================
  REITER BLINKSCHALTUNG: RECHNEN UND ANZEIGEN
==============================================================================}

{------------------------------------------------------------------------------
  RecalcBlink
------------------------------------------------------------------------------
  Blinkschaltung rechnen (läuft bei jeder Eingabe mit)
  Ablauf:
    1. Schaltung und Richtung
    2. Zeitglied-Felder lesen: vorwärts R in kΩ und C in µF; rückwärts Frequenz und Tastgrad (Multivibrator: Zeiten von LED 1 und LED 2)
    3. LED-Werte aus dem Reiter «Vorwiderstand» übernehmen
    4. Rechnen (uBlink) und Farbringe der Vorwiderstände bestimmen
    5. Im Reiter Blinkschaltung: Blinken der Vorschau anpassen
------------------------------------------------------------------------------}
procedure TFormMain.RecalcBlink;
var
  V: Double;                                             // umgewandelte Eingabe
  T1, T2: Double;                                        // Multivibrator: Zeiten von LED 1 und LED 2 in s
begin
  // ----- 1. Schaltung und Richtung -----
  FBInput := Default(TBlinkInput);
  if ComboCircuit.ItemIndex = Ord(bcMulti) then
    FBInput.Circuit := bcMulti
  else
    FBInput.Circuit := bcNE555;
  FBInput.Reverse := FReverse;
  // ----- 2. Zeitglied-Felder -----
  if FReverse and (FBInput.Circuit = bcMulti) then
  begin
    // Multivibrator: Zeiten von LED 1 und LED 2 in s, daraus f und Tastgrad
    if ParseDecimal(EditT1.Text, V) then T1 := V else T1 := 0;
    if ParseDecimal(EditT2.Text, V) then T2 := V else T2 := 0;
    if (T1 > 0) and (T2 > 0) then
    begin
      FBInput.F := 1 / (T1 + T2);
      FBInput.Duty := T1 / (T1 + T2);
    end;
  end
  else if FReverse then
  begin
    if ParseDecimal(EditT1.Text, V) then FBInput.F := V;
    if ParseDecimal(EditT2.Text, V) then FBInput.Duty := V / 100;
  end
  else
  begin
    if ParseDecimal(EditT1.Text, V) then FBInput.R1 := V * 1e3;
    if ParseDecimal(EditT2.Text, V) then FBInput.R2 := V * 1e3;
  end;
  if ParseDecimal(EditT3.Text, V) then FBInput.C := V * 1e-6;
  if FBInput.Circuit = bcNE555 then
  begin
    FBInput.Diode := CheckDiode.Checked;
    if ComboConn.ItemIndex >= 0 then
      FBInput.Conn := TLedConn(ComboConn.ItemIndex);
  end
  else
    FBInput.Conn := cnBoth;                              // zwei LEDs im Wechsel
  // ----- 3. LED-Werte übernehmen -----
  FBInput.U := FInput.U;
  FBInput.Ud := FInput.Ud;
  FBInput.I := FInput.I;
  FBInput.Series := FInput.Series;

  // ----- 4. Rechnen, Farbringe -----
  FBRes := CalculateBlink(FBInput);
  FBBands1 := nil;
  FBBands2 := nil;
  if FBRes.Status = bsOk then
  begin
    if not ColorBands(FBRes.Led1.Std, FBInput.Series, FBBands1) then FBBands1 := nil;
    if FBRes.Led2.Used and not ColorBands(FBRes.Led2.Std, FBInput.Series, FBBands2) then
      FBBands2 := nil;
  end;
  // ----- 5. Blinken anpassen -----
  if FMode = 1 then
    UpdateBlink;
end;

{------------------------------------------------------------------------------
  BlinkStatusText
------------------------------------------------------------------------------
  Fehlertext zur Blinkschaltung
------------------------------------------------------------------------------}
function TFormMain.BlinkStatusText(S: TBlinkStatus): string;
var
  Avail: Double;                                         // Spannung für LED und Vorwiderstand
begin
  case S of
    bsInvalidU: Result := Format(_(rsErrU), [FormatVolt(MAX_U)]);
    bsInvalidUd: Result := _(rsErrUd);
    bsInvalidI: Result := _(rsErrI);
    bsInvalidR1:
      if FBInput.Circuit = bcMulti then Result := _(rsErrBRB1) else Result := _(rsErrBR1);
    bsInvalidR2:
      if FBInput.Circuit = bcMulti then Result := _(rsErrBRB2) else Result := _(rsErrBR2);
    bsInvalidC: Result := _(rsErrBC);
    bsInvalidF, bsInvalidDuty:
      if FBInput.Circuit = bcMulti then Result := _(rsErrBTimes)
      else if S = bsInvalidF then Result := _(rsErrBF)
      else Result := _(rsErrBDuty);
    bsDutyNeedsDiode: Result := _(rsErrBDiode);
    bsSupply555: Result := _(rsErrBSupply555);
    bsCurrent555: Result := _(rsErrBCurrent555);
    bsMultiVoltage: Result := _(rsErrBMultiU);
    bsMultiCurrent: Result := _(rsErrBMultiI);
    bsUTooLow:
      begin
        if FBInput.Circuit = bcMulti then
          Avail := FBInput.U - BJT_UCE_SAT
        else if FBInput.Conn = cnVcc then
          Avail := FBInput.U - NE555_LOW
        else
          Avail := FBInput.U - NE555_DROP_HIGH;
        Result := Format(_(rsErrBUTooLow), [FormatVolt(Max(0, Avail)), FormatVolt(FBInput.Ud)]);
      end;
    bsNoStdValue: Result := _(rsErrNoStd);
  else
    Result := '';
  end;
end;

{------------------------------------------------------------------------------
  BlinkSchemKey
------------------------------------------------------------------------------
  Alles, was den Blink-Schaltplan verändert, als Text (Schlüssel für das
  Zwischenspeichern des geglätteten Bilds)
------------------------------------------------------------------------------}
function BlinkSchemKey(const V: TBlinkSchemValues; const Col: TBlinkSchemColors;
  Multi: Boolean): string;

  {----------------------------------------------------------------------------
    BandsKey
  ----------------------------------------------------------------------------
    Farbringe als Text
  ----------------------------------------------------------------------------}
  function BandsKey(const B: TBandArray): string;
  var
    I: Integer;                                          // Zähler
  begin
    Result := '';
    for I := 0 to High(B) do
      Result := Result + IntToStr(Ord(B[I])) + ',';
  end;

begin
  Result := Format('%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%s|%s',
    [V.UBText, V.R1Text, V.R2Text, V.CText, V.C2Text, V.RV1Text, V.RV2Text,
     V.Led1Text, V.Led2Text, V.UOutText, V.T1Text, V.T2Text,
     V.LedColor, Ord(V.Led1Lit), Ord(V.Led2Lit), Ord(V.Diode), Ord(V.Conn), Ord(V.Elko),
     Col.Line, Col.Text, Col.Accent, Col.Dim, Col.Body, Col.LedOff, Ord(Multi),
     BandsKey(V.Bands1), BandsKey(V.Bands2)]);
end;

{------------------------------------------------------------------------------
  PaintBlinkSchematic
------------------------------------------------------------------------------
  Zeichnet den Schaltplan der gewählten Blinkschaltung (uBlinkSchematic);
  die LEDs blinken mit.
  Ablauf:
    1. Texte für Widerstände, Kondensatoren, LEDs und Transistoren («–» wenn ungültig)
    2. Vorwiderstände mit Farbringen
    3. LED-Zustand: blinkt die Vorschau, blinken die LEDs im Schaltplan im gleichen Takt
    4. Farben
    5. Geglättet zeichnen; beim Blinken wechseln nur zwei gespeicherte Bilder
------------------------------------------------------------------------------}
procedure TFormMain.PaintBlinkSchematic;
var
  BC: TCanvas;                                           // Leinwand für das geglättete Zeichnen
  BR: TRect;                                             // Zeichenfläche darauf
  V: TBlinkSchemValues;                                  // Texte und Zustände
  Col: TBlinkSchemColors;                                // Farben
  R: TRect;                                              // Zeichenfläche
  Ok: Boolean;                                           // Resultat gültig
  Multi: Boolean;                                        // Multivibrator
  R1, R2: Double;                                        // anzuzeigende Zeitwiderstände
  Dash: string;                                          // Platzhalter

  {----------------------------------------------------------------------------
    OhmOr
  ----------------------------------------------------------------------------
    Wert oder Strich
  ----------------------------------------------------------------------------}
  function OhmOr(X: Double): string;
  begin
    if X > 0 then Result := FormatOhm(X) else Result := Dash;
  end;

begin
  // ----- 1. Texte -----
  Dash := '–';
  Ok := FBRes.Status = bsOk;
  Multi := FBInput.Circuit = bcMulti;
  V := Default(TBlinkSchemValues);
  if FBInput.U > 0 then V.UBText := 'U_B = ' + FormatVolt(FBInput.U) else V.UBText := 'U_B = ' + Dash;
  if Ok then
  begin
    R1 := FBRes.R1;
    R2 := FBRes.R2;
  end
  else
  begin
    R1 := FBInput.R1;
    R2 := FBInput.R2;
  end;
  if Multi then
  begin
    V.R1Text := 'R_B_1 = ' + OhmOr(R1);
    V.R2Text := 'R_B_2 = ' + OhmOr(R2);
    if FBInput.C > 0 then
    begin
      V.CText := 'C1 = ' + FormatCap(FBInput.C) + ElkoVoltText(FBInput.C, FBInput.U);
      V.C2Text := 'C2 = ' + FormatCap(FBInput.C) + ElkoVoltText(FBInput.C, FBInput.U);
    end
    else
    begin
      V.CText := 'C1 = ' + Dash;
      V.C2Text := 'C2 = ' + Dash;
    end;
    V.Led1Text := _(rsLed1);
    V.Led2Text := _(rsLed2);
    V.T1Text := 'T1 BC547';
    V.T2Text := 'T2 BC547';
  end
  else
  begin
    V.R1Text := 'R1 = ' + OhmOr(R1);
    V.R2Text := 'R2 = ' + OhmOr(R2);
    if FBInput.C > 0 then V.CText := 'C = ' + FormatCap(FBInput.C) + ElkoVoltText(FBInput.C, FBInput.U)
    else V.CText := 'C = ' + Dash;
    if FBInput.Conn = cnBoth then
    begin
      V.Led1Text := _(rsLed1);
      V.Led2Text := _(rsLed2);
    end
    else
      V.Led1Text := Format(_(rsSchemLed), [LedColorName]);
    // bei einem Fehler (z. B. über 16 V) keine Ausgangsspannung nennen
    if not Ok then
      V.UOutText := 'U_O_U_T = ' + Dash
    else if FBInput.Conn = cnVcc then
      V.UOutText := 'Low ≈ ' + FormatVolt(NE555_LOW)
    else if FBInput.U > 0 then
      V.UOutText := 'U_O_U_T ≈ ' + FormatVolt(FBInput.U - NE555_DROP_HIGH);
  end;
  // ----- 2. Vorwiderstände -----
  if Ok then
  begin
    if Multi or (FBInput.Conn = cnBoth) then
    begin
      V.RV1Text := 'R_V_1 = ' + FormatOhm(FBRes.Led1.R);
      V.RV2Text := 'R_V_2 = ' + FormatOhm(FBRes.Led2.R);
    end
    else
      V.RV1Text := 'R_V = ' + FormatOhm(FBRes.Led1.R);
    V.Bands1 := FBBands1;
    V.Bands2 := FBBands2;
  end
  else if Multi or (FBInput.Conn = cnBoth) then
  begin
    V.RV1Text := 'R_V_1 = ' + Dash;
    V.RV2Text := 'R_V_2 = ' + Dash;
  end
  else
    V.RV1Text := 'R_V = ' + Dash;
  // ----- 3. LED-Zustand -----
  V.LedColor := LedGlowColor(CurrentLed);
  // blinkt die Vorschau, blinken die LEDs im Schaltplan im gleichen Takt
  if TimerBlink.Enabled then
  begin
    V.Led1Lit := FLedLit;
    V.Led2Lit := not FLedLit;
  end
  else
  begin
    V.Led1Lit := True;
    V.Led2Lit := True;
  end;
  V.Diode := FBInput.Diode;
  // Multivibrator: bei der Warnung «Basis gesperrt» die empfohlenen Dioden grau zeigen
  V.BaseDiodes := (FBInput.Circuit = bcMulti) and (FBRes.Status = bsOk) and FBRes.BaseDiode;
  V.Conn := FBInput.Conn;
  V.Elko := FBInput.C >= 1e-6 * 0.999;

  // ----- 4. Farben -----
  Col.Line := clrLine;
  Col.Text := clrLine;
  Col.Accent := clrAccent;
  Col.Dim := clrTextDim;
  Col.Body := clrPanel;
  Col.LedOff := MixColor(V.LedColor, clrDeep, 0.22);

  // ----- 5. Geglättet zeichnen -----
  R := PaintSchematic.ClientRect;
  InflateRect(R, -Px(16), -Px(16));
  // Schlüssel fürs Zwischenspeichern: beim Blinken wechseln nur zwei Bilder
  if not BeginSmooth(PaintSchematic.Canvas, R, clrDeep, BlinkSchemKey(V, Col, Multi), BC, BR) then Exit;
  if Multi then
    DrawSchematicMulti(BC, BR, V, Col)
  else
    DrawSchematic555(BC, BR, V, Col);
  EndSmooth;
end;

{------------------------------------------------------------------------------
  PaintBlinkCards
------------------------------------------------------------------------------
  Zeichnet die Resultatkarten der Blinkschaltung (Frequenz, Zeiten,
  Vorwiderstände).
------------------------------------------------------------------------------}
procedure TFormMain.PaintBlinkCards;
var
  C: TCanvas;                                            // Zeichenfläche
  Gap, W, X, I: Integer;                                 // Abstand, Breite einer Karte, Position, Zähler
  R: TRect;                                              // aktuelle Karte
  Pad: Integer;                                          // Innenabstand
  Ok: Boolean;                                           // Resultat gültig
  Two: Boolean;                                          // zwei LEDs (Wechselblinker)
  T, V, Sub: string;                                     // Texte
  VC: TColor;                                            // Farbe des Werts
  P, Rating: Double;                                     // Leistung und Bauform
  RatingText: string;                                    // empfohlene Bauform als Text (oder «> 1 W»)
  WX, WY, WW, WH, PW: Integer;                           // Rechteck-Signal: Lage und Grösse, Periode
  K: Integer;                                            // Periode im Signal

  {----------------------------------------------------------------------------
    Card
  ----------------------------------------------------------------------------
    Kartenrahmen, Titel, grosser Wert (passt sich der Breite an) und Untertext
  ----------------------------------------------------------------------------}
  procedure Card(const ATitle, AValue, ASub: string; AValueColor: TColor);
  var
    Y, Size: Integer;                                    // laufende Zeile, Schriftgrösse
    H15: Integer;                                        // Zeilenhöhe bei voller Schriftgrösse
    TS: TTextStyle;                                      // Textausrichtung mit Zeilenumbruch
  begin
    C.Brush.Style := bsSolid;
    C.Brush.Color := clrPanel;
    C.Pen.Color := clrBorder;
    C.Pen.Width := 1;
    C.Rectangle(R);
    C.Brush.Style := bsClear;
    Y := R.Top + Pad;
    C.Font.Name := FONT_UI;
    C.Font.Size := 8;
    C.Font.Style := [];
    C.Font.Color := clrTextDim;
    C.TextOut(R.Left + Pad, Y, ATitle);
    Inc(Y, C.TextHeight('Ag') + Px(2));
    C.Font.Style := [fsBold];
    C.Font.Color := AValueColor;
    Size := 15;
    C.Font.Size := Size;
    H15 := C.TextHeight('Ag');
    // langer Wert (z. B. zwei Zeiten): Schrift verkleinern, bis er passt
    while (Size > 9) and (C.TextWidth(AValue) > R.Right - R.Left - 2 * Pad) do
    begin
      Dec(Size);
      C.Font.Size := Size;
    end;
    // kleinere Schrift unten bündig mit der normalen Zeile
    C.TextOut(R.Left + Pad, Y + H15 - C.TextHeight('Ag'), AValue);
    Inc(Y, H15);
    C.Font.Size := 8;
    C.Font.Style := [];
    C.Font.Color := clrTextSoft;
    if ASub <> '' then
    begin
      TS := C.TextStyle;
      TS.Wordbreak := True;
      TS.SingleLine := False;
      TS.Clipping := True;
      DrawCardSub(C, Types.Rect(R.Left + Pad, Y, R.Right - Pad, R.Bottom - Pad), KeepUnits(ASub));
    end;
  end;

  {----------------------------------------------------------------------------
    Pair
  ----------------------------------------------------------------------------
    zwei Zeiten mit gemeinsamer Einheit, z. B. "0,478 / 0,471 s"
  ----------------------------------------------------------------------------}
  function Pair(A, B: Double): string;
  begin
    if (A >= 0.1) and (B >= 0.1) then
      Result := FormatSig(A, 3) + ' / ' + FormatSig(B, 3) + ' s'
    else
      Result := FormatSeconds(A) + ' / ' + FormatSeconds(B);
  end;

begin
  C := PaintCards.Canvas;
  C.Brush.Color := clrWindow;
  C.FillRect(PaintCards.ClientRect);
  Gap := Px(8);
  Pad := Px(10);
  W := (PaintCards.Width - 3 * Gap) div 4;
  Ok := FBRes.Status = bsOk;
  Two := (FBInput.Circuit = bcMulti) or (FBInput.Conn = cnBoth);
  X := 0;
  for I := 0 to 3 do
  begin
    if I = 3 then
      R := Types.Rect(X, 0, PaintCards.Width, PaintCards.Height)
    else
      R := Types.Rect(X, 0, X + W, PaintCards.Height);
    C.ClipRect := R;
    C.Clipping := True;
    case I of
      0:
        if Ok then
        begin
          VC := clrTextBright;
          if Two then
            Sub := Format(_(rsBCardFreqSubAlt), [FormatSeconds(FBRes.T)])
          else
            Sub := Format(_(rsBCardFreqSub), [FormatSeconds(FBRes.T)]);
          if bwTooFast in FBRes.Warnings then
          begin
            VC := clrWarn;
            Sub := _(rsBCardFreqFast);
          end;
          Card(_(rsBCardFreq), FormatFreq(FBRes.F), Sub, VC);
        end
        else
          Card(_(rsBCardFreq), '–', '', clrTextBright);
      1:
        begin
          // zwei LEDs (Multivibrator, Wechselblinker): Leuchtzeit LED 1 / LED 2
          if (FBInput.Circuit = bcMulti) or (FBInput.Conn = cnBoth) then
            T := _(rsBCardTimesMulti)
          else
            T := _(rsBCardTimes);
          if Ok then
          begin
            Card(T, Pair(FBRes.TOn1, FBRes.TOff1), '', clrTextBright);
            // Rechteck-Signal über zwei Perioden: hoch = LED 1 an
            WX := R.Left + Pad;
            WW := R.Right - R.Left - 2 * Pad;
            WH := Px(14);
            WY := R.Bottom - Pad;
            PW := WW div 2;
            if (PW > Px(8)) and (FBRes.Duty1 > 0) then
            begin
              C.Pen.Color := MixColor(LedGlowColor(CurrentLed), clrPanel, 0.85);
              C.Pen.Width := Max(1, Px(2) div 2 + 1);
              for K := 0 to 1 do
                C.PolyLine([Point(WX + K * PW, WY), Point(WX + K * PW, WY - WH),
                  Point(WX + K * PW + Round(PW * FBRes.Duty1), WY - WH),
                  Point(WX + K * PW + Round(PW * FBRes.Duty1), WY),
                  Point(WX + (K + 1) * PW, WY)]);
              C.Pen.Width := 1;
            end;
          end
          else
            Card(T, '–', '', clrTextBright);
        end;
      2:
        if FBInput.Circuit = bcMulti then
        begin
          if Ok then
          begin
            // gelb, wenn der Transistor nicht sicher durchschaltet
            if (bwNotSaturated in FBRes.Warnings) or (bwBaseReverse in FBRes.Warnings) then
              VC := clrWarn
            else
              VC := clrOk;
            Card(_(rsBCardBase), FormatMilliAmp(FBRes.IB),
              BaseSubText(FBRes.Overdrive), VC);
          end
          else
            Card(_(rsBCardBase), '–', '', clrTextBright);
        end
        else if Ok then
        begin
          if FBInput.Conn = cnVcc then
            Sub := _(rsBCardDutySubVcc)
          else if FBInput.Diode then
            Sub := _(rsBCardDutySubDiode)
          else
            Sub := _(rsBCardDutySub);
          if FBInput.Conn = cnBoth then T := _(rsBCardDuty1) else T := _(rsBCardDuty);
          Card(T, FormatPercent1(FBRes.Duty1), Sub, clrTextBright);
        end
        else
          Card(_(rsBCardDuty), '–', '', clrTextBright);
      3:
        begin
          T := Format(_(rsBCardRv), [SeriesName(FBInput.Series)]);
          if Ok then
          begin
            if FBRes.Led2.Used and not SameValue(FBRes.Led1.R, FBRes.Led2.R) then
              V := FormatOhm(FBRes.Led1.R) + ' / ' + FormatOhm(FBRes.Led2.R)
            else if FBRes.Led2.Used then
              V := '2 × ' + FormatOhm(FBRes.Led1.R)
            else
              V := FormatOhm(FBRes.Led1.R);
            P := Max(FBRes.Led1.P, FBRes.Led2.P);
            Rating := RecommendRating(P);
            if Rating > 0 then RatingText := FormatRating(Rating) else RatingText := _(rsCardRatingNone);
            if FBRes.Led2.Used and not SameValue(FBRes.Led1.R, FBRes.Led2.R) then
              // zwei verschiedene Widerstände: beide Ströme, Bauform nach dem stärker belasteten
              Sub := Format(_(rsBCardRvSub2), [FormatMilliAmp(FBRes.Led1.IAct),
                FormatMilliAmp(FBRes.Led2.IAct), FormatPower(P), RatingText])
            else
              Sub := Format(_(rsBCardRvSub), [FormatMilliAmp(FBRes.Led1.IAct), FormatPower(FBRes.Led1.P),
                RatingText]);
            Card(T, V, Sub, clrTextBright);
          end
          else
            Card(T, '–', '', clrTextBright);
        end;
    end;
    C.Clipping := False;
    Inc(X, W + Gap);
  end;
end;

{------------------------------------------------------------------------------
  BlinkRechenwegLines
------------------------------------------------------------------------------
  Schritte des Rechenwegs der Blinkschaltung
------------------------------------------------------------------------------}
function TFormMain.BlinkRechenwegLines: TStringArray;
var
  Res: TBlinkResult;                                     // Abkürzung
  Inp: TBlinkInput;                                      // Abkürzung
  S, DHigh: Double;                                      // Summe der Widerstände rückwärts, High-Anteil
  Ser: string;                                           // Name der Normreihe
  StepFreq: string;                                      // Vorlage Frequenz-Schritt (eine LED / Wechselblinker)
  Avail: Double;                                         // Spannung für LED und Vorwiderstand
begin
  Result := nil;
  Res := FBRes;
  Inp := FBInput;
  if Res.Status <> bsOk then
  begin
    SetLength(Result, 1);
    Result[0] := BlinkStatusText(Res.Status);
    Exit;
  end;
  Ser := SeriesName(Inp.Series);
  SetLength(Result, 5);
  if Inp.Circuit = bcNE555 then
  begin
    if Inp.Reverse then
    begin
      S := 1 / (Inp.F * Ln(2) * Inp.C);
      if Inp.Conn = cnVcc then DHigh := 1 - Inp.Duty else DHigh := Inp.Duty;
      if Inp.Diode then
        Result[0] := Format(_(rsBStep555Rev1D), [FormatFreq(Inp.F), FormatCap(Inp.C), FormatOhm(S)])
      else
        Result[0] := Format(_(rsBStep555Rev1), [FormatFreq(Inp.F), FormatCap(Inp.C), FormatOhm(S)]);
      Result[1] := Format(_(rsBStep555Rev2), [FormatPercent(DHigh), FormatOhm(Res.R1Calc), FormatOhm(Res.R1),
        FormatOhm(Res.R2Calc), FormatOhm(Res.R2), Ser]);
      // Wechselblinker: der Anteil gilt für LED 1 (LED 2 leuchtet in der übrigen Zeit)
      if Inp.Conn = cnBoth then StepFreq := rsBStepFreqRev1 else StepFreq := rsBStepFreqRev;
      Result[2] := Format(_(StepFreq), [FormatSeconds(Res.THigh), FormatSeconds(Res.TLow),
        FormatFreq(Res.F), FormatPercent1(Res.Duty1)]);
    end
    else
    begin
      if Inp.Diode then
        Result[0] := Format(_(rsBStep555HighD), [FormatOhm(Res.R1), FormatCap(Res.C), FormatSeconds(Res.THigh)])
      else
        Result[0] := Format(_(rsBStep555High), [FormatOhm(Res.R1 + Res.R2), FormatCap(Res.C), FormatSeconds(Res.THigh)]);
      Result[1] := Format(_(rsBStep555Low), [FormatOhm(Res.R2), FormatCap(Res.C), FormatSeconds(Res.TLow)]);
      if Inp.Conn = cnBoth then StepFreq := rsBStepFreq1 else StepFreq := rsBStepFreq;
      Result[2] := Format(_(StepFreq), [FormatSeconds(Res.T), FormatFreq(Res.F), FormatPercent1(Res.Duty1)]);
    end;
    if Inp.Conn = cnVcc then
    begin
      Result[3] := Format(_(rsBStepOutVcc), [FormatVolt(Inp.U)]);
      Avail := Inp.U - NE555_LOW;
    end
    else
    begin
      Result[3] := Format(_(rsBStepOut), [FormatVolt(Inp.U), FormatVolt(Res.UOut)]);
      Avail := Res.UOut;
    end;
    if Inp.Conn = cnBoth then
      Result[4] := Format(_(rsBStepRvBoth), [FormatOhm(Res.Led1.R), FormatOhm(Res.Led2.R),
        FormatMilliAmp(Res.Led1.IAct), FormatMilliAmp(Res.Led2.IAct)])
    else
      Result[4] := ExactStd(Format(_(rsBStepRv), [FormatVolt(Avail), FormatVolt(Inp.Ud), FormatMilliAmp(Inp.I),
        FormatOhm(Res.Led1.RCalc), Ser, FormatOhm(Res.Led1.R), FormatMilliAmp(Res.Led1.IAct)]),
        Ser, Res.Led1.RCalc, Res.Led1.R);
  end
  else
  begin
    Result[0] := Format(_(rsBStepMultiK), [FormatVolt(Res.DeltaU), FormatNum(Res.K, 3, 3)]);
    if Inp.Reverse then
      Result[1] := Format(_(rsBStepMultiRev), [FormatSeconds(Inp.Duty / Inp.F), FormatSeconds((1 - Inp.Duty) / Inp.F),
        FormatOhm(Res.R2Calc), FormatOhm(Res.R2), FormatOhm(Res.R1Calc), FormatOhm(Res.R1), Ser])
    else
      Result[1] := Format(_(rsBStepMultiT), [FormatNum(Res.K, 3, 3), FormatOhm(Res.R2), FormatCap(Res.C),
        FormatSeconds(Res.THigh), FormatSeconds(Res.TLow)]);
    Result[2] := Format(_(rsBStepMultiF), [FormatSeconds(Res.T), FormatFreq(Res.F), FormatPercent1(Res.Duty1)]);
    Result[3] := Format(_(rsBStepMultiBase), [FormatVolt(Inp.U - BJT_UBE), FormatOhm(Max(Res.R1, Res.R2)),
      FormatMilliAmp(Res.IB), FormatNum(Res.Overdrive, 1, 1), Round(BJT_BETA)]);
    Result[4] := ExactStd(Format(_(rsBStepMultiRv), [FormatVolt(Res.Led1.UR), FormatMilliAmp(Inp.I),
      FormatOhm(Res.Led1.RCalc), Ser, FormatOhm(Res.Led1.R), FormatMilliAmp(Res.Led1.IAct)]),
      Ser, Res.Led1.RCalc, Res.Led1.R);
  end;
end;

{------------------------------------------------------------------------------
  BlinkStatus
------------------------------------------------------------------------------
  Hinweis-Kästchen und Text der Statuszeile für die Blinkschaltung
  Ablauf:
    1. Fehler: rotes Kästchen mit dem Grund
    2. Hinweise sammeln; der erste bestimmt Kästchen und Text, weitere werden gezählt (gelb)
    3. Sonst OK (grün)
------------------------------------------------------------------------------}
procedure TFormMain.BlinkStatus(out ChipText, Txt: string; out Sym: Integer; out Fore, Back: TColor);
var
  Chips, Texts: array of string;                         // Hinweise in der Reihenfolge ihrer Wichtigkeit

  {----------------------------------------------------------------------------
    Add
  ----------------------------------------------------------------------------
    einen Hinweis anhängen
  ----------------------------------------------------------------------------}
  procedure Add(const AChip, AText: string);
  begin
    SetLength(Chips, Length(Chips) + 1);
    SetLength(Texts, Length(Texts) + 1);
    Chips[High(Chips)] := AChip;
    Texts[High(Texts)] := AText;
  end;

begin
  Chips := nil;
  Texts := nil;
  // ----- 1. Fehler -----
  if FBRes.Status <> bsOk then
  begin
    ChipText := '';
    Sym := 2;
    Fore := clrError;
    Back := clrErrorBack;
    Txt := BlinkStatusText(FBRes.Status);
    Exit;
  end;
  // ----- 2. Hinweise sammeln -----
  if bwSupply555 in FBRes.Warnings then
    Add(_(rsChipSupply), Format(_(rsWarnSupply), [FormatVolt(FBInput.U)]));
  if bwBaseReverse in FBRes.Warnings then
    Add(Format(_(rsChipBase), [FormatVolt(FBRes.URev)]), Format(_(rsWarnBase), [FormatVolt(FBRes.URev)]));
  if bwNotSaturated in FBRes.Warnings then
    Add(_(rsChipSat), _(rsWarnSat));
  if bwR1Small in FBRes.Warnings then
    Add(_(rsChipR1), _(rsWarnR1));
  if bwRHigh in FBRes.Warnings then
    Add(_(rsChipRHigh), _(rsWarnRHigh));
  if bwTooFast in FBRes.Warnings then
    Add(_(rsChipFast), _(rsWarnFast));
  if Length(Chips) > 0 then
  begin
    ChipText := Chips[0];
    Txt := Texts[0];
    if Length(Chips) > 1 then
      Txt := Txt + Format(_(rsMoreHints), [Length(Chips) - 1]);
    Sym := 1;
    Fore := clrWarn;
    Back := clrWarnBack;
  end
  else if FBRes.BaseDiode then
  begin
    // 6 bis 12 V Sperrspannung: läuft in der Praxis, nur ein ruhiger Tipp
    ChipText := _(rsChipOkMulti);
    Txt := Format(_(rsHintBase), [FormatVolt(FBRes.URev)]);
    Sym := 0;
    Fore := clrOk;
    Back := clrOkBack;
  end
  else
  begin
    if FBInput.Circuit = bcMulti then ChipText := _(rsChipOkMulti) else ChipText := _(rsChipOk555);
    Txt := _(rsOkTolerance);
    Sym := 0;
    Fore := clrOk;
    Back := clrOkBack;
  end;
end;

{------------------------------------------------------------------------------
  BlinkSummary
------------------------------------------------------------------------------
  Zusammenfassung der Blinkschaltung für die Zwischenablage.
------------------------------------------------------------------------------}
function TFormMain.BlinkSummary: string;
var
  SL: TStringList;                                       // Zeilen
  N1, N2: string;                                        // Namen der Zeitwiderstände
  Rv: string;                                            // Vorwiderstand(e)
begin
  if FBRes.Status <> bsOk then
    Exit(StringReplace(BlinkStatusText(FBRes.Status), '_', '', [rfReplaceAll]));
  SL := TStringList.Create;
  try
    SL.Add(Format(_(rsBCopyTitle), [APP_VER, ComboCircuit.Text]));
    SL.Add(StringReplace(Format(_(rsBCopyInput), [FormatVolt(FBInput.U), LedColorName,
      FormatVolt(FBInput.Ud), FormatMilliAmp(FBInput.I)]), '_', '', [rfReplaceAll]));
    if FBInput.Circuit = bcMulti then
    begin
      N1 := 'RB1';
      N2 := 'RB2';
    end
    else
    begin
      N1 := 'R1';
      N2 := 'R2';
    end;
    SL.Add(Format(_(rsBCopyParts), [N1, FormatOhm(FBRes.R1), N2, FormatOhm(FBRes.R2), FormatCap(FBRes.C)]));
    // zwei LEDs (Wechselblinker, Multivibrator): Zeiten und Widerstände je LED benennen
    if FBRes.Led2.Used then
      SL.Add(Format(_(rsBCopyTimes2), [FormatSeconds(FBRes.TOn1), FormatSeconds(FBRes.TOff1),
        FormatFreq(FBRes.F), FormatPercent1(FBRes.Duty1)]))
    else
      SL.Add(Format(_(rsBCopyTimes), [FormatSeconds(FBRes.TOn1), FormatSeconds(FBRes.TOff1),
        FormatFreq(FBRes.F), FormatPercent1(FBRes.Duty1)]));
    Rv := FormatOhm(FBRes.Led1.R) + ' (' + BandNames(FBBands1, '-') + ')';
    if FBRes.Led2.Used then
      SL.Add(Format(_(rsBCopyRv2), [Rv, FormatOhm(FBRes.Led2.R) + ' (' + BandNames(FBBands2, '-') + ')']))
    else
      SL.Add(Format(_(rsBCopyRv), [Rv]));
    Result := TrimRight(SL.Text);
  finally
    SL.Free;
  end;
end;

{==============================================================================
  REITER KONSTANTSTROM
==============================================================================}

{------------------------------------------------------------------------------
  KsqPartName
------------------------------------------------------------------------------
  Name des empfohlenen Bauteils
------------------------------------------------------------------------------}
function KsqPartName(P: TKsqPart): string;
begin
  case P of
    kpLM317L: Result := 'LM317L';
    kpLM317: Result := 'LM317';
    kpBC547: Result := 'BC547';
    kpBC337: Result := 'BC337';
  else
    Result := 'BD139';
  end;
end;

{------------------------------------------------------------------------------
  FormatPowerRange
------------------------------------------------------------------------------
  Leistungsbereich mit gemeinsamer Einheit, z. B. "80,0 … 124,1 mW"
------------------------------------------------------------------------------}
function FormatPowerRange(P1, P2: Double): string;
begin
  if Abs(P2 - P1) <= 0.005 * Max(Abs(P2), 1e-9) then
    Result := FormatPower(P2)
  else if P2 >= 1 then
    Result := FormatNum(P1, 2, 0) + ' … ' + FormatNum(P2, 2, 0) + ' W'
  else
    Result := FormatNum(P1 * 1000, 1, 1) + ' … ' + FormatNum(P2 * 1000, 1, 1) + ' mW';
end;

{------------------------------------------------------------------------------
  ModeCaptions
------------------------------------------------------------------------------
  Beschriftungen, die vom Reiter abhängen (Kopfzeile, «von» statt
  «Speisespannung», «LEDS»)
------------------------------------------------------------------------------}
procedure TFormMain.ModeCaptions;
begin
  case FMode of
    1:
      begin
        LabelHeadInputs.Caption := _(rsHeadCircuit);
        LabelU.Caption := _(rsLabelU);
      end;
    2:
      begin
        LabelHeadInputs.Caption := _(rsHeadCircuit);
        LabelU.Caption := _(rsLabelFrom);
      end;
    3:
      begin
        LabelHeadInputs.Caption := _(rsHeadCircuit);
        LabelU.Caption := _(rsLabelTrafo);
      end;
  else
    LabelHeadInputs.Caption := _(rsHeadInputs);
    LabelU.Caption := _(rsLabelU);
  end;
  if FMode = 3 then LabelUUnit.Caption := 'V~' else LabelUUnit.Caption := 'V';
  // Einfach (Halbwelle): das Feld ist der Spitzenstrom, der Mittelwert ist kleiner
  if (FMode = 3) and (ComboAc.ItemIndex = Ord(acSimple)) then
    LabelI.Caption := _(rsLabelIPeak)
  else
    LabelI.Caption := _(rsLabelI);
  UpdateTimingLabels;                                    // Kopf «LEDS» bzw. «LED AM AUSGANG»
end;

{------------------------------------------------------------------------------
  KsqCircuitChange
------------------------------------------------------------------------------
  Andere Konstantstromquelle gewählt (LM317 / zwei Transistoren): neu
  rechnen und die Wahl speichern.
------------------------------------------------------------------------------}
procedure TFormMain.KsqCircuitChange(Sender: TObject);
begin
  if FUpdating then Exit;
  Recalc;
  WriteViewSetting(INI_KEY_KSQ, ComboKsq.ItemIndex);
end;

{------------------------------------------------------------------------------
  RecalcKsq
------------------------------------------------------------------------------
  Konstantstromquelle rechnen: Eingaben lesen (uKsq), Farbringe bestimmen,
  alles neu zeichnen.
  Ablauf:
    1. Schaltung, Spannungsbereich («bis» leer = feste Spannung) und LED-Werte aus dem Reiter «Vorwiderstand»
    2. Rechnen (uKsq) und Farbringe von R bzw. R_S und R_B
------------------------------------------------------------------------------}
procedure TFormMain.RecalcKsq;
var
  V: Double;                                             // umgewandelte Eingabe
begin
  // ----- 1. Eingaben -----
  FKInput := Default(TKsqInput);
  if ComboKsq.ItemIndex = Ord(kcTransistors) then
    FKInput.Circuit := kcTransistors
  else
    FKInput.Circuit := kcLM317;
  FKInput.UMin := FInput.U;
  // «bis» leer oder ungültig: feste Spannung (gleich wie «von»)
  if ParseDecimal(EditU2.Text, V) and (V > 0) then
  begin
    if V <= MAX_U then
      FKInput.UMax := V
    else
      FKInput.UMin := 0;                                 // «bis» über MAX_U: als ungültig melden
  end;
  FKInput.Ud := FInput.Ud;
  FKInput.I := FInput.I;
  FKInput.N := FInput.N;
  FKInput.Series := FInput.Series;
  // ----- 2. Rechnen, Farbringe -----
  FKRes := CalculateKsq(FKInput);
  FKBands := nil;
  FKBandsB := nil;
  if FKRes.Status = ksOk then
  begin
    if not ColorBands(FKRes.Std, FKInput.Series, FKBands) then FKBands := nil;
    if (FKInput.Circuit = kcTransistors) and not ColorBands(FKRes.RBStd, FKInput.Series, FKBandsB) then
      FKBandsB := nil;
  end;
end;

{------------------------------------------------------------------------------
  KsqStatusText
------------------------------------------------------------------------------
  Fehlertext zum Status der Konstantstromquelle
------------------------------------------------------------------------------}
function TFormMain.KsqStatusText(S: TKsqStatus): string;
begin
  case S of
    ksInvalidU: Result := Format(_(rsErrU), [FormatVolt(MAX_U)]);
    ksInvalidUd: Result := _(rsErrUd);
    ksInvalidI: Result := _(rsErrI);
    ksInvalidN: Result := Format(_(rsErrN), [MAX_LEDS]);
    ksTooMuchCurrent: Result := _(rsErrKCurrent);
    ksOverVoltage:
      if FKInput.Circuit = kcLM317 then Result := _(rsErrKVoltL) else Result := _(rsErrKVoltT);
    ksUTooLow: Result := Format(_(rsErrKUTooLow), [FormatVolt(FKRes.UMin), FormatVolt(FKRes.UNeed)]);
    ksNoStdValue: Result := _(rsErrNoStd);
  else
    Result := '';
  end;
end;

{------------------------------------------------------------------------------
  KsqVoltRange
------------------------------------------------------------------------------
  Konstantstrom: Speisespannung als Bereich, z. B. "12 … 14,4 V"
------------------------------------------------------------------------------}
function TFormMain.KsqVoltRange: string;
begin
  if FKRes.UMax > FKRes.UMin then
    Result := FormatNum(FKRes.UMin, 2, 0) + ' … ' + FormatVolt(FKRes.UMax)
  else
    Result := FormatVolt(FKRes.UMin);
end;

{------------------------------------------------------------------------------
  KsqLedVolt
------------------------------------------------------------------------------
  Konstantstrom: Spannung der LEDs als Text, z. B. "2 × 3,2 V"
------------------------------------------------------------------------------}
function TFormMain.KsqLedVolt: string;
begin
  if FKInput.N > 1 then
    Result := IntToStr(FKInput.N) + ' × ' + FormatVolt(FKInput.Ud)
  else
    Result := FormatVolt(FKInput.Ud);
end;

{------------------------------------------------------------------------------
  KsqPartText
------------------------------------------------------------------------------
  Konstantstrom: empfohlenes Bauteil mit Kühlkörper-Angabe
------------------------------------------------------------------------------}
function TFormMain.KsqPartText: string;
var
  N: string;                                             // Name des Bauteils
begin
  N := KsqPartName(FKRes.Part);
  // ----- 2. Hinweise sammeln -----
  if kwTooHot in FKRes.Warnings then
    Result := Format(_(rsKPartTooHot), [N])
  else if kwHeatsink in FKRes.Warnings then
    Result := Format(_(rsKPartHeatsink), [N, IntToStr(Floor(FKRes.HeatsinkRth))])
  else if FKRes.Part = kpLM317L then
    Result := _(rsKPartLM317L)
  else if FKRes.Part = kpLM317 then
    Result := _(rsKPartLM317)
  else
    Result := Format(_(rsKPartFree), [N]);
end;

{------------------------------------------------------------------------------
  KsqRechenwegLines
------------------------------------------------------------------------------
  Schritte des Rechenwegs der Konstantstromquelle mit den aktuellen Zahlen.
------------------------------------------------------------------------------}
function TFormMain.KsqRechenwegLines: TStringArray;
var
  Res: TKsqResult;                                       // Abkürzung
  Ser: string;                                           // Name der Normreihe
  RatingT: string;                                       // Bauform des Messwiderstands
  Drift: Double;                                         // Stromänderung pro 10 °C (T2)
  PartShort: string;                                     // empfohlenes Bauteil, kurz
begin
  Result := nil;
  Res := FKRes;
  if kwTooHot in Res.Warnings then
    PartShort := Format(_(rsKPartTooHot), [KsqPartName(Res.Part)])
  else if kwHeatsink in Res.Warnings then
    PartShort := Format(_(rsKPartShortHeat), [KsqPartName(Res.Part), IntToStr(Floor(Res.HeatsinkRth))])
  else
    PartShort := KsqPartName(Res.Part);
  if Res.Status <> ksOk then
  begin
    SetLength(Result, 1);
    Result[0] := KsqStatusText(Res.Status);
    Exit;
  end;
  Ser := SeriesName(FKInput.Series);
  if Res.RRating > 0 then RatingT := FormatRating(Res.RRating) else RatingT := _(rsCardRatingNone);
  SetLength(Result, 5);
  if FKInput.Circuit = kcLM317 then
  begin
    Result[0] := ExactStd(Format(_(rsKStepL1), [FormatMilliAmp(FKInput.I), FormatOhm(Res.RCalc), Ser, FormatOhm(Res.R)]),
      Ser, Res.RCalc, Res.R);
    Result[1] := Format(_(rsKStepL2), [FormatOhm(Res.R), FormatMilliAmp(Res.IAct), FormatMilliAmp(Res.IAct),
      FormatPower(Res.PR), RatingT]);
    Result[2] := Format(_(rsKStepL3), [KsqLedVolt, FormatVolt(Res.UNeed), FormatVolt(Res.UMin), FormatVolt(Res.Reserve)]);
    Result[3] := Format(_(rsKStepL4), [KsqVoltRange, FormatVolt(Res.ULeds), FormatMilliAmp(Res.IAct),
      FormatPowerRange(Res.PLossMin, Res.PLossMax), PartShort]);
    if Res.UMax > Res.UMin then
      Result[4] := Format(_(rsKStepL5), [FormatVolt(Res.UMin), FormatVolt(Res.ULeds), FormatMilliAmp(FKInput.I),
        FormatOhm(Res.RvCalc), FormatVolt(Res.UMax), FormatPercent(Res.RvRise)])
    else
      Result[4] := _(rsKStepL5Fix);
  end
  else
  begin
    Drift := -KSQ_UBE_TC * 10 / KSQ_UBE_SENSE;
    Result[0] := ExactStd(Format(_(rsKStepT1), [FormatMilliAmp(FKInput.I), FormatOhm(Res.RCalc), Ser, FormatOhm(Res.R)]),
      Ser, Res.RCalc, Res.R);
    Result[1] := Format(_(rsKStepT2), [FormatOhm(Res.R), FormatMilliAmp(Res.IAct), FormatPower(Res.PR), RatingT,
      FormatPercent(Drift)]);
    Result[2] := Format(_(rsKStepT3), [FormatMilliAmp(Res.IRB), KsqPartName(Res.Part), FormatMilliAmp(Res.IB1),
      FormatVolt(Res.UMin), FormatMilliAmp(Res.IRB), FormatOhm(Res.RBCalc), FormatOhm(Res.RB)]);
    Result[3] := Format(_(rsKStepT4), [KsqLedVolt, FormatVolt(Res.UNeed), FormatVolt(Res.UMin), FormatVolt(Res.Reserve)]);
    Result[4] := Format(_(rsKStepT5), [KsqVoltRange, FormatVolt(Res.ULeds), FormatMilliAmp(Res.IAct),
      FormatPowerRange(Res.PLossMin, Res.PLossMax), PartShort]);
  end;
end;

{------------------------------------------------------------------------------
  PaintKsqSchematic
------------------------------------------------------------------------------
  Zeichnet den Schaltplan der gewählten Konstantstromquelle (uKsqSchematic).
------------------------------------------------------------------------------}
procedure TFormMain.PaintKsqSchematic;
var
  BC: TCanvas;                                           // Leinwand für das geglättete Zeichnen
  BR: TRect;                                             // Zeichenfläche darauf
  V: TKsqSchemValues;                                    // Texte und Werte
  Col: TBlinkSchemColors;                                // Farben
  R: TRect;                                              // Zeichenfläche
  Ok: Boolean;                                           // Resultat gültig
  Dash: string;                                          // Platzhalter
  LedName: string;                                       // Farbname der LED
begin
  Dash := '–';
  Ok := FKRes.Status = ksOk;
  LedName := LedColorName;
  V := Default(TKsqSchemValues);
  if FKRes.UMin > 0 then V.UBText := 'U_B = ' + KsqVoltRange else V.UBText := 'U_B = ' + Dash;
  if Ok and (FKRes.Part = kpLM317L) then V.ChipText := 'LM317L' else V.ChipText := 'LM317';
  V.RefText := 'U_R_E_F = 1,25 V';
  if LangCode = 'en' then V.RefText := 'U_R_E_F = 1.25 V';
  if FKInput.Circuit = kcLM317 then V.RText := 'R = ' else V.RText := 'R_S = ';
  if Ok then
  begin
    V.RText := V.RText + FormatOhm(FKRes.R);
    V.RSubText := 'I = ' + FormatMilliAmp(FKRes.IAct);
    V.RBText := 'R_B = ' + FormatOhm(FKRes.RB);
    V.T1Text := 'T1 ' + KsqPartName(FKRes.Part);
    V.Bands := FKBands;
    V.BandsB := FKBandsB;
  end
  else
  begin
    V.RText := V.RText + Dash;
    V.RSubText := 'I = ' + Dash;
    V.RBText := 'R_B = ' + Dash;
    V.T1Text := 'T1';
  end;
  V.T2Text := 'T2 BC547';
  if FKInput.N > 1 then
  begin
    V.LedText := Format(_(rsSchemLedN), [FKInput.N, LedName]);
    V.UFText := Format(_(rsSchemUFN), [FKInput.N, FormatVolt(FKInput.Ud)]);
  end
  else
  begin
    V.LedText := Format(_(rsSchemLed), [LedName]);
    V.UFText := Format(_(rsSchemUF), [FormatVolt(FKInput.Ud)]);
  end;
  V.LedCount := FKInput.N;                               // ab 4: LED, Punkte, LED
  V.LedColor := LedGlowColor(CurrentLed);

  Col.Line := clrLine;
  Col.Text := clrLine;
  Col.Accent := clrAccent;
  Col.Dim := clrTextDim;
  Col.Body := clrPanel;
  Col.LedOff := MixColor(V.LedColor, clrDeep, 0.22);

  R := PaintSchematic.ClientRect;
  InflateRect(R, -Px(16), -Px(16));
  if not BeginSmooth(PaintSchematic.Canvas, R, clrDeep, '', BC, BR) then Exit;
  if FKInput.Circuit = kcLM317 then
    DrawSchematicLM317(BC, BR, V, Col)
  else
    DrawSchematicKsqT(BC, BR, V, Col);
  EndSmooth;
end;

{------------------------------------------------------------------------------
  PaintKsqCards
------------------------------------------------------------------------------
  Zeichnet die Resultatkarten der Konstantstromquelle (Widerstand, Strom,
  Verlust, Bauteil).
------------------------------------------------------------------------------}
procedure TFormMain.PaintKsqCards;
var
  C: TCanvas;                                            // Zeichenfläche
  Gap, W, X, I: Integer;                                 // Abstand, Breite einer Karte, Position, Zähler
  R: TRect;                                              // aktuelle Karte
  Pad: Integer;                                          // Innenabstand
  Ok: Boolean;                                           // Resultat gültig
  LM: Boolean;                                           // Schaltung LM317
  T, Sub: string;                                        // Texte
  VC: TColor;                                            // Farbe des Werts
  TS: TTextStyle;                                        // Text mit Zeilenumbruch
  TH, SubTop: Integer;                                   // Zeilenhöhe, Oberkante des Untertexts
  ResTop, ResBot: Integer;                               // Lage des gezeichneten Widerstands

  {----------------------------------------------------------------------------
    Card
  ----------------------------------------------------------------------------
    Kartenrahmen, Titel, grosser Wert (passt sich der Breite an) und Untertext
  ----------------------------------------------------------------------------}
  procedure Card(const ATitle, AValue, ASub: string; AValueColor: TColor);
  var
    Y, Size: Integer;                                    // laufende Zeile, Schriftgrösse
    H15: Integer;                                        // Zeilenhöhe bei voller Schriftgrösse
  begin
    C.Brush.Style := bsSolid;
    C.Brush.Color := clrPanel;
    C.Pen.Color := clrBorder;
    C.Pen.Width := 1;
    C.Rectangle(R);
    C.Brush.Style := bsClear;
    Y := R.Top + Pad;
    C.Font.Name := FONT_UI;
    C.Font.Size := 8;
    C.Font.Style := [];
    C.Font.Color := clrTextDim;
    C.TextOut(R.Left + Pad, Y, ATitle);
    Inc(Y, C.TextHeight('Ag') + Px(2));
    C.Font.Style := [fsBold];
    C.Font.Color := AValueColor;
    Size := 15;
    C.Font.Size := Size;
    H15 := C.TextHeight('Ag');
    while (Size > 9) and (C.TextWidth(AValue) > R.Right - R.Left - 2 * Pad) do
    begin
      Dec(Size);
      C.Font.Size := Size;
    end;
    C.TextOut(R.Left + Pad, Y + H15 - C.TextHeight('Ag'), AValue);
    Inc(Y, H15);
    C.Font.Size := 8;
    C.Font.Style := [];
    C.Font.Color := clrTextSoft;
    if ASub <> '' then
    begin
      TS := C.TextStyle;
      TS.Wordbreak := True;
      TS.SingleLine := False;
      TS.Clipping := True;
      DrawCardSub(C, Types.Rect(R.Left + Pad, Y, R.Right - Pad, R.Bottom - Pad), KeepUnits(ASub));
    end;
  end;

begin
  C := PaintCards.Canvas;
  C.Brush.Color := clrWindow;
  C.FillRect(PaintCards.ClientRect);
  Gap := Px(8);
  Pad := Px(10);
  W := (PaintCards.Width - 3 * Gap) div 4;
  Ok := FKRes.Status = ksOk;
  LM := FKInput.Circuit = kcLM317;
  X := 0;
  for I := 0 to 3 do
  begin
    if I = 3 then
      R := Types.Rect(X, 0, PaintCards.Width, PaintCards.Height)
    else
      R := Types.Rect(X, 0, X + W, PaintCards.Height);
    C.ClipRect := R;
    C.Clipping := True;
    case I of
      0:
        begin
          T := Format(_(rsKCardR), [SeriesName(FKInput.Series)]);
          if Ok then
          begin
            Card(T, FormatOhm(FKRes.R), '', clrTextBright);
            // Farbnamen und Bauform unten (bis zwei Zeilen), darüber der Widerstand
            if FKRes.RRating > 0 then
              Sub := Format(_(rsKCardRSub), [BandNames(FKBands, ' · '), FormatRating(FKRes.RRating), FormatPower(FKRes.PR)])
            else
              Sub := Format(_(rsKCardRSub), [BandNames(FKBands, ' · '), _(rsCardRatingNone), FormatPower(FKRes.PR)]);
            C.Font.Size := 8;
            C.Font.Style := [];
            C.Font.Color := clrTextSoft;
            TH := C.TextHeight('Ag');
            if C.TextWidth(Sub) > R.Right - R.Left - 2 * Pad then
              SubTop := R.Bottom - Pad - 2 * TH
            else
              SubTop := R.Bottom - Pad - TH;
            TS := C.TextStyle;
            TS.Wordbreak := True;
            TS.SingleLine := False;
            TS.Clipping := True;
            C.Brush.Style := bsClear;
            DrawCardSub(C, Types.Rect(R.Left + Pad, SubTop, R.Right - Pad, R.Bottom - Pad), KeepUnits(Sub));
            ResBot := Min(R.Top + Px(80), SubTop - Px(4));
            ResTop := Max(R.Top + Px(58), ResBot - Px(24));
            if ResBot - ResTop >= Px(10) then
              DrawResistor(C, Types.Rect(R.Left + Pad, ResTop,
                R.Left + Pad + Min(Px(150), R.Right - R.Left - 2 * Pad), ResBot), FKBands);
          end
          else
            Card(T, '–', '', clrTextBright);
        end;
      1:
        if Ok then
        begin
          if not LM then
            Sub := Format(_(rsKCardISubT), [FormatMilliAmp(FKInput.I),
              FormatPercent(-KSQ_UBE_TC * 10 / KSQ_UBE_SENSE)])
          else if FKRes.UMax > FKRes.UMin then
            Sub := Format(_(rsKCardISubL), [FormatMilliAmp(FKInput.I),
              FormatVolt(FKRes.UMin), FormatVolt(FKRes.UMax)])
          else
            Sub := Format(_(rsKCardISubLFix), [FormatMilliAmp(FKInput.I)]);
          Card(_(rsKCardI), FormatMilliAmp(FKRes.IAct), Sub, clrTextBright);
        end
        else
          Card(_(rsKCardI), '–', '', clrTextBright);
      2:
        begin
          if LM then T := _(rsKCardLossL) else T := _(rsKCardLossT);
          if Ok then
          begin
            if kwTooHot in FKRes.Warnings then VC := clrError
            else if kwHeatsink in FKRes.Warnings then VC := clrWarn
            else VC := clrOk;
            if LM then
              Sub := KsqPartText
            else
              Sub := Format(_(rsKCardLossSubT), [KsqPartText, FormatOhm(FKRes.RB)]);
            Card(T, FormatPowerRange(FKRes.PLossMin, FKRes.PLossMax), Sub, VC);
          end
          else
            Card(T, '–', '', clrTextBright);
        end;
      3:
        begin
          if LM then
            Sub := Format(_(rsKCardNeedSubL), [KsqLedVolt])
          else
            Sub := Format(_(rsKCardNeedSubT), [KsqLedVolt]);
          if Ok then
            Card(_(rsKCardNeed), FormatVolt(FKRes.UNeed), Sub, clrOk)
          else if FKRes.Status = ksUTooLow then
            Card(_(rsKCardNeed), FormatVolt(FKRes.UNeed), Sub, clrError)
          else
            Card(_(rsKCardNeed), '–', '', clrTextBright);
        end;
    end;
    C.Clipping := False;
    Inc(X, W + Gap);
  end;
end;

{------------------------------------------------------------------------------
  KsqStatus
------------------------------------------------------------------------------
  Hinweis-Kästchen und Text der Statuszeile für die Konstantstromquelle (der
  wichtigste Hinweis gewinnt).
  Ablauf:
    1. Fehler: rotes Kästchen mit dem Grund
    2. Hinweise sammeln (Verlust, Kühlkörper, Spannung, Mindeststrom, Basisstrom, Mess-R); der erste bestimmt Kästchen und Text
    3. Sonst OK (grün) mit Spannungsbereich
------------------------------------------------------------------------------}
procedure TFormMain.KsqStatus(out ChipText, Txt: string; out Sym: Integer; out Fore, Back: TColor);
var
  Chips, Texts: array of string;                         // Hinweise in der Reihenfolge ihrer Wichtigkeit
  Tab: string;                                           // woran die Kühlfahne liegt

  {----------------------------------------------------------------------------
    Add
  ----------------------------------------------------------------------------
    einen Hinweis anhängen
  ----------------------------------------------------------------------------}
  procedure Add(const AChip, AText: string);
  begin
    SetLength(Chips, Length(Chips) + 1);
    SetLength(Texts, Length(Texts) + 1);
    Chips[High(Chips)] := AChip;
    Texts[High(Texts)] := AText;
  end;

begin
  Chips := nil;
  Texts := nil;
  // ----- 1. Fehler -----
  if FKRes.Status <> ksOk then
  begin
    ChipText := '';
    Sym := 2;
    Fore := clrError;
    Back := clrErrorBack;
    Txt := KsqStatusText(FKRes.Status);
    Exit;
  end;
  if kwTooHot in FKRes.Warnings then
    Add(_(rsKChipTooHot), Format(_(rsKWarnTooHot), [FormatPower(FKRes.PLossMax)]))
  else if kwHeatsink in FKRes.Warnings then
  begin
    if FKInput.Circuit = kcLM317 then Tab := _(rsKTabOut) else Tab := _(rsKTabCollector);
    Add(_(rsKChipHeat), Format(_(rsKWarnHeat), [KsqPartName(FKRes.Part), FormatPower(FKRes.PLossMax),
      IntToStr(Floor(FKRes.HeatsinkRth)), Tab]));
  end;
  if kwMinLoad in FKRes.Warnings then
    Add(_(rsKChipMinLoad), _(rsKWarnMinLoad));
  if kwBaseHigh in FKRes.Warnings then
    if FKRes.RBRating > 0 then
      Add(_(rsKChipBase), Format(_(rsKWarnBase), [FormatOhm(FKRes.RB), FormatPower(FKRes.PRB), FormatRating(FKRes.RBRating)]))
    else
      Add(_(rsKChipBase), Format(_(rsKWarnBase), [FormatOhm(FKRes.RB), FormatPower(FKRes.PRB), _(rsCardRatingNone)]));
  if kwRPower in FKRes.Warnings then
    Add(_(rsKChipRPower), Format(_(rsKWarnRPower), [FormatPower(FKRes.PR)]));
  if Length(Chips) > 0 then
  begin
    ChipText := Chips[0];
    Txt := Texts[0];
    if Length(Chips) > 1 then
      Txt := Txt + Format(_(rsMoreHints), [Length(Chips) - 1]);
    Sym := 1;
    Fore := clrWarn;
    Back := clrWarnBack;
  end
  else
  begin
    ChipText := _(rsKChipOk);
    if FKRes.UMax <= FKRes.UMin then
      Txt := _(rsKOkFix)
    else if FKInput.Circuit = kcLM317 then
      Txt := Format(_(rsKOkRangeL), [FormatPercent(FKRes.RvRise), FormatVolt(FKRes.UMax)])
    else
      Txt := Format(_(rsKOkRangeT), [FormatPercent(FKRes.RvRise), FormatVolt(FKRes.UMax), FormatPercent1(FKRes.KsqRise)]);
    Sym := 0;
    Fore := clrOk;
    Back := clrOkBack;
  end;
end;

{------------------------------------------------------------------------------
  KsqSummary
------------------------------------------------------------------------------
  Zusammenfassung der Konstantstromquelle für die Zwischenablage.
------------------------------------------------------------------------------}
function TFormMain.KsqSummary: string;
var
  SL: TStringList;                                       // Zeilen
begin
  if FKRes.Status <> ksOk then
    Exit(StringReplace(KsqStatusText(FKRes.Status), '_', '', [rfReplaceAll]));
  SL := TStringList.Create;
  try
    SL.Add(Format(_(rsKCopyTitle), [APP_VER, ComboKsq.Text]));
    SL.Add(StringReplace(Format(_(rsCopyInput), [KsqVoltRange, FKInput.N, LedColorName,
      FormatVolt(FKInput.Ud), FormatMilliAmp(FKInput.I)]), '_', '', [rfReplaceAll]));
    SL.Add(Format(_(rsKCopyR), [FormatOhm(FKRes.R), SeriesName(FKInput.Series), BandNames(FKBands, '-'),
      FormatOhm(FKRes.RCalc)]));
    SL.Add(Format(_(rsCopyCurrent), [FormatMilliAmp(FKRes.IAct)]));
    if FKInput.Circuit = kcTransistors then
      SL.Add(Format(_(rsKCopyRB), [FormatOhm(FKRes.RB), BandNames(FKBandsB, '-')]));
    SL.Add(Format(_(rsKCopyLoss), [FormatPowerRange(FKRes.PLossMin, FKRes.PLossMax), KsqPartText]));
    SL.Add(Format(_(rsKCopyNeed), [FormatVolt(FKRes.UNeed)]));
    Result := TrimRight(SL.Text);
  finally
    SL.Free;
  end;
end;

{==============================================================================
  REITER WECHSELSTROM
==============================================================================}

{------------------------------------------------------------------------------
  AcCircuitChange
------------------------------------------------------------------------------
  Andere Wechselstrom-Schaltung gewählt (Einfach / Ohne Flackern): neu
  rechnen und die Wahl speichern.
------------------------------------------------------------------------------}
procedure TFormMain.AcCircuitChange(Sender: TObject);
begin
  if FUpdating then Exit;
  ModeCaptions;                                          // Feld «Spitzenstrom» bzw. «LED-Strom»
  Recalc;
  WriteViewSetting(INI_KEY_AC, ComboAc.ItemIndex);
  DankAnstossen;                                         // eigene Eingabe des Benutzers
end;

{------------------------------------------------------------------------------
  RecalcAc
------------------------------------------------------------------------------
  Wechselstrom rechnen: Eingaben lesen (uAc), Farbringe bestimmen.
  Ablauf:
    1. Schaltung, Trafospannung und LED-Werte (gleiche Felder wie im Reiter
       «Vorwiderstand»)
    2. Rechnen (uAc) und Farbringe von R
    3. LED-Vorschau: einfach = schwächer (nur im eigenen Reiter)
------------------------------------------------------------------------------}
procedure TFormMain.RecalcAc;
var
  V: Double;                                             // umgewandelte Eingabe
begin
  // ----- 1. Eingaben -----
  FAInput := Default(TAcInput);
  if ComboAc.ItemIndex = Ord(acBridge) then
    FAInput.Circuit := acBridge
  else
    FAInput.Circuit := acSimple;
  // Trafospannung direkt aus dem Feld: Grenze 42 V~ prüft uAc
  if ParseDecimal(EditU.Text, V) then FAInput.U := V;
  FAInput.Ud := FInput.Ud;
  FAInput.I := FInput.I;
  FAInput.N := FInput.N;
  FAInput.Series := FInput.Series;
  // ----- 2. Rechnen, Farbringe -----
  FARes := CalculateAc(FAInput);
  FABands := nil;
  if (FARes.Status = asOk) and not ColorBands(FARes.Std, FAInput.Series, FABands) then
    FABands := nil;
  // ----- 3. LED-Vorschau -----
  if FMode = 3 then
    UpdateBlink;
end;

{------------------------------------------------------------------------------
  AcStatusText
------------------------------------------------------------------------------
  Fehlertext zum Status der Wechselstrom-Schaltung
------------------------------------------------------------------------------}
function TFormMain.AcStatusText(S: TAcStatus): string;

  {----------------------------------------------------------------------------
    RevIMax
  ----------------------------------------------------------------------------
    Höchster Spitzenstrom (A, auf 1 mA abgerundet), bei dem der Rückstrom
    durch die Schutzdiode 1 A nicht übersteigt: R ≥ R_berechnet, darum
    I_D ≤ I × (Û − 0,7 V) / (Û − U_LEDs).
    Parameter: UAc - Trafospannung (V~); ULeds - Spannung an den LEDs (V)
  ----------------------------------------------------------------------------}
  function RevIMax(UAc, ULeds: Double): Double;
  var
    UP: Double;                                          // Spitzenspannung (V)
  begin
    UP := UAc * Sqrt(2);
    Result := Floor(AC_I_REV_MAX * (UP - ULeds) / (UP - AC_UD_DIODE) * 1000) / 1000;
  end;

var
  UNeed: Double;                                         // nötige Trafospannung, auf 0,1 V~ aufgerundet
  IMax: Double;                                          // höchster zulässiger Spitzenstrom (A)
  Alt: TAcInput;                                         // Eingaben für eine Vergleichsrechnung
  AltRes: TAcResult;                                     // Resultat der Vergleichsrechnung
  N42: Integer;                                          // so viele LEDs gingen bei 42 V~
begin
  case S of
    asInvalidU: Result := Format(_(rsErrAU), [FormatVolt(AC_U_MAX)]);
    asOverVoltage: Result := Format(_(rsErrAUMax), [FormatVolt(AC_U_MAX)]);
    asRevTooHigh:
      begin
        // Höchster Spitzenstrom, bei dem der Rückstrom sicher reicht: mit R ≥ R_berechnet
        // gilt I_D ≤ I × (Û − 0,7 V) / (Û − U_LEDs), darum I ≤ 1 A × (Û − U_LEDs) / (Û − 0,7 V)
        IMax := RevIMax(FAInput.U, FARes.ULeds);
        Alt := FAInput;                                  // geht «Ohne Flackern» mit denselben Werten?
        Alt.Circuit := acBridge;
        if CalculateAc(Alt).Status = asOk then
          Result := Format(_(rsErrARev), [FormatNum(Ceil(FARes.IRevPeak * 100) / 100, 2, 2) + ' A',
            FormatNum(AC_I_REV_MAX, 1, 0) + ' A', FormatMilliAmp(IMax)])
        else
          Result := Format(_(rsErrARev2), [FormatNum(Ceil(FARes.IRevPeak * 100) / 100, 2, 2) + ' A',
            FormatNum(AC_I_REV_MAX, 1, 0) + ' A', FormatMilliAmp(IMax)]);
      end;
    asInvalidUd: Result := _(rsErrUd);
    asInvalidI: Result := _(rsErrI);
    asInvalidN: Result := Format(_(rsErrN), [MAX_LEDS]);
    asTooMuchCurrent: Result := _(rsErrACurrent);
    asUTooLow:
      begin
        // Abhilfe: mehr Spannung (nur bis 42 V~) und/oder weniger LEDs. Bei
        // «Einfach» prüfen, ob dort der Rückstrom reicht (IMax = kleinster
        // zulässiger Spitzenstrom der genannten Abhilfen, 1 = kein Zusatz).
        IMax := 1;
        UNeed := Ceil(FARes.UNeedAc * 10) / 10;
        if (FARes.NMax < 1) and (FARes.UNeedAc > AC_U_MAX) then
        begin
          // Wie viele LEDs gingen mit der höchsten erlaubten Spannung?
          Alt := FAInput;
          Alt.U := AC_U_MAX;
          AltRes := CalculateAc(Alt);
          if AltRes.Status = asUTooLow then N42 := AltRes.NMax else N42 := FAInput.N;
          if (FAInput.N > 1) and (N42 >= 1) then
          begin
            Result := Format(_(rsErrAUTooLow42), [FormatVolt(FAInput.U), AcLedVolt,
              FormatVolt(AC_U_MAX), N42]);
            IMax := RevIMax(AC_U_MAX, N42 * FAInput.Ud);
          end
          else
            Result := Format(_(rsErrAUTooLowMax), [AcLedVolt, FormatVolt(AC_U_MAX)]);
        end
        else if FARes.NMax < 1 then
        begin
          Result := Format(_(rsErrAUTooLow1), [FormatVolt(FAInput.U), AcLedVolt, FormatVolt(UNeed)]);
          IMax := RevIMax(UNeed, FARes.ULeds);
        end
        else if FARes.UNeedAc > AC_U_MAX then
        begin
          Result := Format(_(rsErrAUTooLowN), [FormatVolt(FAInput.U), AcLedVolt, FARes.NMax]);
          IMax := RevIMax(FAInput.U, FARes.NMax * FAInput.Ud);
        end
        else
        begin
          Result := Format(_(rsErrAUTooLow), [FormatVolt(FAInput.U), AcLedVolt,
            FormatVolt(UNeed), FARes.NMax]);
          IMax := Min(RevIMax(UNeed, FARes.ULeds), RevIMax(FAInput.U, FARes.NMax * FAInput.Ud));
        end;
        if (FAInput.Circuit = acSimple) and (IMax < FAInput.I) then
          Result := Result + Format(_(rsErrAAlsoCurrent), [FormatMilliAmp(IMax)]);
      end;
    asNoStdValue: Result := _(rsErrNoStd);
  else
    Result := '';
  end;
end;

{------------------------------------------------------------------------------
  AcLedVolt
------------------------------------------------------------------------------
  Wechselstrom: Spannung der LEDs als Text, z. B. "2 × 3,2 V"
------------------------------------------------------------------------------}
function TFormMain.AcLedVolt: string;
begin
  if FAInput.N > 1 then
    Result := IntToStr(FAInput.N) + ' × ' + FormatVolt(FAInput.Ud)
  else
    Result := FormatVolt(FAInput.Ud);
end;

{------------------------------------------------------------------------------
  AcDiodeName
------------------------------------------------------------------------------
  Name der empfohlenen Schutzdiode
------------------------------------------------------------------------------}
function TFormMain.AcDiodeName: string;
begin
  if FARes.Diode = ad1N4007 then Result := '1N4007' else Result := '1N4148';
end;

{------------------------------------------------------------------------------
  AcRatingText
------------------------------------------------------------------------------
  Empfohlene Bauform des Widerstands als Text («½ W», «5 W» oder «> 100 W»)
------------------------------------------------------------------------------}
function AcRatingText(W: Double): string;
begin
  if W > 0 then Result := FormatRating(W) else Result := '> 100 W';
end;

{------------------------------------------------------------------------------
  AcBridgeName, AcBridgeDiode
------------------------------------------------------------------------------
  Gleichrichter bzw. Einzeldioden: ab 0,5 A ein stärkerer Typ, damit Reserve
  für die Ladestromspitzen des Elkos bleibt.
------------------------------------------------------------------------------}
function AcBridgeName(I: Double): string;
begin
  if I >= 0.5 then Result := 'B80C3200' else Result := 'B80C1500';
end;

function AcBridgeDiode(I: Double): string;
begin
  if I >= 0.5 then Result := '1N5408' else Result := '1N4007';
end;

{------------------------------------------------------------------------------
  AcRechenwegLines
------------------------------------------------------------------------------
  Schritte des Rechenwegs für Wechselstrom mit den aktuellen Zahlen.
------------------------------------------------------------------------------}
function TFormMain.AcRechenwegLines: TStringArray;
var
  Res: TAcResult;                                        // Abkürzung
  Ser: string;                                           // Name der Normreihe
begin
  Result := nil;
  Res := FARes;
  if Res.Status <> asOk then
  begin
    SetLength(Result, 1);
    Result[0] := AcStatusText(Res.Status);
    Exit;
  end;
  Ser := SeriesName(FAInput.Series);
  SetLength(Result, 5);
  if FAInput.Circuit = acSimple then
  begin
    Result[0] := Format(_(rsAStepS1), [FormatVolt(FAInput.U), FormatVolt(Res.UPeak)]);
    Result[1] := ExactStd(Format(_(rsAStepS2), [FormatMilliAmp(FAInput.I), FormatVolt(Res.UPeak),
      FormatVolt(Res.ULeds), FormatMilliAmp(FAInput.I), FormatOhm(Res.RCalc), Ser, FormatOhm(Res.R)]),
      Ser, Res.RCalc, Res.R);
    Result[2] := Format(_(rsAStepS3), [FormatVolt(Res.ULeds), FormatMilliAmp(Res.IPeak),
      FormatMilliAmp(Res.IAvg), FormatPercent(Res.Brightness), FormatMilliAmp(FAInput.I)]);
    Result[3] := Format(_(rsAStepS4), [FormatPower(Res.PR), AcRatingText(Res.RRating)]);
    Result[4] := Format(_(rsAStepS5), [FormatVolt(Res.URevLed), FormatMilliAmp(Res.IRevPeak), AcDiodeName]);
  end
  else
  begin
    Result[0] := Format(_(rsAStepB1), [FormatVolt(Res.UPeak), FormatVolt(Res.UDc)]);
    Result[1] := Format(_(rsAStepB2), [FormatVolt(Res.UDc), FormatVolt(Res.ULeds), FormatVolt(Res.RippleCalc),
      FormatCap(Res.CCalc), FormatCap(Res.C)]);
    Result[2] := Format(_(rsAStepB3), [FormatVolt(Res.UDc), FormatVolt(Res.Ripple), FormatVolt(Res.UMean),
      FormatVolt(Res.UDc), FormatVolt(Res.CVolt)]);
    Result[3] := ExactStd(Format(_(rsAStepB4), [FormatVolt(Res.UMean), FormatVolt(Res.ULeds),
      FormatMilliAmp(FAInput.I), FormatOhm(Res.RCalc), Ser, FormatOhm(Res.R), FormatMilliAmp(Res.IAct)]),
      Ser, Res.RCalc, Res.R);
    Result[4] := Format(_(rsAStepB5), [FormatVolt(Res.UMean - Res.ULeds), FormatMilliAmp(Res.IAct),
      FormatPower(Res.PR), AcRatingText(Res.RRating), FormatPower(Res.PLeds)]);
  end;
end;

{------------------------------------------------------------------------------
  PaintAcSchematic
------------------------------------------------------------------------------
  Zeichnet den Schaltplan der gewählten Wechselstrom-Schaltung (uAcSchematic).
------------------------------------------------------------------------------}
procedure TFormMain.PaintAcSchematic;
var
  BC: TCanvas;                                           // Leinwand für das geglättete Zeichnen
  BR: TRect;                                             // Zeichenfläche darauf
  V: TAcSchemValues;                                     // Texte und Werte
  Col: TBlinkSchemColors;                                // Farben
  R: TRect;                                              // Zeichenfläche
  Ok: Boolean;                                           // Resultat gültig
  Dash: string;                                          // Platzhalter
  LedName: string;                                       // Farbname der LED
begin
  Dash := '–';
  Ok := FARes.Status = asOk;
  LedName := LedColorName;
  V := Default(TAcSchemValues);
  if FAInput.U > 0 then V.UText := 'U = ' + FormatVolt(FAInput.U) + '~' else V.UText := 'U = ' + Dash;
  if Ok then
  begin
    V.UPeakText := 'Û = ' + FormatVolt(FARes.UPeak);
    V.RText := 'R = ' + FormatOhm(FARes.R);
    if FAInput.Circuit = acSimple then
      V.RSubText := 'Î = ' + FormatMilliAmp(FARes.IPeak)
    else
      V.RSubText := 'I = ' + FormatMilliAmp(FARes.IAct);
    V.DiodeText := 'D ' + AcDiodeName;
    V.CapText := 'C = ' + FormatCap(FARes.C);
    V.CapSubText := FormatVolt(FARes.CVolt);
    V.UDcText := 'U_D_C = ' + FormatVolt(FARes.UDc);
    V.Bands := FABands;
  end
  else
  begin
    V.RText := 'R = ' + Dash;
    V.RSubText := '';
    V.DiodeText := 'D';
    V.CapText := 'C = ' + Dash;
  end;
  V.DiodeSubText := _(rsACardDiode);
  V.BridgeText := AcBridgeName(FAInput.I);
  V.BridgeSubText := Format(_(rsSchemBridgeAlt), [AcBridgeDiode(FAInput.I)]);
  if FAInput.N > 1 then
  begin
    V.LedText := Format(_(rsSchemLedN), [FAInput.N, LedName]);
    V.UFText := Format(_(rsSchemUFN), [FAInput.N, FormatVolt(FAInput.Ud)]);
  end
  else
  begin
    V.LedText := Format(_(rsSchemLed), [LedName]);
    V.UFText := Format(_(rsSchemUF), [FormatVolt(FAInput.Ud)]);
  end;
  V.LedCount := FAInput.N;                               // ab 4: LED, Punkte, LED
  V.LedColor := LedGlowColor(CurrentLed);

  Col.Line := clrLine;
  Col.Text := clrLine;
  Col.Accent := clrAccent;
  Col.Dim := clrTextDim;
  Col.Body := clrPanel;
  Col.LedOff := MixColor(V.LedColor, clrDeep, 0.22);

  R := PaintSchematic.ClientRect;
  InflateRect(R, -Px(16), -Px(16));
  if not BeginSmooth(PaintSchematic.Canvas, R, clrDeep, '', BC, BR) then Exit;
  if FAInput.Circuit = acSimple then
    DrawSchematicAcSimple(BC, BR, V, Col)
  else
    DrawSchematicAcBridge(BC, BR, V, Col);
  EndSmooth;
end;

{------------------------------------------------------------------------------
  PaintAcCards
------------------------------------------------------------------------------
  Zeichnet die Resultatkarten für Wechselstrom:
    Einfach:       Vorwiderstand, mittlerer Strom, Spitzenspannung, Schutzdiode
    Ohne Flackern: Vorwiderstand, LED-Strom, Elko, Gleichrichter
------------------------------------------------------------------------------}
procedure TFormMain.PaintAcCards;
var
  C: TCanvas;                                            // Zeichenfläche
  Gap, W, X, I: Integer;                                 // Abstand, Breite einer Karte, Position, Zähler
  R: TRect;                                              // aktuelle Karte
  Pad: Integer;                                          // Innenabstand
  Ok: Boolean;                                           // Resultat gültig
  Simple: Boolean;                                       // Schaltung Einfach
  T, Sub: string;                                        // Texte
  TH, SubTop: Integer;                                   // Zeilenhöhe, Oberkante des Untertexts
  ResTop, ResBot: Integer;                               // Lage des gezeichneten Widerstands

  {----------------------------------------------------------------------------
    Card
  ----------------------------------------------------------------------------
    Kartenrahmen, Titel, grosser Wert (passt sich der Breite an) und Untertext
  ----------------------------------------------------------------------------}
  procedure Card(const ATitle, AValue, ASub: string; AValueColor: TColor);
  var
    Y, Size: Integer;                                    // laufende Zeile, Schriftgrösse
    H15: Integer;                                        // Zeilenhöhe bei voller Schriftgrösse
  begin
    C.Brush.Style := bsSolid;
    C.Brush.Color := clrPanel;
    C.Pen.Color := clrBorder;
    C.Pen.Width := 1;
    C.Rectangle(R);
    C.Brush.Style := bsClear;
    Y := R.Top + Pad;
    C.Font.Name := FONT_UI;
    C.Font.Size := 8;
    C.Font.Style := [];
    C.Font.Color := clrTextDim;
    C.TextOut(R.Left + Pad, Y, ATitle);
    Inc(Y, C.TextHeight('Ag') + Px(2));
    C.Font.Style := [fsBold];
    C.Font.Color := AValueColor;
    Size := 15;
    C.Font.Size := Size;
    H15 := C.TextHeight('Ag');
    while (Size > 9) and (C.TextWidth(AValue) > R.Right - R.Left - 2 * Pad) do
    begin
      Dec(Size);
      C.Font.Size := Size;
    end;
    C.TextOut(R.Left + Pad, Y + H15 - C.TextHeight('Ag'), AValue);
    Inc(Y, H15);
    C.Font.Size := 8;
    C.Font.Style := [];
    C.Font.Color := clrTextSoft;
    if ASub <> '' then
      DrawCardSub(C, Types.Rect(R.Left + Pad, Y, R.Right - Pad, R.Bottom - Pad), KeepUnits(ASub));
  end;

begin
  C := PaintCards.Canvas;
  C.Brush.Color := clrWindow;
  C.FillRect(PaintCards.ClientRect);
  Gap := Px(8);
  Pad := Px(10);
  W := (PaintCards.Width - 3 * Gap) div 4;
  Ok := FARes.Status = asOk;
  Simple := FAInput.Circuit = acSimple;
  X := 0;
  for I := 0 to 3 do
  begin
    if I = 3 then
      R := Types.Rect(X, 0, PaintCards.Width, PaintCards.Height)
    else
      R := Types.Rect(X, 0, X + W, PaintCards.Height);
    C.ClipRect := R;
    C.Clipping := True;
    case I of
      0:
        begin
          // Vorwiderstand mit Farbringen, Bauform und Leistung (wie Konstantstrom)
          T := Format(_(rsBCardRv), [SeriesName(FAInput.Series)]);
          if Ok then
          begin
            Card(T, FormatOhm(FARes.R), '', clrTextBright);
            Sub := Format(_(rsKCardRSub), [BandNames(FABands, ' · '), AcRatingText(FARes.RRating),
              FormatPower(FARes.PR)]);
            C.Font.Size := 8;
            C.Font.Style := [];
            C.Font.Color := clrTextSoft;
            TH := C.TextHeight('Ag');
            if C.TextWidth(Sub) > R.Right - R.Left - 2 * Pad then
              SubTop := R.Bottom - Pad - 2 * TH
            else
              SubTop := R.Bottom - Pad - TH;
            C.Brush.Style := bsClear;
            DrawCardSub(C, Types.Rect(R.Left + Pad, SubTop, R.Right - Pad, R.Bottom - Pad), KeepUnits(Sub));
            ResBot := Min(R.Top + Px(80), SubTop - Px(4));
            ResTop := Max(R.Top + Px(58), ResBot - Px(24));
            if ResBot - ResTop >= Px(10) then
              DrawResistor(C, Types.Rect(R.Left + Pad, ResTop,
                R.Left + Pad + Min(Px(150), R.Right - R.Left - 2 * Pad), ResBot), FABands);
          end
          else
            Card(T, '–', '', clrTextBright);
        end;
      1:
        if not Ok and Simple then
          Card(_(rsACardIAvg), '–', '', clrTextBright)
        else if not Ok then
          Card(_(rsKCardI), '–', '', clrTextBright)
        else if Simple then
          Card(_(rsACardIAvg), FormatMilliAmp(FARes.IAvg), Format(_(rsACardIAvgSub),
            [FormatMilliAmp(FARes.IPeak), FormatPercent(FARes.Brightness), FormatMilliAmp(FAInput.I)]),
            clrTextBright)
        else
          Card(_(rsKCardI), FormatMilliAmp(FARes.IAct), Format(_(rsACardISubB),
            [FormatMilliAmp(FAInput.I), FormatPercent(FARes.IRipple)]), clrTextBright);
      2:
        if Simple then
        begin
          if FAInput.U > 0 then
            Sub := Format(_(rsACardPeakSub), [FormatVolt(FAInput.U) + '~'])
          else
            Sub := '';
          if Ok then
            Card(_(rsACardPeak), FormatVolt(FARes.UPeak), Sub, clrTextBright)
          else
            Card(_(rsACardPeak), '–', '', clrTextBright);
        end
        else if Ok then
        begin
          if awBigCap in FARes.Warnings then
            Card(_(rsACardCap), FormatCap(FARes.C), Format(_(rsACardCapSub), [FormatVolt(FARes.CVolt)]), clrWarn)
          else
            Card(_(rsACardCap), FormatCap(FARes.C), Format(_(rsACardCapSub), [FormatVolt(FARes.CVolt)]), clrOk);
        end
        else
          Card(_(rsACardCap), '–', '', clrTextBright);
      3:
        if Simple then
        begin
          if Ok then
            Card(_(rsACardDiode), AcDiodeName, Format(_(rsACardDiodeSub),
              [FormatVolt(FARes.URevLed), FormatVolt(FARes.UPeak)]), clrOk)
          else
            Card(_(rsACardDiode), '–', '', clrTextBright);
        end
        else if Ok then
          Card(_(rsACardBridge), AcBridgeName(FAInput.I), Format(_(rsACardBridgeSub),
            [AcBridgeDiode(FAInput.I), FormatVolt(FARes.UDc)]), clrOk)
        else
          Card(_(rsACardBridge), '–', '', clrTextBright);
    end;
    C.Clipping := False;
    Inc(X, W + Gap);
  end;
end;

{------------------------------------------------------------------------------
  AcStatus
------------------------------------------------------------------------------
  Hinweis-Kästchen und Text der Statuszeile für Wechselstrom.
  Ablauf:
    1. Fehler: rotes Kästchen mit dem Grund
    2. Hinweise (Widerstand über 1 W, grosser Elko): gelb
    3. Sonst OK (grün) mit dem Hinweis zur Schaltung
------------------------------------------------------------------------------}
procedure TFormMain.AcStatus(out ChipText, Txt: string; out Sym: Integer; out Fore, Back: TColor);
var
  N: Integer;                                            // Anzahl Hinweise
  Alt: TAcInput;                                         // gleiche Eingaben mit «Ohne Flackern»
  BridgeOk: Boolean;                                     // «Ohne Flackern» ginge mit denselben Werten
begin
  // ----- 1. Fehler -----
  if FARes.Status <> asOk then
  begin
    ChipText := '';
    Sym := 2;
    Fore := clrError;
    Back := clrErrorBack;
    Txt := AcStatusText(FARes.Status);
    Exit;
  end;
  // ----- 2. Hinweise -----
  Alt := FAInput;                                        // ginge «Ohne Flackern» mit denselben Werten?
  Alt.Circuit := acBridge;
  BridgeOk := CalculateAc(Alt).Status = asOk;
  N := 0;
  if awDim in FARes.Warnings then
  begin
    if N = 0 then
    begin
      ChipText := _(rsAChipDim);
      // «Ohne Flackern» nur nennen, wenn es mit denselben Werten geht
      if (FAInput.N > 1) and BridgeOk then
        Txt := Format(_(rsAWarnDim), [FormatPercent(Floor(FARes.Brightness * 100) / 100)])
      else if FAInput.N > 1 then
        Txt := Format(_(rsAWarnDim3), [FormatPercent(Floor(FARes.Brightness * 100) / 100)])
      else if FAInput.U >= AC_U_MAX - 1e-9 then
        Txt := Format(_(rsAWarnDim2), [FormatPercent(Floor(FARes.Brightness * 100) / 100)])   // mehr Spannung geht nicht
      else if BridgeOk then
        Txt := Format(_(rsAWarnDim1), [FormatPercent(Floor(FARes.Brightness * 100) / 100)])   // eine LED: mehr Spannung
      else
        Txt := Format(_(rsAWarnDim4), [FormatPercent(Floor(FARes.Brightness * 100) / 100)]);
    end;
    Inc(N);
  end;
  if awRPower in FARes.Warnings then
  begin
    if N = 0 then
    begin
      ChipText := _(rsAChipRPower);
      if FAInput.Circuit = acSimple then
        Txt := Format(_(rsAWarnRPower), [FormatPower(FARes.PR), AcRatingText(FARes.RRating)])
      else
        Txt := Format(_(rsAWarnRPowerB), [FormatPower(FARes.PR), AcRatingText(FARes.RRating)]);
    end;
    Inc(N);
  end;
  if awBigCap in FARes.Warnings then
  begin
    if N = 0 then
    begin
      ChipText := _(rsAChipBigCap);
      Txt := Format(_(rsAWarnBigCap), [FormatCap(FARes.C)]);
    end;
    Inc(N);
  end;
  if N > 1 then
    Txt := Txt + Format(_(rsMoreHints), [N - 1]);    // weitere Hinweise nur gezählt
  if N > 0 then
  begin
    Sym := 1;
    Fore := clrWarn;
    Back := clrWarnBack;
    Exit;
  end;
  // ----- 3. OK -----
  ChipText := _(rsAChipOk);
  if (FAInput.Circuit = acSimple) and BridgeOk then
    Txt := _(rsAOkSimple)
  else if FAInput.Circuit = acSimple then
    Txt := _(rsAOkSimple2)                               // «Ohne Flackern» reicht hier nicht
  else
    Txt := _(rsAOkBridge);
  Sym := 0;
  Fore := clrOk;
  Back := clrOkBack;
end;

{------------------------------------------------------------------------------
  AcSummary
------------------------------------------------------------------------------
  Zusammenfassung für die Zwischenablage (Wechselstrom).
------------------------------------------------------------------------------}
function TFormMain.AcSummary: string;
var
  SL: TStringList;                                       // Zeilen
begin
  if FARes.Status <> asOk then
    Exit(StringReplace(AcStatusText(FARes.Status), '_', '', [rfReplaceAll]));
  SL := TStringList.Create;
  try
    SL.Add(Format(_(rsACopyTitle), [APP_VER, ComboAc.Text]));
    SL.Add(StringReplace(Format(_(rsACopyInput), [FormatVolt(FAInput.U), FAInput.N, LedColorName,
      FormatVolt(FAInput.Ud), FormatMilliAmp(FAInput.I)]), '_', '', [rfReplaceAll]));
    SL.Add(Format(_(rsCopyStd), [FormatOhm(FARes.R), SeriesName(FAInput.Series), BandNames(FABands, '-'),
      FormatOhm(FARes.RCalc)]));
    if FAInput.Circuit = acSimple then
    begin
      SL.Add(Format(_(rsACopyISimple), [FormatMilliAmp(FARes.IPeak), FormatMilliAmp(FARes.IAvg)]));
      SL.Add(Format(_(rsACopyDiode), [AcDiodeName]));
    end
    else
    begin
      SL.Add(Format(_(rsCopyCurrent), [FormatMilliAmp(FARes.IAct)]));
      SL.Add(Format(_(rsACopyCap), [FormatCap(FARes.C), FormatVolt(FARes.CVolt)]));
      SL.Add(Format(_(rsACopyBridge), [AcBridgeName(FAInput.I), AcBridgeDiode(FAInput.I)]));
    end;
    SL.Add(Format(_(rsACopyPower), [FormatPower(FARes.PR), AcRatingText(FARes.RRating)]));
    Result := TrimRight(SL.Text);
  finally
    SL.Free;
  end;
end;

end.
