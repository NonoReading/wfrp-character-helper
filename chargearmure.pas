unit ChargeArmure;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, ChargeConstantes, ChargeTexte, ChargeArmureBonus, Generics.Collections, UnitCalcul;

Type
  StructureArmure     = record
    CodeArmure:		String;
    Libelle:		String;
    TypeMateriel:       String;
    Prix:               String;
    Encombrement:       Integer;
    Disponibilite:      String;
    Emplacement:        String;
    Protection:         Integer;   // le plus haut des PA de ProtectionZones s'ils different
    // PA differents selon la zone ("4/3/3", meme ordre que Emplacement) ; '' si un seul PA vaut partout
    ProtectionZones:    String;
    ListeBonus:         String;
    Livre:              String;
    // Fabrication D'ORIGINE ("CODE val,CODE val", meme format que QualiteEquipement) : '' pour
    // la quasi-totalite des armures. Copiee automatiquement sur l'objet du personnage a
    // l'acquisition (winpersonnage.pas ButtonArmureClick, wincreation.pas). CONTEXT.md 2.29.
    Fabrication:        String;

end;

  TListArmure = specialize TList<StructureArmure>;

Var
  ListArmure:      TListArmure;
  // armures propres au personnage en cours : jamais dans la liste des livres (CONTEXT.md 2.116)
  ListArmurePerso: TListArmure;
  NbArmure:        Integer;

function ChercheArmure(CodeArmure :String): StructureArmure;
function TexteArmure(PArmure: StructureArmure):String;
Function CheminArmureImage(Indice: String): String;
function TexteLigneArmure(PArmure: StructureArmure):String;
// Zones a compter pour les PA : RULES-ARMOL_ANY (armures completes) vaut les quatre zones. L affichage
// garde Emplacement tel quel.
function ZonesArmure(const Emplacement: String): String;
// PA lus dans <ArmorPoint> : "4", ou "4/3/3" (un par zone de <Location>)
procedure LitProtection(var PArmure: StructureArmure; const Valeur: String);
// PA de l'armure sur une zone
function ProtectionZone(const PArmure: StructureArmure; const Zone: String): Integer;
// PA a afficher ou a enregistrer : "4" ou "4/3/3"
function TexteProtection(const PArmure: StructureArmure): String;
// Saisie acceptee : un entier, ou un entier par zone cochee (pas avec RULES-ARMOL_ANY)
function ProtectionValide(const Valeur, Emplacement: String): Boolean;

implementation

procedure LitProtection(var PArmure: StructureArmure; const Valeur: String);
var
  I, Points: Integer;
begin
  PArmure.ProtectionZones := '';
  PArmure.Protection      := StrToIntDef(Valeur, 0);
  if Pos('/', Valeur) = 0 then Exit;
  PArmure.ProtectionZones := Valeur;
  for I := 1 to CountOccurrences(Valeur, '/') + 1 do
    begin
      Points := StrToIntDef(ExtractChaine('/', Valeur, I), 0);
      if Points > PArmure.Protection then
        PArmure.Protection := Points;
    end;
end;

function ProtectionZone(const PArmure: StructureArmure; const Zone: String): Integer;
var
  I:     Integer;
  Zones: String;
begin
  Result := PArmure.Protection;
  if PArmure.ProtectionZones = '' then Exit;
  Zones := ZonesArmure(PArmure.Emplacement);
  for I := 1 to CountOccurrences(Zones, ',') + 1 do
    if Pos(Zone, ExtractChaine(',', Zones, I)) > 0 then
      Exit(StrToIntDef(ExtractChaine('/', PArmure.ProtectionZones, I), 0));
end;

function TexteProtection(const PArmure: StructureArmure): String;
begin
  if PArmure.ProtectionZones <> '' then
    Result := PArmure.ProtectionZones
  else
    Result := IntToStr(PArmure.Protection);
end;

function ProtectionValide(const Valeur, Emplacement: String): Boolean;
var
  I, J:  Integer;
  Point: String;
begin
  Result := False;
  if (Pos('/', Valeur) > 0) and (CountOccurrences(Valeur, '/') <> CountOccurrences(Emplacement, ',')) then Exit;
  for I := 1 to CountOccurrences(Valeur, '/') + 1 do
    begin
      Point := ExtractChaine('/', Valeur, I);
      if Point = '' then Exit;
      for J := 1 to Length(Point) do
        if not (Point[J] in ['0'..'9']) then Exit;
    end;
  Result := True;
end;

function ZonesArmure(const Emplacement: String): String;
begin
  if Pos('ARMOL_ANY', Emplacement) > 0 then
    Result := BonusTete + ',' + BonusBras + ',' + BonusCorps + ',' + BonusJambes
  else
    Result := Emplacement;
end;

function ChercheArmure(CodeArmure :String): StructureArmure;
var
  PArmure:      StructureArmure;
Begin
  // Sans cette ligne, Result garde le contenu du PRECEDENT appel quand rien n'est trouve
  // (une fonction Pascal renvoyant un record ne l'initialise pas). CONTEXT.md 2.17.
  Result := Default(StructureArmure);
  for PArmure in ListArmure do
    if CompareRechercheValeur(PArmure.CodeArmure, CodeArmure) then
       Begin
         Result := PArmure;
         break;
       end;
  if Result.CodeArmure = '' then
    for PArmure in ListArmurePerso do
      if CompareRechercheValeur(PArmure.CodeArmure, CodeArmure) then
        begin
          Result := PArmure;
          break;
        end;
end;

function TexteArmure(PArmure: StructureArmure):String;
  Var
    Texte:       String;
    Debut:       String;
  begin
    if Pos(ValeurGenerique,PArmure.CodeArmure) = 0 then
      begin
        Texte := GetTexteLibelle('RULES-LAB_118') + ' : ';
        if PArmure.TypeMateriel <> '' then
          Texte  := Texte + SeparateurRetourLigne + SeparateurRetourLigne + GetTexteLibelle('RULES-LAB_074') + ' : ' + ReplaceTexteLibelle(PArmure.TypeMateriel);
        if PArmure.Prix <> '' then
          Texte  := Texte + SeparateurRetourLigne + SeparateurRetourLigne + GetTexteLibelle('RULES-LAB_054') + ' : ' + TraduirePrix(PArmure.Prix);
        if PArmure.Encombrement <> 0 then
          Texte  := Texte + SeparateurRetourLigne + SeparateurRetourLigne + GetTexteLibelle('RULES-LAB_055') + ' : ' + IntToStr(PArmure.Encombrement);
        if PArmure.Disponibilite <> '' then
          Texte  := Texte + SeparateurRetourLigne + SeparateurRetourLigne + GetTexteLibelle('RULES-LAB_056') + ' : ' + ReplaceTexteLibelle(PArmure.Disponibilite);
        if PArmure.Emplacement <> '' then
          Texte  := Texte + SeparateurRetourLigne + SeparateurRetourLigne + GetTexteLibelle('RULES-LAB_075') + ' : ' + ReplaceTexteLibelle(PArmure.Emplacement);
        if PArmure.Protection <> 0 then
          Texte  := Texte + SeparateurRetourLigne + SeparateurRetourLigne + GetTexteLibelle('RULES-LAB_076') + ' : ' + TexteProtection(PArmure);
        if PArmure.ListeBonus <> '' then
          Texte  := Texte + SeparateurRetourLigne + SeparateurRetourLigne + GetTexteLibelle('RULES-LAB_034') + ' : ' + GetAllArmureBonusLibelle(PArmure.ListeBonus);
      end
    else
      begin
        Texte := GetTexteLibelle('RULES-LAB_010') + ' : ';
        Debut := copy(PArmure.CodeArmure,1,Length(PArmure.CodeArmure) - Length(ValeurGenerique) + 1);
          for PArmure in ListArmure do
            if (copy(PArmure.CodeArmure,1,Length(Debut)) = Debut) and (Pos(ValeurGenerique,PArmure.CodeArmure) = 0) then
              Texte  := Texte + SeparateurRetourLigne + ' - ' + PArmure.Libelle;
      end;
    Result   := Texte;
  end;

function TexteLigneArmure(PArmure: StructureArmure):String;
  Var
    Texte:       String;
  begin
    if Pos(ValeurGenerique,PArmure.CodeArmure) = 0 then
      begin
        Texte := PArmure.Libelle;
        if PArmure.Protection <> 0 then
          Texte  := Texte + '|' + GetTexteLibelle('RULES-LAB_076') + ' : ' + TexteProtection(PArmure);
        if PArmure.Encombrement <> 0 then
          Texte  := Texte + '|' + GetTexteLibelle('RULES-LAB_055') + ' : ' + IntToStr(PArmure.Encombrement);
        if PArmure.Emplacement <> '' then
          Texte  := Texte + '|' + GetTexteLibelle('RULES-LAB_075') + ' : ' + ReplaceTexteLibelle(PArmure.Emplacement);
        if PArmure.ListeBonus <> '' then
          Texte  := Texte + '|' + GetTexteLibelle('RULES-LAB_034') + ' : ' + GetAllArmureBonusLibelle(PArmure.ListeBonus);
      end;
    Result   := Texte;
  end;


Function CheminArmureImage(Indice: String): String;
  begin
    Result := CheminImageVersion('ARMOR', 'ARMOR'+Indice+'.PNG');
  end;


initialization
  ListArmurePerso := TListArmure.Create;

end.
