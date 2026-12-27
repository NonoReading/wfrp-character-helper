unit ChargeMetierEquipement;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, ChargeConstantes, UnitCalcul, ChargeArme, ChargeArmure
  , Generics.Collections;

Type
  StructureMetierEquipement     = record
    CodeMetier:             String;
    NiveauMetier:	    Integer;
    Equipement:             String;
    TypeEquipement:         String;
    Livre:                  String;
    Quantite:               Integer;
    // Quantites par branche d'un choix "A/B/C", texte brut du livre aligne sur les branches
    // ("2/1/1"). Vide = pas de quantite par branche : Quantite vaut alors pour tout l'item.
    // Quand il est renseigne, Quantite reste a 1 et ne doit plus etre lu.
    QuantiteListe:          String;
  end;

  TListMetierEquipement = specialize TList<StructureMetierEquipement>;

Var
  ListMetierEquipement: TListMetierEquipement;
  NbMetierEquipement:   Integer;

function GetListeEquipement(ListeCodes: String; ListeTypes: String):String;
function GetListeEquipement(ListeCodes: String; ListeTypes: String; QuantiteListe: String; out ListeQuantites: String):String;
function QuantiteSuffixe(Quantite: Integer): String;
function QuantiteDeBranche(QuantiteListe: String; Branche: Integer): Integer;
// Une branche d'un choix peut etre un ensemble « A+B », avec une quantite par objet « 1+4 » (27/12/2026).
function EstEnsemble(const Equipement: String): Boolean;   // ensemble seul, pas un choix qui en contient
function QuantiteTexteDeBranche(QuantiteListe: String; Branche: Integer): String;
function QuantiteObjet(const Quantite: String; Indice: Integer): Integer;   // quantite de l'objet numero Indice (base 0)
function QuantiteTexteDuCode(const ListeCodes, ListeQuantites, Code, Defaut: String): String;
// Libelle avec quantite(s) : « Arc + Fleches (5) x4 »
function LibelleEquipementQuantite(const Brut, Quantite: String; out Typ: String): String;
// Quantite du code retenu dans un choix : meme rang dans ListeQuantites que dans ListeCodes (GetListeEquipement) ; Defaut sinon.
function QuantiteDuCode(const ListeCodes, ListeQuantites, Code: String; Defaut: Integer): Integer;
// Quantite d'une ligne du livre pour le code retenu : celle de sa branche dans un choix « 2/1/1 », sinon celle de la ligne.
function QuantiteRetenue(const PMetierEquipement: StructureMetierEquipement; const Code: String): Integer;
// Code sans son suffixe (Q) ; Qualite = ' (Q)' s'il l'avait, '' sinon.
function SepareQualite(const Brut: String; out Qualite: String): String;
// ListeCode (GetListeEquipement) est-elle un choix ? Une virgule dans un texte libre n'en est pas un.
function EquipementEstUnChoix(const Equipement, ListeCode: String): Boolean;
// Libelle d'un equipement de metier (arme, armure, objet, texte libre ; « A+B » = les deux libelles),
// jamais vide : a defaut de fiche, le code. Typ = type de la fiche, joint par '+' pour un ensemble.
function LibelleEquipementMetier(const Brut: String; out Typ: String): String;

implementation

uses
  ChargeTexte, ChargeTrapping;

function SepareQualite(const Brut: String; out Qualite: String): String;
  begin
    Result  := Brut;
    Qualite := '';
    if Pos(EquipementQualite, Brut) > 0 then
      begin
        Result  := Trim(StringReplace(Brut, EquipementQualite, '', [rfReplaceAll]));
        Qualite := ' ' + EquipementQualite;
      end;
  end;

function EquipementEstUnChoix(const Equipement, ListeCode: String): Boolean;
  begin
    Result := (Pos(',', ListeCode) > 0) and
              ((Pos(SeparateurMulti, Equipement) > 0) or (Pos(ValeurGenerique, Equipement) > 0)
               or EstCodeCompetenceCombat(Equipement));
  end;

function LibelleEquipementMetier(const Brut: String; out Typ: String): String;
  var
    Morceaux: TStringList;
    Ind:      Integer;
    Code, Qualite, TypUn, TypLu: String;
  begin
    Result := '';
    Typ    := '';
    if Pos(SeparateurEnsemble, Brut) > 0 then
      begin
        Morceaux := TStringList.Create;
        try
          DecoupeEquipement(Brut, SeparateurEnsemble, Morceaux);
          for Ind := 0 to Morceaux.Count - 1 do
            begin
              if Ind > 0 then
                begin
                  Result := Result + ' + ';
                  Typ    := Typ + SeparateurEnsemble;
                end;
              Result := Result + LibelleEquipementMetier(Morceaux[Ind], TypUn);
              Typ    := Typ + TypUn;
            end;
        finally
          Morceaux.Free;
        end;
        Exit;
      end;
    Code  := SepareQualite(Brut, Qualite);
    TypLu := GetTypeMetierEquipement(Code);
    if InList(TypLu, TypeEquipMetierArme) then
      begin
        Typ    := TypeEquipWe;
        Result := ChercheArme(Code).Libelle;
      end
    else if TypLu = TypeEquipAR then
      begin
        Typ    := TypeEquipAR;
        Result := ChercheArmure(Code).Libelle;
      end
    else
      begin
        Typ    := TypeEquipDI;
        if ChercheTrapping(Code).CodeTrapping <> '' then
          Result := ChercheTrapping(Code).Libelle
        // « RULES-TRAP_TRADE_TOOLS (Thief) » : le libelle du code, puis la precision
        else if (Pos(' (', Code) > 0) and (ChercheTrapping(Copy(Code, 1, Pos(' (', Code) - 1)).CodeTrapping <> '') then
          Result := ChercheTrapping(Copy(Code, 1, Pos(' (', Code) - 1)).Libelle + Copy(Code, Pos(' (', Code), MaxInt);
      end;
    if Result = '' then
      Result := Code;
    if Qualite <> '' then
      Result := Result + GetTexteLibelle('RULES-LAB_038');
  end;

function GetListeEquipement(ListeCodes: String; ListeTypes: String):String;
  var
    Ignore: String;
  begin
    Result := GetListeEquipement(ListeCodes, ListeTypes, '', Ignore);
  end;

// ListeQuantites : une quantite par code de Result, dans le meme ordre, separees par ','.
// Un code generique developpe en plusieurs armes donne la quantite de SA branche a chacune.
function GetListeEquipement(ListeCodes: String; ListeTypes: String; QuantiteListe: String; out ListeQuantites: String):String;
  var
    PArme:              StructureArme;
    PArmure:            StructureArmure;
    StringsI:           TStringList;
    StringsT:           TStringList;
    IndL:               Integer;
    Code:               String;
    Qualite:            String;
    ListeRes:           String;
    Lib:                String;
    NbCodes:            Integer;
  begin
    stringsI                := TStringList.Create;
    stringsT                := TStringList.Create;

    DecoupeEquipement(ListeCodes, SeparateurMulti, stringsI);
    DecoupeEquipement(ListeTypes, SeparateurMulti, stringsT);

    ListeRes       := '';
    ListeQuantites := '';
    For IndL := 0 to stringsI.count-1 do
      Begin
        Lib := '';
        if ListeRes <> '' then
          ListeRes := ListeRes + ',';
        if ListeQuantites <> '' then
          ListeQuantites := ListeQuantites + ',';

        Code := SepareQualite(stringsI[IndL], Qualite);

        // branche « A+B » : un seul element du choix, ses codes tels quels
        if Pos(SeparateurEnsemble, Code) > 0 then
           Lib := stringsI[IndL]

        else if InList(stringsT[IndL], TypeEquipMetierArme) then
           begin
             if (pos(ValeurGenerique, Code) > 0) or EstCodeCompetenceCombat(Code) then
               begin
                 for PArme in ListArme do
                   if ArmeDeLaFamille(Code, PArme) then
                     begin
                        if Lib <> '' then
                          Lib:= Lib + ',';
                        Lib  := Lib + PArme.CodeArme + Qualite;
                     end
               end
             else
               begin
                 PArme    := ChercheArme(Code);
                 if Lib <> '' then
                   Lib:= Lib + ',';
                 Lib  := Lib + PArme.CodeArme + Qualite;
               end;
           end

         else if stringsT[IndL] = TypeEquipAR then
           begin
             PArmure  := ChercheArmure(Code);
             Lib      := PArmure.CodeArmure + Qualite;
           end

         else if stringsT[IndL] = TypeEquipDI then
           begin
             Lib := Code + Qualite;
           end;

         ListeRes := ListeRes + Lib;

         // un code par morceau separe par ',' (vide compte pour un) : meme decompte cote quantites
         For NbCodes := 0 to Length(Lib) - Length(StringReplace(Lib, ',', '', [rfReplaceAll])) do
           begin
             if NbCodes > 0 then
               ListeQuantites := ListeQuantites + ',';
             ListeQuantites := ListeQuantites + QuantiteTexteDeBranche(QuantiteListe, IndL);
           end;
      end;
    stringsI.Free;
    stringsT.Free;

    Result := ListeRes;
  end;

function EstEnsemble(const Equipement: String): Boolean;
  begin
    Result := (Pos(SeparateurEnsemble, Equipement) > 0) and (Pos(SeparateurMulti, Equipement) = 0);
  end;

// Quantite de la branche numero Branche (base 0) d'un choix. Une liste sans SeparateurMulti est
// une quantite unique, valable pour toutes les branches ; vide ou hors limites = 1.
function QuantiteTexteDeBranche(QuantiteListe: String; Branche: Integer): String;
  var
    Morceaux: TStringList;
  begin
    Result := '1';
    if QuantiteListe = '' then
      exit;
    if Pos(SeparateurMulti, QuantiteListe) = 0 then
      Result := Trim(QuantiteListe)
    else
      begin
        Morceaux := TStringList.Create;
        try
          DecoupeTexte([SeparateurMulti], [], PChar(QuantiteListe), Morceaux);
          if (Branche >= 0) and (Branche < Morceaux.Count) then
            Result := Trim(Morceaux[Branche]);
        finally
          Morceaux.Free;
        end;
      end;
  end;

function QuantiteDeBranche(QuantiteListe: String; Branche: Integer): Integer;
  begin
    Result := StrToIntDef(QuantiteTexteDeBranche(QuantiteListe, Branche), 1);
  end;

function QuantiteObjet(const Quantite: String; Indice: Integer): Integer;
  var
    Morceaux: TStringList;
  begin
    if Pos(SeparateurEnsemble, Quantite) = 0 then
      Exit(StrToIntDef(Trim(Quantite), 1));
    Result   := 1;
    Morceaux := TStringList.Create;
    try
      DecoupeEquipement(Quantite, SeparateurEnsemble, Morceaux);
      if (Indice >= 0) and (Indice < Morceaux.Count) then
        Result := StrToIntDef(Trim(Morceaux[Indice]), 1);
    finally
      Morceaux.Free;
    end;
  end;

function LibelleEquipementQuantite(const Brut, Quantite: String; out Typ: String): String;
  var
    Morceaux: TStringList;
    Ind:      Integer;
    TypUn:    String;
  begin
    Result := '';
    Typ    := '';
    Morceaux := TStringList.Create;
    try
      DecoupeEquipement(Brut, SeparateurEnsemble, Morceaux);
      for Ind := 0 to Morceaux.Count - 1 do
        begin
          if Ind > 0 then
            begin
              Result := Result + ' + ';
              Typ    := Typ + SeparateurEnsemble;
            end;
          Result := Result + LibelleEquipementMetier(Morceaux[Ind], TypUn) + QuantiteSuffixe(QuantiteObjet(Quantite, Ind));
          Typ    := Typ + TypUn;
        end;
    finally
      Morceaux.Free;
    end;
  end;

function QuantiteTexteDuCode(const ListeCodes, ListeQuantites, Code, Defaut: String): String;
  var
    Codes, Quantites: TStringList;
    Ind:              Integer;
  begin
    Result := Defaut;
    if ListeQuantites = '' then
      exit;
    Codes     := TStringList.Create;
    Quantites := TStringList.Create;
    try
      DecoupeEquipement(ListeCodes, ',', Codes);
      DecoupeTexte([','], [], PChar(ListeQuantites), Quantites);
      Ind := Codes.IndexOf(Code);
      if (Ind >= 0) and (Ind < Quantites.Count) then
        Result := Trim(Quantites[Ind]);
    finally
      Codes.Free;
      Quantites.Free;
    end;
  end;

function QuantiteDuCode(const ListeCodes, ListeQuantites, Code: String; Defaut: Integer): Integer;
  begin
    Result := StrToIntDef(QuantiteTexteDuCode(ListeCodes, ListeQuantites, Code, IntToStr(Defaut)), Defaut);
  end;

function QuantiteRetenue(const PMetierEquipement: StructureMetierEquipement; const Code: String): Integer;
  var
    ListeCodes, ListeQuantites: String;
  begin
    Result := PMetierEquipement.Quantite;
    if PMetierEquipement.QuantiteListe = '' then
      exit;
    ListeCodes := GetListeEquipement(PMetierEquipement.Equipement, PMetierEquipement.TypeEquipement, PMetierEquipement.QuantiteListe, ListeQuantites);
    Result     := QuantiteDuCode(ListeCodes, ListeQuantites, Code, Result);
  end;

// Suffixe affiche a cote du libelle d'un equipement de metier quand le livre en donne
// plusieurs exemplaires (ex. "2 Sets of Clothing", CONTEXT.md 2.77) - meme convention que
// les prefixes (W)/(P)/(D) : marqueur non traduit, pas une phrase.
function QuantiteSuffixe(Quantite: Integer): String;
  begin
    if Quantite <> 1 then
      Result := ' x' + IntToStr(Quantite)
    else
      Result := '';
  end;

end.

