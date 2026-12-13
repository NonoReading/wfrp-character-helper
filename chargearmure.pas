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
    Protection:         Integer;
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

implementation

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
          Texte  := Texte + SeparateurRetourLigne + SeparateurRetourLigne + GetTexteLibelle('RULES-LAB_076') + ' : ' + IntToStr(PArmure.Protection);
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
          Texte  := Texte + '|' + GetTexteLibelle('RULES-LAB_076') + ' : ' + IntToStr(PArmure.Protection);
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
    Result := CheminImage(GetCurrentDir+StringReplace(ConstCheminImageArmure, ConstLivre, ConstRulesBook, [rfReplaceAll])+'ARMOR'+Indice+'.PNG');
  end;


initialization
  ListArmurePerso := TListArmure.Create;

end.
