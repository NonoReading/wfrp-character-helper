unit PdfPersonnageImpmal;

{$mode ObjFPC}{$H+}

// PDF de personnage Imperium Maledictum (IMPMAL) : les valeurs sont ecrites SUR l'image de la feuille officielle
// (Character Sheet, 2 pages, 612 x 763.68 points ; PICTURES\IMPMAL\PDF\FOND-1.jpg / FOND-2.jpg, hors depot).
// Meme principe que PdfPersonnageTow.
// GEOMETRIE : coordonnees en pixels de la feuille rendue a 70 dpi (595 x 743), origine EN HAUT A GAUCHE.
// Branche par PdfPersonnageImpmalHook (pdfpersonnage.pas) : l'unite s'enregistre dans initialization.

interface

uses
  Classes, SysUtils, fpPDF, PdfUtils, PdfPersonnage, ChargeConstantes, ChargeTexte, ChargePersonnage,
  ChargeRace, ChargeMetier, ChargeCompetence, ChargeTalent, ChargeArme, ChargeArmure, ChargeArmeBonus,
  ChargeArmureBonus, ChargeSort, ChargeRaceAttribut, UnitCalcul, Dialogs, LCLIntf, Math, StrUtils;

Procedure PdfPersonnageImpmal(Personnage: StructurePersonnage);

implementation

const
  PL = 215.9;                // largeur de la feuille (mm) : 612 pt
  PH = 269.41;               // hauteur de la feuille (mm) : 763.68 pt
  Px = PL / 595;             // un pixel a 70 dpi, en mm
  CodePer       = 'RULES-ATTR_Per';
  CodeSanctionne = 'RULES-T_SANCTIONED_PSYKER';
  CodePsyker    = 'RULES-T_PSYKER';
  CodeEnergie   = 'RULES-ARMOB_POWERED';
  CodeDiscret   = 'RULES-ARMOB_SUBTLE';
  BonusEnergie  = 10;        // Force de l'armure energetique allumee (Core Book p.140)
  // ordre des lignes de la feuille : colonne de gauche puis colonne de droite
  Competences: array[0..19] of String = (
    'ATHLETICS', 'AWARENESS', 'DEXTERITY', 'DISCIPLINE', 'FORTITUDE', 'INTUITION', 'LINGUISTICS', 'LOGIC', 'LORE', 'MEDICAE',
    'MELEE', 'NAVIGATION', 'PRESENCE', 'PILOTING', 'PSYCHIC_MASTERY', 'RANGED', 'RAPPORT', 'REFLEXES', 'STEALTH', 'TECH');
  YComp: array[0..9] of Single = (268, 282, 296, 310, 324, 338, 352, 366, 380, 393);

var
  Page: TPDFPage;

// ---------------------------------------------------------------- outils de dessin (pixels, Y vers le bas)

procedure Ecrit(X1, X2, YBase: Single; const Texte: String; Taille: Integer = 8; PoliceMin: Integer = 5);
  begin
    if Texte = '' then Exit;
    PdfTaillePolice(Page, PdfFontValue, ConstPoliceArial, Taille);
    PdfEcrit(Page, X1 * Px, X2 * Px, PH - YBase * Px, Texte, PoliceMin);
  end;

// Texte centre sur Xc
procedure Centre(Xc, YBase: Single; const Texte: String; Taille: Integer = 9);
  begin
    if Texte = '' then Exit;
    PdfTaillePolice(Page, PdfFontValue, ConstPoliceArial, Taille);
    PdfCentre(Page, (Xc - 16) * Px, (Xc + 16) * Px, PH - YBase * Px, Texte);
  end;

procedure Nombre(Xc, YBase: Single; N: Integer; Taille: Integer = 9);
  begin
    Centre(Xc, YBase, IntToStr(N), Taille);
  end;

// Texte coupe aux mots, MaxLignes au plus
procedure Paragraphe(X1, X2, Y0, Pas: Single; const Texte: String; Taille, MaxLignes: Integer);
  var
    Mots: TStringList;
    Ligne, Essai: String;
    J, Cpl, N: Integer;
  begin
    if Trim(Texte) = '' then Exit;
    Cpl  := Max(10, Trunc((X2 - X1) / (0.5 * Taille)));
    Mots := TStringList.Create;
    try
      DecoupeTexte([' '], [], PChar(Texte), Mots);
      Ligne := '';
      N := 0;
      for J := 0 to Mots.Count - 1 do
        begin
          Essai := Trim(Ligne + ' ' + Mots[J]);
          if (Length(Essai) > Cpl) and (Ligne <> '') then
            begin
              if N >= MaxLignes then Exit;
              Ecrit(X1, X2, Y0 + N * Pas, Ligne, Taille);
              Inc(N);
              Ligne := Mots[J];
            end
          else
            Ligne := Essai;
        end;
      if N < MaxLignes then
        Ecrit(X1, X2, Y0 + N * Pas, Ligne, Taille);
    finally
      Mots.Free;
    end;
  end;

// ---------------------------------------------------------------- lecture des donnees

function Carac(const Personnage: StructurePersonnage; const Code: String): Integer;
  var Bonus: String;
  begin
    Bonus := '';
    Result := PdfPersonnageAttribut(Personnage, Code, Bonus).Total;
  end;

function TypeEgal(const A, B: String): Boolean;
  begin
    Result := TrimRight(A) = TrimRight(B);
  end;

function ADuTalent(const Personnage: StructurePersonnage; const Code: String): Boolean;
  var Niv: Integer;
  begin
    Result := PdfPersonnageTalent(Personnage, Code, Niv).Total > 0;
  end;

// Armure energetique : sur la feuille, la valeur entre parentheses est celle armure allumee
function Energisee(const Personnage: StructurePersonnage): Boolean;
  var Eq: StructurePersonnageEquipement;
  begin
    Result := False;
    for Eq in Personnage.Equipement do
      if TypeEgal(Eq.TypeEquipement, TypeEquipAr)
         and (Pos(CodeEnergie, ChercheArmure(Eq.CodeEquipement).ListeBonus) > 0) then
        Exit(True);
  end;

// Bonus de caracteristique donne par un implant porte (Core Book p.153) :
// Augery Array +5 Perception, Calculus Logi Upgrade +5 Intelligence
function BonusImplant(const Personnage: StructurePersonnage; const Attribut: String): Integer;
  var Eq: StructurePersonnageEquipement;
  begin
    Result := 0;
    for Eq in Personnage.Equipement do
      begin
        if (Attribut = CodePer) and (Eq.CodeEquipement = 'RULES-TRAP_AUGERY_ARRAY') then
          Result := Result + 5;
        if (Attribut = ConstCaracInt) and (Eq.CodeEquipement = 'RULES-TRAP_CALCULUS_LOGI_UPGRADE') then
          Result := Result + 5;
      end;
  end;

// « 34 » ou « 34 (44) »
function DeuxValeurs(const Eteinte, Allumee: String): String;
  begin
    Result := Eteinte;
    if Allumee <> Eteinte then Result := Result + ' (' + Allumee + ')';
  end;

// Total d'une competence, double si elle depend de la Force et que l'armure est energetique
procedure TotalCompetence(const Personnage: StructurePersonnage; const Code: String; Total: Integer;
                          Xc, YBase: Single; Taille: Integer = 9);
  var Attribut: String;
  begin
    Attribut := ChercheCompetence(Code).CodeAttribut;
    if Attribut = '' then Attribut := ChercheCompetence(FamilleCompetence(Code)).CodeAttribut;
    Total := Total + BonusImplant(Personnage, Attribut);
    if (Attribut = ConstCaracF) and Energisee(Personnage) then
      Centre(Xc, YBase, DeuxValeurs(IntToStr(Total), IntToStr(Total + BonusEnergie)), 6)
    else
      Nombre(Xc, YBase, Total, Taille);
  end;

// Degats « +(BATTR_S)+3 » avec le bonus de Force ; texte brut si la formule n'est pas numerique
function Degats(const Calcul: String; BonusForce: Integer): String;
  var
    T: String;
    I, Somme, Signe, N: Integer;
  begin
    T := StringReplace(Calcul, '(BATTR_S)', IntToStr(BonusForce), [rfReplaceAll]);
    T := StringReplace(T, ' ', '', [rfReplaceAll]);
    if (T = '') or (T = '-') then Exit('-');
    Somme := 0; Signe := 1; I := 1;
    while I <= Length(T) do
      begin
        if T[I] = '+' then begin Signe := 1; Inc(I); end
        else if T[I] = '-' then begin Signe := -1; Inc(I); end
        else if T[I] in ['0'..'9'] then
          begin
            N := 0;
            while (I <= Length(T)) and (T[I] in ['0'..'9']) do
              begin
                N := N * 10 + Ord(T[I]) - 48;
                Inc(I);
              end;
            Somme := Somme + Signe * N;
            Signe := 1;
          end
        else Exit(Calcul);
      end;
    Result := IntToStr(Somme);
  end;

// Liste de qualites « CODE val,CODE val » -> libelles
function Qualites(const Liste: String; Armure: Boolean): String;
  var
    Morceaux: TStringList;
    I, P: Integer;
    Code, Valeur, Lib: String;
  begin
    Result := '';
    if (Liste = '') or (Liste = '-') then Exit;
    Morceaux := TStringList.Create;
    try
      Morceaux.StrictDelimiter := True;
      Morceaux.CommaText := Liste;
      for I := 0 to Morceaux.Count - 1 do
        begin
          Code   := Trim(Morceaux[I]);
          Valeur := '';
          P := Pos(' ', Code);
          if P > 0 then
            begin
              Valeur := Copy(Code, P + 1, 99);
              Code   := Copy(Code, 1, P - 1);
            end;
          if Armure then Lib := ChercheArmureBonus(Code).Libelle
          else Lib := ChercheArmeBonus(Code).Libelle;
          if Lib = '' then Lib := Code;
          if Valeur <> '' then
            Lib := Trim(StringReplace(Lib, '(Rating)', '', [])) + ' ' + Valeur;
          if Result <> '' then Result := Result + ', ';
          Result := Result + Lib;
        end;
    finally
      Morceaux.Free;
    end;
  end;

// ---------------------------------------------------------------- page 1

procedure BlocIdentite(const Personnage: StructurePersonnage);
  var
    XpTotal: Integer;
  begin
    Ecrit(32, 200, 108, Personnage.NomPersonnage, 11);
    // les libelles sont SOUS les traits : la valeur s'ecrit au-dessus du trait, sur toute sa largeur
    Ecrit(214, 298, 60, ChercheRace(Personnage.Race).Libelle);
    Ecrit(304, 388, 60, ChercheMetier(Personnage.MetierEnCours.CodeMetier).Libelle);
    if Personnage.Role <> '' then
      Ecrit(393, 477, 60, ChercheMetier(Personnage.Role).Libelle);
    if Personnage.Age > 0 then Ecrit(214, 262, 85, IntToStr(Personnage.Age));
    Ecrit(274, 326, 85, Personnage.EyeColors);
    Ecrit(335, 385, 85, Personnage.HairColors);
    if Personnage.Height > 0 then Ecrit(394, 446, 85, IntToStr(Personnage.Height));
    if Personnage.PoidsV2 > 0 then Ecrit(454, 506, 85, IntToStr(Personnage.PoidsV2));
    Ecrit(214, 475, 108, Personnage.SigneDistinctifV2);
    XpTotal := Personnage.XpTotal;
    Centre(503, 108, IntToStr(Personnage.XpActuel));
    Centre(545, 108, IntToStr(XpTotal - Personnage.XpActuel));
  end;

procedure BlocCaracteristiques(const Personnage: StructurePersonnage);
  const
    Codes: array[0..8] of String = (ConstCaracCC, ConstCaracCT, ConstCaracF, ConstCaracE, ConstCaracAg,
                                    ConstCaracInt, CodePer, ConstCaracFM, ConstCaracSoc);
    X: array[0..8] of Single = (87.7, 111.9, 135.9, 159.8, 183.8, 208.2, 232.4, 256.7, 279.9);
  var
    K, Corruption: Integer;
    Bonus: String;
    D: StructureDonnee;
    Ligne: StructurePersonnageCorruption;
  begin
    for K := 0 to 8 do
      begin
        Bonus := '';
        D := PdfPersonnageAttribut(Personnage, Codes[K], Bonus);
        Nombre(X[K], 182, D.Base);
        if D.Augmentation <> 0 then Nombre(X[K], 195, D.Augmentation);
        if (Codes[K] = ConstCaracF) and Energisee(Personnage) then
          Centre(X[K], 208, DeuxValeurs(IntToStr(D.Total), IntToStr(D.Total + BonusEnergie)), 7)
        else
          Nombre(X[K], 208, D.Total + BonusImplant(Personnage, Codes[K]));
      end;
    // Fate : le total seulement, la valeur courante se note en jouant
    Nombre(366, 190, Carac(Personnage, 'RULES-ATTR_Fate'), 12);
    Corruption := 0;
    for Ligne in Personnage.Corruption do
      Corruption := Corruption + Ligne.Montant;
    if Corruption <> 0 then Nombre(420, 190, Corruption, 12);
  end;

procedure BlocCompetences(const Personnage: StructurePersonnage);
  var
    K, Niv, Propre, N, I: Integer;
    D, Mere: StructureDonnee;
    Y: Single;
    Code: String;
    Faites: TStringList;
  begin
    for K := 0 to 19 do
      begin
        D := PdfPersonnageCompetence(Personnage, 'RULES-COMP_' + Competences[K], Niv);
        Y := YComp[K mod 10];
        if K < 10 then
          begin
            Nombre(136, Y, D.Base);
            if D.Augmentation > 0 then Nombre(162, Y, D.Augmentation div 5);
            TotalCompetence(Personnage, 'RULES-COMP_' + Competences[K], D.Total, 186, Y);
          end
        else
          begin
            Nombre(321, Y, D.Base);
            if D.Augmentation > 0 then Nombre(347, Y, D.Augmentation div 5);
            TotalCompetence(Personnage, 'RULES-COMP_' + Competences[K], D.Total, 372, Y);
          end;
      end;
    // specialisations : seulement celles qui ont leurs propres avances
    N := 0;
    Faites := TStringList.Create;
    try
      for I := 0 to ListCompetence.Count - 1 do
        begin
          Code := ListCompetence[I].CodeCompetence;
          if (FamilleCompetence(Code) = Code) or (Pos('__*', Code) > 0) or (Faites.IndexOf(Code) >= 0) then Continue;
          Faites.Add(Code);
          D      := PdfPersonnageCompetence(Personnage, Code, Niv);
          Mere   := PdfPersonnageCompetence(Personnage, FamilleCompetence(Code), Niv);
          Propre := D.Augmentation - Mere.Augmentation;
          if (Propre <= 0) or (N >= 10) then Continue;
          Y := YComp[N];
          Ecrit(398, 466, Y, ChercheCompetence(Code).Libelle, 7);
          Ecrit(468, 516, Y, ChercheCompetence(FamilleCompetence(Code)).Libelle, 7);
          Nombre(531, Y, Propre div 5);
          TotalCompetence(Personnage, Code, D.Total, 553, Y);
          Inc(N);
        end;
    finally
      Faites.Free;
    end;
  end;

procedure BlocTalents(const Personnage: StructurePersonnage);
  var
    Faits: TStringList;
    N: Integer;

  procedure Ajoute(const Code: String);
    var
      T: StructureTalent;
      Nom, Effet: String;
      Y: Single;
    begin
      if (Faits.IndexOf(Code) >= 0) or (N >= 11) then Exit;
      Faits.Add(Code);
      T := ChercheTalent(Code);
      Nom := T.Libelle;
      if Nom = '' then Nom := Code;
      Effet := T.Resume;
      if Effet = '' then Effet := T.Description;
      Y := 583 + N * 14.05;
      Ecrit(218, 286, Y, Nom, 7);
      Paragraphe(290, 566, Y - 5, 5.5, Effet, 5, 2);
      Inc(N);
    end;

  var
    I: Integer;
  begin
    N := 0;
    Faits := TStringList.Create;
    try
      for I := 0 to High(Personnage.CreationTalent) do Ajoute(Personnage.CreationTalent[I].CodeTalent);
      for I := 0 to High(Personnage.AugmentationTalent) do Ajoute(Personnage.AugmentationTalent[I].CodeTalent);
    finally
      Faits.Free;
    end;
  end;

// ---------------------------------------------------------------- page 2

procedure BlocCombat(const Personnage: StructurePersonnage);
  var
    Niv: Integer;
  begin
    Nombre(79, 90, Carac(Personnage, CodePer) div 10 + Carac(Personnage, ConstCaracAg) div 10, 14);
    TotalCompetence(Personnage, 'RULES-COMP_MELEE',
                    PdfPersonnageCompetence(Personnage, 'RULES-COMP_MELEE', Niv).Total, 46, 130, 12);
    Nombre(78, 130, PdfPersonnageCompetence(Personnage, 'RULES-COMP_RANGED', Niv).Total, 12);
    Nombre(109, 130, PdfPersonnageCompetence(Personnage, 'RULES-COMP_REFLEXES', Niv).Total, 12);
    Nombre(212, 98, CalculBlessure(ChercheRaceAttribut(Personnage.Race, ConstCaracBlessure).CalculRace,
                                   Carac(Personnage, ConstCaracF), Carac(Personnage, ConstCaracE),
                                   Carac(Personnage, ConstCaracFM)), 14);
  end;

procedure BlocEquipement(const Personnage: StructurePersonnage);
  var
    Eq: StructurePersonnageEquipement;
    Arme: StructureArme;
    Armure: StructureArmure;
    NbArme, NbArmure, NbDivers, Enc, EncEnergie, BF, Charge, Niv, Tete, Bras, Corps, Jambes: Integer;
    TeteDiscret, BrasDiscret, CorpsDiscret, JambesDiscret, NbAugBras, NbAugJambes: Integer;
    Y, X: Single;
    Zones, Lieux, T: String;

  procedure AjouteLieu(const Code, Libelle: String; var Points, Discret: Integer);
    begin
      if Pos(Code, Zones) = 0 then Exit;
      // la meilleure piece de chaque emplacement, plus la meilleure piece Subtle (p.125)
      if Pos(CodeDiscret, Armure.ListeBonus) > 0 then
        Discret := Max(Discret, ProtectionZone(Armure, Code))
      else
        Points := Max(Points, ProtectionZone(Armure, Code));
      if Lieux <> '' then Lieux := Lieux + ', ';
      Lieux := Lieux + Libelle;
    end;

  begin
    NbArme := 0; NbArmure := 0; NbDivers := 0; Enc := 0; EncEnergie := 0;
    BF := Carac(Personnage, ConstCaracF) div 10;
    Tete := 0; Bras := 0; Corps := 0; Jambes := 0;
    TeteDiscret := 0; BrasDiscret := 0; CorpsDiscret := 0; JambesDiscret := 0;
    NbAugBras := 0; NbAugJambes := 0;
    for Eq in Personnage.Equipement do
      begin
        if ChercheSort(Eq.CodeEquipement).CodeSort <> '' then Continue;
        if TypeEgal(Eq.TypeEquipement, TypeEquipWe) then
          begin
            Arme := ChercheArme(Eq.CodeEquipement);
            Enc := Enc + Arme.Encombrement;
            if NbArme >= 5 then Continue;
            Y := 195.5 + NbArme * 14;
            Ecrit(33, 130, Y, Arme.Libelle);
            if Arme.CodeCompetence <> '' then
              begin
                Ecrit(134, 210, Y, ChercheCompetence(Arme.CodeCompetence).Libelle, 7);
                TotalCompetence(Personnage, Arme.CodeCompetence,
                                PdfPersonnageCompetence(Personnage, Arme.CodeCompetence, Niv).Total, 225, Y, 8);
              end;
            T := Degats(Arme.CalculDegat, BF);
            if Energisee(Personnage) then
              T := DeuxValeurs(T, Degats(Arme.CalculDegat, BF + BonusEnergie div 10));
            Centre(260, Y, T, 8);
            Ecrit(285, 320, Y, Arme.Portee, 7);
            Nombre(375, Y, Arme.Encombrement, 8);
            Ecrit(398, 566, Y, Qualites(Arme.ListeBonus, False), 7);
            Inc(NbArme);
          end
        else if TypeEgal(Eq.TypeEquipement, TypeEquipAr) then
          begin
            Armure := ChercheArmure(Eq.CodeEquipement);
            Enc := Enc + Armure.Encombrement;
            // allumee, l'armure energetique ne pese rien
            if Pos(CodeEnergie, Armure.ListeBonus) > 0 then EncEnergie := EncEnergie + Armure.Encombrement;
            Zones := ZonesArmure(Armure.Emplacement);
            Lieux := '';
            AjouteLieu(BonusTete, 'Head', Tete, TeteDiscret);
            AjouteLieu(BonusBras, 'Arms', Bras, BrasDiscret);
            AjouteLieu(BonusCorps, 'Body', Corps, CorpsDiscret);
            AjouteLieu(BonusJambes, 'Legs', Jambes, JambesDiscret);
            if NbArmure >= 4 then Continue;
            Y := 308.5 + NbArmure * 14;
            Ecrit(33, 130, Y, Armure.Libelle);
            Ecrit(134, 206, Y, Lieux, 7);
            if Armure.ProtectionZones <> '' then
              Centre(224, Y, TexteProtection(Armure), 7)
            else
              Nombre(224, Y, Armure.Protection, 8);
            Nombre(260, Y, Armure.Encombrement, 8);
            Ecrit(283, 440, Y, Qualites(Armure.ListeBonus, True), 7);
            Inc(NbArmure);
          end
        else
          begin
            Enc := Enc + PdfDiversEncombrement(Eq);
            // Void Suit : Armour 3 sur toutes les localisations (p.143), la meilleure piece compte
            if Eq.CodeEquipement = 'RULES-TRAP_VOID_SUIT' then
              begin
                Tete := Max(Tete, 3); Bras := Max(Bras, 3); Corps := Max(Corps, 3); Jambes := Max(Jambes, 3);
              end;
            // augmetique de membre : +1 Armour sur la localisation, un membre par piece (p.152)
            if Eq.CodeEquipement = 'RULES-TRAP_AUG_ARM' then
              NbAugBras := NbAugBras + Max(1, Eq.Quantite)
            else if (Eq.CodeEquipement = 'RULES-TRAP_AUG_LEG') or (Eq.CodeEquipement = 'RULES-TRAP_AUG_LOCOMOTION')
                 or (Eq.CodeEquipement = 'RULES-TRAP_AUG_TRACKS_WHEELS') then
              NbAugJambes := NbAugJambes + Max(1, Eq.Quantite);
            // PdfDiversLibelle ajoute deja " xN" quand la quantite depasse 1
            T := PdfDiversLibelle(Eq);
            // 8 lignes dans les deux premieres colonnes, 5 dans la troisieme
            if NbDivers < 16 then
              begin
                X := 304 + (NbDivers div 8) * 89;
                Y := 412 + (NbDivers mod 8) * 15.4;
              end
            else
              begin
                X := 482;
                Y := 412 + (NbDivers - 16) * 15.4;
              end;
            if NbDivers < 21 then Ecrit(X, X + 82, Y, T, 7);
            Inc(NbDivers);
          end;
      end;
    // armure par localisation (tete, bras gauche, bras droit, jambe gauche, jambe droite, corps)
    Nombre(551, 292, Tete + TeteDiscret);
    Nombre(551, 307, Bras + BrasDiscret + Min(NbAugBras, 1));
    Nombre(551, 321, Bras + BrasDiscret + Min(Max(NbAugBras - 1, 0), 1));
    Nombre(551, 335, Jambes + JambesDiscret + Min(NbAugJambes, 1));
    Nombre(551, 349, Jambes + JambesDiscret + Min(Max(NbAugJambes - 1, 0), 1));
    Nombre(551, 363, Corps + CorpsDiscret);
    Charge := BF + Carac(Personnage, ConstCaracE) div 10;
    if Energisee(Personnage) then
      begin
        Centre(505, 532, DeuxValeurs(IntToStr(Enc), IntToStr(Enc - EncEnergie)), 8);
        Centre(544, 532, DeuxValeurs(IntToStr(Charge), IntToStr(Charge + BonusEnergie div 10)), 8);
      end
    else
      begin
        Nombre(505, 532, Enc, 11);
        Nombre(544, 532, Charge, 11);
      end;
  end;

// « Difficulty: Routine (+20). Overt. Telekinesis. texte... Cognomens: ... » -> difficulte et effet
procedure CoupeExplication(const Texte: String; out Difficulte, Effet: String);
  var
    P: Integer;
  begin
    Difficulte := '';
    Effet := Texte;
    if Pos('Difficulty: ', Effet) = 1 then
      begin
        P := Pos('. ', Effet);
        if P > 0 then
          begin
            Difficulte := Copy(Effet, 13, P - 13);
            Delete(Effet, 1, P + 1);
          end;
      end;
    P := Pos('Cognomens:', Effet);
    if P > 0 then Effet := Trim(Copy(Effet, 1, P - 1));
  end;

procedure BlocPouvoirs(const Personnage: StructurePersonnage);
  var
    Eq: StructurePersonnageEquipement;
    Sort: StructureSort;
    N, Seuil: Integer;
    Y: Single;
    Difficulte, Effet: String;
  begin
    N := 0;
    for Eq in Personnage.Equipement do
      begin
        Sort := ChercheSort(Eq.CodeEquipement);
        if (Sort.CodeSort = '') or (N >= 10) then Continue;
        Y := 596 + N * 14.07;
        CoupeExplication(Sort.Description, Difficulte, Effet);
        Ecrit(33, 128, Y, Sort.Libelle);
        Centre(145, Y, Sort.Niveau, 8);
        Ecrit(161, 207, Y, Difficulte, 6);
        Ecrit(210, 245, Y, Sort.Portee, 6);
        Ecrit(248, 288, Y, Sort.Cible, 6);
        Ecrit(291, 337, Y, Sort.Duree, 6);
        // les dernieres lignes s'arretent avant le cadre Warp Charge
        Paragraphe(340, IfThen(N < 7, 566, 488), Y - 5, 5.5, Effet, 5, 2);
        Inc(N);
      end;
    if ADuTalent(Personnage, CodePsyker) then
      begin
        Seuil := Carac(Personnage, ConstCaracFM) div 10;
        if ADuTalent(Personnage, CodeSanctionne) then Seuil := Seuil * 2;
        Nombre(543, 712, Seuil, 11);
      end;
  end;

// ---------------------------------------------------------------- point d'entree

Procedure PdfPersonnageImpmal(Personnage: StructurePersonnage);
  var
    PDFDoc: TPDFDocument;
    PdfSection: TPDFSection;
    PdfChemin, Fond1, Fond2: String;
    Img1, Img2: Integer;
    Papier: TPDFPaper;

  procedure NouvellePage(Image: Integer);
    begin
      Page := PDFDoc.Pages.AddPage;
      PdfSection.AddPage(Page);
      Page.PaperType := ptCustom;
      Page.Paper := Papier;
      Page.UnitOfMeasure := uomMillimeters;
      Page.DrawImage(0, 0, PL, PH, Image);
    end;

  begin
    Personnage := PersonnageSansMunitions(Personnage);
    Fond1 := CheminImagePdf(GetCurrentDir + '\PICTURES\IMPMAL\PDF\FOND-1.jpg');
    Fond2 := CheminImagePdf(GetCurrentDir + '\PICTURES\IMPMAL\PDF\FOND-2.jpg');
    // sans la feuille officielle (PICTURES absent), on previent au lieu de sortir des valeurs sans libelles
    // tester avec CheminImage : CheminImagePdf rend une image vide quand le fichier manque
    if not (FileExists(CheminImage(GetCurrentDir + '\PICTURES\IMPMAL\PDF\FOND-1.jpg')) and
            FileExists(CheminImage(GetCurrentDir + '\PICTURES\IMPMAL\PDF\FOND-2.jpg'))) then
      begin
        ShowMessage(GetTexteLibelle('RULES-MESS_159') + LineEnding + 'PICTURES\IMPMAL\PDF\' + LineEnding + 'FOND-1.jpg, FOND-2.jpg');
        Exit;
      end;
    PdfChemin := GetCurrentDir + ConstCheminPersonnage + Personnage.NomPersonnage + '\' + Personnage.NomPersonnage + ' ' +
                 FormatDateTime('yyyymmdd-hhnnss', Now) + '.PDF';
    ForceDirectories(ExtractFilePath(PdfChemin));
    if FileExists(PdfChemin) then
      if not DeleteFile(PdfChemin) then
        begin
          ShowMessage(GetTexteLibelle('RULES-MESS_038'));
          Exit;
        end;
    PDFDoc := TPDFDocument.Create(nil);
    try
      PDFDoc.Options := [poUseImageTransparency, poCompressImages, poCompressFonts, poCompressText];
      PDFDoc.StartDocument;
      PdfSection := PDFDoc.Sections.AddSection;
      PdfPolicesDeRepli;
      PdfFontBack  := PDFDoc.AddFont(PdfCheminPolice('CaslonAntique-Bold.ttf'), ConstPoliceCarlson+ConstPoliceGras);
      PdfFontValue := PDFDoc.AddFont(PdfCheminPolice('ariali.ttf'), ConstPoliceArial);
      PdfFontBold  := PDFDoc.AddFont(PdfCheminPolice('arialbd.ttf'), ConstPoliceArial+ConstPoliceGras);
      FillChar(Papier, SizeOf(Papier), 0);
      Papier.W := 612;
      Papier.H := 764;
      Img1 := PDFDoc.Images.AddFromFile(Fond1, False);
      Img2 := PDFDoc.Images.AddFromFile(Fond2, False);
      NouvellePage(Img1);
      BlocIdentite(Personnage);
      BlocCaracteristiques(Personnage);
      BlocCompetences(Personnage);
      BlocTalents(Personnage);
      // Goals : les deux ambitions saisies
      Paragraphe(35, 196, 430, 11, Personnage.AmbitionCourt, 8, 2);
      Paragraphe(35, 196, 455, 11, Personnage.AmbitionLong, 8, 2);
      NouvellePage(Img2);
      BlocCombat(Personnage);
      BlocEquipement(Personnage);
      BlocPouvoirs(Personnage);
      PDFDoc.SaveToFile(PdfChemin);
    finally
      PDFDoc.Free;
    end;
    PdfPurgeAnciens(PdfChemin);
    if not PdfSansOuverture then
      OpenDocument(PdfChemin);
  end;

initialization
  PdfPersonnageImpmalHook := @PdfPersonnageImpmal;

end.
