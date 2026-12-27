unit UnitCalcul;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Math, Grids, ChargeConstantes;



function CalculBlessure(Calcul: String; Force: Integer; Endurance: Integer; ForceMentale: Integer): Integer;
function ExtractStringBefore(const AText, ASeparator: string): string;
function ExtractStringAfter(const AText, ASeparator: string): string;
function ExtractString(const Source: string; StartIndex: Integer; const Delimiter: string): string;
function FindRowByText(StringGrid: TStringGrid; const SearchText: string; ColumnIndex: Integer): Integer;
function FindRowByCleTalent(StringGrid: TStringGrid; const CodeTalent: string; ColumnIndex: Integer): Integer;
function CountOccurrences(const Text, SubText: string): Integer;
function ExtractStringBetween(const AText, ASeparator1: string; ASeparator2: string): string;
function ExtractChaine(const SubStr, S: string; Offset: Integer): String;
Function GetTypeMetierEquipement(Equip: String): String;
procedure DecoupeEquipement(const Texte: String; Separateur: Char; Liste: TStrings);
Function CalculDegat(Calcul: String; Force: Integer): Integer;
function RechercherDansColonne(StringGrid: TStringGrid; const Recherche: string; Colonne: Integer): Integer;
function InList(StringRech: String; ListeValeur: String): Boolean;
function MultiChaine(LigneCalcul: String): Integer;
function ChaineSur(Taille: Integer; Orig: String): String;
Procedure DebutFin(Ch: String; var Deb: Integer; var Fin: Integer);
function RemoveQuotes(const Str: string): string;
Function CompareCompetence(Valeur1: String; Valeur2: String): Boolean;
Procedure DecodeBlessure(Calcul: String);
Procedure DecoupeCodeValeur(Code: String);
Procedure DecoupeCodeRecherche(Code: String);
Function CompareRechercheValeur(ValRecherche:String; ValTrouve:String):boolean;
Function CodeSansLivre(Code: String): String;
function MemeTalent(CodeTalent, Recherche: String): Boolean;
function ValeurTableD10(Table: String; Jet: Integer): Integer;

implementation

function ExtractChaine(const SubStr, S: string; Offset: Integer): String;
Var
  Ind: Integer;
  Ext: String = '';
  Nb:  Integer = 0;
  Fin: String = '';
begin
  For Ind := 1 to Length(S) do
    begin
      Ext := copy(S, Ind, 1);
      if Ext = SubStr then
        Nb := Nb + 1
      else if (Nb >= (OffSet -1)) and (Nb < (OffSet)) then
        Fin := Fin + Ext;
      if Nb > OffSet then
        break;
    end;
  result := Fin;
end;

function PosEx(const SubStr, S: string; Offset: Integer): Integer;
var
  P: Integer;
begin
  P := Pos(SubStr, Copy(S, Offset, Length(S) - Offset + 1));
  if P > 0 then
    Result := P + Offset - 1
  else
    Result := 0;
end;


function CountOccurrences(const Text, SubText: string): Integer;
var
  Position: Integer;
begin
  Result := 0;
  Position := Pos(SubText, Text);

  while Position > 0 do
  begin
    Inc(Result);
    Position := PosEx(SubText, Text, Position + Length(SubText));
  end;
end;

function ExtractStringBetween(const AText, ASeparator1: string; ASeparator2: string): string;
var
  SeparatorPos1:Integer;
  SeparatorPos2:Integer;
  Final:        String = '';
begin
  SeparatorPos1 := Pos(ASeparator1, AText);
  if SeparatorPos1 > 0 then
    Final := Copy(AText, SeparatorPos1+Length(ASeparator1), Length(AText));

  if Final <> '' then
    begin
      SeparatorPos2 := Pos(ASeparator2, Final);
      if SeparatorPos2 > 0 then
        Final := Copy(Final, 1, SeparatorPos2 - 1);
    end;

   Result := Final;
end;

function ExtractStringBefore(const AText, ASeparator: string): string;
var
  SeparatorPos: Integer;
begin
  SeparatorPos := Pos(ASeparator, AText);
  if SeparatorPos > 0 then
    Result := Copy(AText, 1, SeparatorPos - 1)
  else
    Result := AText;
end;

function ExtractStringAfter(const AText, ASeparator: string): string;
var
  SeparatorPos: Integer;
begin
  SeparatorPos := Pos(ASeparator, AText);
  if SeparatorPos > 0 then
    Result := Copy(AText, SeparatorPos + length(ASeparator), Length(AText))
  else
    Result := AText;
end;


function ExtractString(const Source: string; StartIndex: Integer; const Delimiter: string): string;
var
  DelimiterPos, NextDelimiterPos: Integer;
begin
  DelimiterPos := Pos(Delimiter, Source);
  NextDelimiterPos := DelimiterPos;

  for StartIndex := 1 to StartIndex - 1 do
  begin
    DelimiterPos := NextDelimiterPos;
    NextDelimiterPos := PosEx(Delimiter, Source, DelimiterPos + Length(Delimiter));
    if NextDelimiterPos = 0 then
      Break;
  end;

  if DelimiterPos > 0 then
    Result := Copy(Source, DelimiterPos + Length(Delimiter), NextDelimiterPos - DelimiterPos - Length(Delimiter))
  else
    Result := '';
end;


Function CalculBlessure(Calcul: String; Force: Integer; Endurance: Integer; ForceMentale: Integer): Integer;
  var
    Indice:    Integer;
    NbElem:    Integer;
    ChCalc:    string;
    Multi:     Integer;
    ValCalc:   Integer;
    BF,BE,BFM: Integer;
    ValAtt:    Integer;
  begin
    // Blessure
    NbElem := CountOccurrences(Calcul, '+') + 1;
    ValCalc := 0;
    BF := Floor(Force/10);
    BE := Floor(Endurance/10);
    BFM:= Floor(ForceMentale/10);
    for Indice := 1 to NbElem do
      begin
        ChCalc := ExtractChaine('+', Calcul, Indice);

        if Pos('x', ChCalc) > 0 then
          begin
            Multi := StrToInt(ExtractStringBefore(ChCalc, 'x'));
            ChCalc:= ExtractStringAfter(ChCalc, 'x');
          end
        else
          begin
            Multi := 1;
          end;
        case ChCalc of
          ConstBonusCaracF: ValAtt := BF;
          ConstBonusCaracE: ValAtt := BE;
          ConstBonusCaracFM:ValAtt := BFM;
        end;
        ValCalc := ValCalc + (ValAtt * Multi);
      end;

    Result := ValCalc;
  end;


function FindRowByText(StringGrid: TStringGrid; const SearchText: string; ColumnIndex: Integer): Integer;
  var
    row: Integer;
  begin
    Result := -1; // Valeur par défaut si la recherche ne trouve pas de correspondance

    for row := 0 to StringGrid.RowCount - 1 do
    begin
      if StringGrid.Cells[ColumnIndex, row] = SearchText then
      begin
        Result := row; // Correspondance trouvée, met à jour le numéro de ligne résultat
        Break; // Sort de la boucle après avoir trouvé la première correspondance
      end;
    end;
  end;

// Ligne d'un talent : le code exact d'abord, puis la meme cle (ce qui suit le premier '-', codes a nom
// V4 / V5) : un talent achete et le meme talent accorde par un autre livre tombent sur une seule ligne.
function FindRowByCleTalent(StringGrid: TStringGrid; const CodeTalent: string; ColumnIndex: Integer): Integer;
  var
    row: Integer;
    Cle: String;
  begin
    Result := FindRowByText(StringGrid, CodeTalent, ColumnIndex);
    if (Result <> -1) or (CodeTalent = '') then
      Exit;
    Cle := CodeSansLivre(CodeTalent);
    for row := 0 to StringGrid.RowCount - 1 do
      if CodeSansLivre(StringGrid.Cells[ColumnIndex, row]) = Cle then
        Exit(row);
  end;

// Decoupe une liste d'equipement sans interpreter les guillemets : ExtractStrings prenait
// l'apostrophe de "Wizard's Staff" pour une ouverture de texte et ne coupait plus.
procedure DecoupeEquipement(const Texte: String; Separateur: Char; Liste: TStrings);
  var
    Morceau: String;
  begin
    for Morceau in Texte.Split([Separateur]) do
      if TrimLeft(Morceau) <> '' then
        Liste.Add(TrimLeft(Morceau));
  end;

Function GetTypeMetierEquipement(Equip: String): String;
  var
    TypeEquipement:   String;
    Debut:            String;
    Strings:          TStringList;
    Ind:              Integer;
    Separateur:       Char;
  begin
    // Choix dont une branche est un ensemble (« A+B/C ») : type calcule branche par branche
    if (Pos(SeparateurEnsemble, Equip) > 0) and (Pos(SeparateurMulti, Equip) > 0) then
      begin
        Result  := '';
        Strings := TStringList.create;
        DecoupeEquipement(Equip, SeparateurMulti, Strings);
        for Ind := 0 to Strings.Count - 1 do
          begin
            if Ind > 0 then
              Result := Result + SeparateurMulti;
            Result := Result + GetTypeMetierEquipement(Strings[Ind]);
          end;
        Strings.Free;
        Exit;
      end;
    // Choix (SeparateurMulti, "A/B") et ensemble (SeparateurEnsemble, "A+B") produisent
    // chacun un type par code, joints par le meme separateur que celui du code (lu par
    // winmetier.pas/wincreation.pas/pdfmetier.pas qui decoupent TypeEquipement en miroir
    // de Equipement - CONTEXT.md, chantier equipement/avancement).
    if Pos(SeparateurEnsemble, Equip) > 0 then
      Separateur := SeparateurEnsemble
    else
      Separateur := SeparateurMulti;
    Strings := TStringList.create;
    DecoupeEquipement(Equip, Separateur, Strings);
    TypeEquipement := '';
    for Ind := 0 to Strings.Count - 1 do
    begin
      if TypeEquipement <> '' then
        TypeEquipement := TypeEquipement+Separateur;
      DecoupeCodeValeur(Strings[Ind]);
      Debut := copy(CodeValeur,1,5);
        case Debut of
          EquipementCC: TypeEquipement := TypeEquipement+TypeEquipCC;
          EquipementCT: TypeEquipement := TypeEquipement+TypeEquipCT;
          EquipementMu: TypeEquipement := TypeEquipement+TypeEquipMU;
          EquipementAr: TypeEquipement := TypeEquipement+TypeEquipAr;
          // EquipementTR (trapping) rendu explicite le 15/09/2026 (audit "listes fermees") :
          // resultat inchange (Divers, deja ce que rendait l'else), mais un futur prefixe non
          // liste ici tombera toujours dans le meme else sans laisser de trace - voir CONTEXT.md.
          EquipementTR: TypeEquipement := TypeEquipement+TypeEquipDi;
          else
            // code de competence de combat = choix d'une arme de cette competence (melee ou tir)
            if Pos('COMP_MELEE__', CodeValeur) = 1 then TypeEquipement := TypeEquipement+TypeEquipCC
            else if Pos('COMP_RANGED__', CodeValeur) = 1 then TypeEquipement := TypeEquipement+TypeEquipCT
            else TypeEquipement := TypeEquipement+TypeEquipDi;
        end;
    end;
    Strings.free;
    Result := TypeEquipement;
  end;

Function CalculDegat(Calcul: String; Force: Integer): Integer;
  var
    Indice:    Integer;
    NbElem:    Integer;
    ChCalc:    string;
    Multi:     Integer;
    ValCalc:   Integer;
    BF:        Integer;
    ValAtt:    Integer;
  begin
    // Blessure
    NbElem := CountOccurrences(Calcul, '+') + 1;
    ValCalc := 0;
    BF := Floor(Force/10);
    for Indice := 1 to NbElem do
    begin
      ChCalc := ExtractChaine('+', Calcul, Indice);
      ChCalc := StringReplace(ChCalc, '(', '', [rfReplaceAll]);
      ChCalc := StringReplace(ChCalc, ')', '', [rfReplaceAll]);

      if Pos('×', ChCalc) > 0 then
        begin
          Multi := StrToInt(ExtractStringBefore(ChCalc, '×'));
          ChCalc:= ExtractStringAfter(ChCalc, '×');
        end
      else
        begin
          Multi := 1;
        end;
      case ChCalc of
        ConstBonusCaracF:
          ValAtt := BF;
        else
          ValAtt := StrToIntDef(ChCalc,0);
      end;
      ValCalc := ValCalc + (ValAtt * Multi);
    end;

    Result := ValCalc;
  end;

function RechercherDansColonne(StringGrid: TStringGrid; const Recherche: string; Colonne: Integer): Integer;
  var
    Ligne: Integer;
  begin
    Result := -1; // Valeur de retour si la recherche n'est pas trouvée (-1 signifie "introuvable")
    for Ligne := 0 to StringGrid.RowCount - 1 do
    begin
      if CompareText(StringGrid.Cells[Colonne, Ligne], Recherche) = 0 then
      begin
        Result := Ligne; // On a trouvé la recherche à la ligne Ligne
        Break; // Sortir de la boucle une fois qu'on a trouvé la première occurrence
      end;
    end;
  end;

function InList(StringRech: String; ListeValeur: String): Boolean;
  Var
    Strings:          TStringList;
    Ind:              Integer;
    Trouve:           Boolean = false;
  Begin
    Strings := TStringList.create;
    DecoupeTexte([','], [], PChar(ListeValeur), Strings);
    for ind := 0 to Strings.count - 1 do
      if StringRech = Strings[ind] then
        begin
          Trouve := true;
          Break;
        end;

    Strings.free;
    Result := Trouve;
  end;

function MultiChaine(LigneCalcul: String): integer;
  var
    Deb:   String;
    Fin:   String;
    Total: float;
    ResI:  Integer;
  begin
    ResI := StrToIntDef(LigneCalcul,0);
    if pos('X',Lignecalcul) > 0 then
      begin
        deb   := ExtractStringBefore(Lignecalcul,'X');
        fin   := ExtractStringafter(Lignecalcul,'X');
        Total := StrTointDef(deb,0) * StrTointDef(fin,0);
        resI  := Trunc(Total);
      end;
     Result := ResI;
  end;

function ChaineSur(Taille: Integer; Orig: String): String;
  var
    Res: String = '';
    Dif: Integer= 0;
  begin
    Dif := Taille - Length(Orig);
    if Dif > 0 then
      Res := StringOfChar(' ', Dif*2);
    Result := Res + Orig;

  end;

Procedure DebutFin(Ch: String; var Deb: Integer; var Fin: Integer);
  var
    IndS: integer;
  begin
    IndS := Pos(SeparateurChance, Ch);
    if IndS > 0 then
      begin
        Deb := StrToInt(Copy(Ch, 1, IndS-1));
        Fin := StrToInt(Copy(Ch, IndS+1, Length(Ch)));
      end
    else
      begin
        Deb := StrToInt(Ch);
        Fin := StrToInt(Ch);
      end;
  end;

function RemoveQuotes(const Str: string): string;
Var
  Res: String;
begin
  // Seuls les guillemets qui ENTOURENT la valeur (format du XML : <Tag>"texte"</Tag>) sont
  // retires ; ceux du texte lui-meme ("new soldier") sont des donnees a conserver.
  Res := Str;
  if (Length(Res) >= 1) and (Res[1] = '"') then
    Delete(Res, 1, 1);
  if (Length(Res) >= 1) and (Res[Length(Res)] = '"') then
    Delete(Res, Length(Res), 1);
  Result := StringReplace(Res, '&amp;', '&', [rfReplaceAll]);
end;

Function CompareCompetence(Valeur1: String; Valeur2: String): Boolean;
  var
    Val1,Val2:  String;
    Res:        Boolean = false;
  begin
   Val1 := Valeur1;
   Val2 := Valeur2;
   res  := (pos(Val1, Val2) > 0);

   if not Res and (pos(ValeurGenerique, Valeur2) > 0) then
     begin
       Val1 := Valeur1;
       Val2 := ExtractStringBefore(Valeur2,ValeurGenerique);
       res  := (Pos(Val2, Val1) > 0);
     end;

   if not Res and (pos(ValeurGenerique, Valeur1) > 0) then
     begin
       Val1 := ExtractStringBefore(Valeur1,ValeurGenerique);
       Val2 := Valeur2;
       res  := (Pos(Val1, Val2) > 0);
     end;

    Result := Res;
  end;

Procedure DecodeBlessure(Calcul: String);
  var
    Indice:    Integer;
    NbElem:    Integer;
    ChCalc:    string;
    Multi:     Integer;
  begin
    // Blessure
    NbElem      := CountOccurrences(Calcul, '+') + 1;
    SelectWinF  := 0;
    SelectWinE  := 0;
    SelectWinFM := 0;
    for Indice := 1 to NbElem do
      begin
        ChCalc := ExtractChaine('+', Calcul, Indice);

        if Pos('x', ChCalc) > 0 then
          begin
            Multi := StrToInt(ExtractStringBefore(ChCalc, 'x'));
            ChCalc:= ExtractStringAfter(ChCalc, 'x');
          end
        else
          begin
            Multi := 1;
          end;
        case ChCalc of
          ConstBonusCaracF: SelectWinF   := Multi;
          ConstBonusCaracE: SelectWinE   := Multi;
          ConstBonusCaracFM:SelectWinFM  := Multi;
        end;
      end;
  end;

Procedure DecoupeCodeValeur(Code: String);

  begin
       if pos(SeparateurLivre, Code) > 0 then
         begin
           LivreValeur := ExtractStringBefore(Code,SeparateurLivre);
           CodeValeur  := ExtractStringAfter(Code,SeparateurLivre);
         end
       else
         begin
           CodeValeur  := Code;
           LivreValeur := '';
         end;
  end;

Procedure DecoupeCodeRecherche(Code: String);

  begin
       if pos(SeparateurLivre, Code) > 0 then
         begin
           LivreRecherche := ExtractStringBefore(Code,SeparateurLivre);
           CodeRecherche  := ExtractStringAfter(Code,SeparateurLivre);
         end
       else
         begin
           CodeRecherche  := Code;
           LivreRecherche := '';
         end;
  end;


// Renvoie le code prive de son prefixe de livre, SANS toucher aux variables globales
// LivreValeur / CodeValeur / LivreRecherche / CodeRecherche que posent les DecoupeCode*.
// Sert aux comparaisons partielles (radical d'un talent a specialisation, par exemple),
// qui lisaient jusqu'ici l'etat laisse par le dernier appel a CompareRechercheValeur :
// un etat partage qui ne survit pas au durcissement de VerifieRecherche. CONTEXT.md 2.49.
Function CodeSansLivre(Code: String): String;
  begin
    if pos(SeparateurLivre, Code) > 0 then
      Result := ExtractStringAfter(Code, SeparateurLivre)
    else
      Result := Code;
  end;

// Meme talent : meme code (convention de CompareRechercheValeur, code prefixe en premier) ou, hors V2, meme cle
// (ce qui suit le premier '-', codes a nom V4 / V5). V2 exclu : 25 cles communes a des talents differents.
Function MemeTalent(CodeTalent, Recherche: String): Boolean;
  begin
    Result := CompareRechercheValeur(CodeTalent, Recherche);
    if (not Result) and (ValVersion <> 'WFRP2') and (CodeTalent <> '') and (Recherche <> '') then
      Result := CodeSansLivre(CodeTalent) = CodeSansLivre(Recherche);
  end;

Function VerifieRecherche():Boolean;
// Durci une premiere fois le 06/09/2026 (CONTEXT.md §2.49 etape 4), puis REVERTE le jour
// meme : le durcissement cassait tous les GetTexteLibelle('PDF_XXX'/'LAB_XXX'/'MESS_XXX'/
// 'SHORTATTR_XXX'/'CORRUPTION_XXX') ecrits en dur sans prefixe RULES- (plusieurs centaines
// d'occurrences au total, PDF normal ET Feldo2P) - perimetre bien plus large que ce que
// mesurait le mouchard TraceNu*, qui ne voyait que les validations faites au chargement des
// livres, pas les appels faits pendant la generation d'un PDF.
// Redurci le 06/09/2026 (encore la meme nuit) une fois TOUTES ces occurrences prefixees
// (223 PDF_, 22 LAB_, 57 MESS_, 11 SHORTATTR_, 2 CORRUPTION_ - CONTEXT.md §2.49 etape 4),
// verifie fichier par fichier par diff, et apres tour d'ecran de Nono sans affichage errone.
// RE-REVERTE le 06/09/2026 (meme nuit, encore plus tard) : Nono a signale les Basic Skills
// entierement a 0/vides sur les deux PDF. Cause : ChercheCompetence (chargecompetence.pas)
// suit la MEME convention que GetTexteLibelle - CompareRechercheValeur(code prefixe en 1er,
// code court en 2nd) - mais avec des codes courts ecrits en dur eux aussi, jamais vus par
// l'audit precedent qui ne portait que sur les appels a GetTexteLibelle. Trouve :
// PdfPersonnageCompetenceTri (pdfpersonnage.pas l.417-442), 26 codes nus type 'COMPESQU',
// tous des competences de base RULEBOOK (confirme par Nono), prefixes RULES-COMPXXX.
// Redurci une 3e fois le 06/09/2026 (encore plus tard) une fois ces 26 codes prefixes.
// Decision de Nono (06/09) : corriger au fil de l'eau plutot qu'auditer tout le projet -
// si un autre ecran affiche 0/vide apres ce changement, meme cause probable (code litteral
// nu passe a une fonction Cherche*), chercher le meme motif (ListXxx.Add('CODE') sans
// prefixe RULES- juste avant l'appel a ChercheXxx) plutot que d'incriminer autre chose.
begin
  result := (LivreRecherche = LivreValeur) and (CodeRecherche = CodeValeur);
  end;

Function CompareRechercheValeur(ValRecherche:String; ValTrouve:String):boolean;
var
  Trouve: Boolean = false;
begin
  DecoupeCodeRecherche(ValRecherche);
  DecoupeCodeValeur(ValTrouve);
  Trouve := VerifieRecherche();

  result := Trouve;
end;

// Valeur d'une table "1-3: 11; 4-6: 12; 10: 14" pour un jet de d10
function ValeurTableD10(Table: String; Jet: Integer): Integer;
var
  Lignes: TStringList;
  K, P, Bas, Haut: Integer;
  Plage, Val: String;
begin
  Result := 0;
  // valeur fixe (familier lie : "6") : pas de table, le jet n'intervient pas
  if Pos(':', Table) = 0 then
    Exit(StrToIntDef(Trim(Table), 0));
  Lignes := TStringList.Create;
  try
    Lignes.Delimiter     := ';';
    Lignes.StrictDelimiter := true;
    Lignes.DelimitedText := Table;
    for K := 0 to Lignes.Count - 1 do
      begin
        P := Pos(':', Lignes[K]);
        if P = 0 then Continue;
        Plage := Trim(Copy(Lignes[K], 1, P - 1));
        Val   := Trim(Copy(Lignes[K], P + 1, Length(Lignes[K])));
        P := Pos('-', Plage);
        if P > 0 then
          begin
            Bas  := StrToIntDef(Copy(Plage, 1, P - 1), 0);
            Haut := StrToIntDef(Copy(Plage, P + 1, Length(Plage)), 0);
          end
        else
          begin
            Bas  := StrToIntDef(Plage, 0);
            Haut := Bas;
          end;
        if (Jet >= Bas) and (Jet <= Haut) then
          Exit(StrToIntDef(Val, 0));
      end;
  finally
    Lignes.Free;
  end;
end;

end.
