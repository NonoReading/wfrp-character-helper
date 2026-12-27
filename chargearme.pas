unit ChargeArme;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, ChargeConstantes, ChargeCompetence, ChargeTexte,
  ChargeArmeBonus, Generics.Collections, UnitCalcul;

Type
  StructureArme     = record
    CodeArme:	    String;
    CodeCompetence: String;
    Libelle:	    String;
    Mains:	    Integer;
    Prix:	    String;
    Encombrement:   Integer;
    Disponibilite:  String;
    Portee:	    String;
    // <Reload> facultatif (WFRP2 : « Half », « 2 Full »...) : texte du livre, colonne Reload du PDF V2
    Rechargement:   String;
    CalculDegat:    String;
    ListeBonus:	    String;
    Munition:	    Integer;
    // Type generique de l'arme (ex. RULES-WTYPE_SWORD, RULES-WTYPE_LANCE,
    // RULES-WTYPE_SHIELD) - CONTEXT.md 2.50 etape 3 (3d-3, Ordres de Chevalerie).
    // Orthogonal a CodeCompetence (qui classe par MANIEMENT - Base/Cavalerie/2
    // mains/...) : TypeArme classe par NATURE de l'arme (epee/lance/bouclier/...),
    // ce que les qualites (ListeBonus) ne permettent pas de deduire de facon fiable
    // (verifie le 07/09/2026 : Defensive et Undamaging se retrouvent chacun sur des
    // armes d'autres familles, et meme leur conjonction sur l'Epee d'escrime -
    // Log.txt). Facultatif : '' si l'arme n'a pas encore besoin d'etre filtree par un
    // ModifyWeapon (voir ChargeMetier). Pas de table de libelles pour l'instant -
    // usage interne au filtrage, rien a afficher tant qu'aucun ecran n'en a besoin.
    TypeArme:       String;
    Livre:          String;
    // Fabrication D'ORIGINE ("CODE val,CODE val", meme format que QualiteEquipement) : '' pour
    // la quasi-totalite des armes. Copiee automatiquement sur l'objet du personnage a
    // l'acquisition (winpersonnage.pas ButtonArmeClick, wincreation.pas). CONTEXT.md 2.29.
    Fabrication:    String;
    // <Note> facultative (IMPMAL : « Magazine 2 », « Single-use explosive »...) : texte du livre, gardee pour l export
    Note:           String;
end;

  TListArme =  Specialize TList<StructureArme>;

Var
  ListArme:      TListArme;
  // armes propres au personnage en cours : jamais dans la liste des livres (CONTEXT.md 2.116)
  ListArmePerso: TListArme;
  NbArme:        Integer;
  NbArmeUnique:  Integer;

function ChercheArme(CodeArme :String): StructureArme;
function EstCodeCompetenceCombat(const Code: String): Boolean;
function ArmeDeLaFamille(const CodeJoker: String; PArme: StructureArme): Boolean;
function TexteArme(PArme: StructureArme):String;
function TexteLigneArme(PArme: StructureArme):String;
Function CheminArmeImage(CodeCompetence: String; Indice: String): String;

implementation

function ChercheArme(CodeArme :String): StructureArme;
var
  PArme:        StructureArme;
Begin
  // Sans cette ligne, Result garde le contenu du PRECEDENT appel quand rien n'est trouve
  // (une fonction Pascal renvoyant un record ne l'initialise pas). CONTEXT.md 2.17.
  Result := Default(StructureArme);
  for PArme in ListArme do
    if CompareRechercheValeur(PArme.CodeArme, CodeArme) then
       Begin
         Result := PArme;
         break;
       end;
  if Result.CodeArme = '' then
    for PArme in ListArmePerso do
      if CompareRechercheValeur(PArme.CodeArme, CodeArme) then
        begin
          Result := PArme;
          break;
        end;
end;

// Une ligne d'equipement qui porte un code de competence de combat (RULES-COMP_MELEE__BASIC...) est
// un choix d'arme : toutes les armes de cette competence.
function EstCodeCompetenceCombat(const Code: String): Boolean;
  begin
    Result := (Pos('COMP_MELEE__', Code) > 0) or (Pos('COMP_RANGED__', Code) > 0);
  end;

// Une arme fait-elle partie du choix d'une ligne d'equipement (code de competence de combat, ou joker) ?
// Les armes ont des codes a nom (migration du 24/10/2026) : un code de competence les retrouve ;
// les jokers RULES-COMB_* / RULES-PROJ_* gardent le test par prefixe de code. Un joker n'est jamais membre.
function ArmeDeLaFamille(const CodeJoker: String; PArme: StructureArme): Boolean;
  var
    Debut: String;
  begin
    Result := False;
    if Pos(ValeurGenerique, PArme.CodeArme) > 0 then Exit;
    // code de competence de combat (RULES-COMP_MELEE__BASIC, RULES-COMP_RANGED__*) : les armes de cette
    // competence ; "__*" = toute specialisation. Une munition n'est jamais un choix d'arme.
    if EstCodeCompetenceCombat(CodeJoker) then
      begin
        if Pos(EquipementMU, PArme.CodeArme) > 0 then Exit;
        if Copy(CodeJoker, Length(CodeJoker) - 2, 3) = '__*' then
          Result := Pos(Copy(CodeJoker, 1, Length(CodeJoker) - 1), PArme.CodeCompetence) > 0
        else
          Result := Pos(CodeJoker, PArme.CodeCompetence) > 0;
        Exit;
      end;
    // joker restant (RULES-COMB_*, RULES-PROJ_*) : toute arme dont le code commence pareil
    Debut := copy(CodeJoker, 1, length(CodeJoker) - length(ValeurGenerique) + 1);
    Result := copy(PArme.CodeArme, 1, Length(Debut)) = Debut;
  end;

// Portee "(BATTR_S)X2" : le code d attribut est dans la chaine, GetAllTexteLibelle ne le voit pas.
function LibellePortee(const Portee: String): String;
  begin
    if Pos('BATTR_', Portee) > 0 then
      Result := ReplaceTexteLibelle(Portee)
    else
      Result := GetAllTexteLibelle(Portee);
  end;

function TexteArme(PArme: StructureArme):String;
  Var
    Texte:       String;
    PCompetence: StructureCompetence;
    Debut:       String;
    Ind:           Integer;
  begin
    Texte    := '';
    if Pos(ValeurGenerique,PArme.CodeArme) = 0 then
      begin
        Texte := GetTexteLibelle('RULES-LAB_118') + ' : ';
        if PArme.Mains <> 0 then
          Texte  := Texte + SeparateurRetourLigne + SeparateurRetourLigne + GetTexteLibelle('RULES-LAB_053') + ' : ' + IntToStr(PArme.Mains);
        if PArme.CalculDegat <> '' then
          Texte  := Texte + SeparateurRetourLigne + SeparateurRetourLigne + GetTexteLibelle('RULES-LAB_058') + ' : ' + ReplaceTexteLibelle(PArme.CalculDegat);
        if (PArme.CodeCompetence <> '-') and (PArme.Munition = 0) then
          begin
            PCompetence := cherchecompetence(PArme.CodeCompetence);
            Texte  := Texte + SeparateurRetourLigne + SeparateurRetourLigne + GetTexteLibelle('RULES-LAB_009') + ' : ' + PCompetence.Libelle;
          end;
        if PArme.Prix <> '' then
          Texte  := Texte + SeparateurRetourLigne + SeparateurRetourLigne + GetTexteLibelle('RULES-LAB_054') + ' : ' + TraduirePrix(PArme.Prix);
        if PArme.Disponibilite <> '' then
          Texte  := Texte + SeparateurRetourLigne + SeparateurRetourLigne + GetTexteLibelle('RULES-LAB_056') + ' : ' + GetAllTexteLibelle(PArme.Disponibilite);
        if PArme.Encombrement <> 0 then
          Texte  := Texte + SeparateurRetourLigne + SeparateurRetourLigne + GetTexteLibelle('RULES-LAB_055') + ' : ' + IntToStr(PArme.Encombrement);
        if PArme.Portee <> '' then
          Texte  := Texte + SeparateurRetourLigne + SeparateurRetourLigne + GetTexteLibelle('RULES-LAB_057') + ' : ' + LibellePortee(PArme.Portee);
        if (PArme.Munition <> 0) and (IntToStr(PArme.Munition) <> '-') then
          Texte  := Texte + SeparateurRetourLigne + SeparateurRetourLigne + GetTexteLibelle('RULES-LAB_060') + ' : ' + IntToStr(PArme.Munition);
        if PArme.ListeBonus <> '' then
          Texte  := Texte + SeparateurRetourLigne + SeparateurRetourLigne + GetTexteLibelle('RULES-LAB_034') + ' : ' + GetAllArmeBonusLibelle(PArme.ListeBonus);
      end
    else
      begin
        Texte := GetTexteLibelle('RULES-LAB_010') + ' : ';
        Debut := PArme.CodeArme;
        For Ind := 0 to NbArme-1 do
          Begin
            PArme := ListArme[Ind];
            if ArmeDeLaFamille(Debut, PArme) then
              begin
                Texte  := Texte + SeparateurRetourLigne + ' - ' + PArme.Libelle;
              end;
          end;
      end;
    Result   := Texte;
  end;

function TexteLigneArme(PArme: StructureArme):String;
  Var
    Texte:       String;
    PCompetence: StructureCompetence;
  begin
    Texte := PArme.Libelle + ' : ';
    if PArme.Mains <> 0 then
      Texte  := Texte + '|' + GetTexteLibelle('RULES-LAB_053') + ' : ' + IntToStr(PArme.Mains);
    if PArme.CalculDegat <> '' then
      Texte  := Texte + '|' + GetTexteLibelle('RULES-LAB_058') + ' : ' + ReplaceTexteLibelle(PArme.CalculDegat);
    if (PArme.CodeCompetence <> '-') and (PArme.Munition = 0) then
      begin
        PCompetence := cherchecompetence(PArme.CodeCompetence);
        Texte  := Texte + '|' + GetTexteLibelle('RULES-LAB_009') + ' : ' + PCompetence.Libelle;
      end;
    if PArme.Encombrement <> 0 then
      Texte  := Texte + '|' + GetTexteLibelle('RULES-LAB_055') + ' : ' + IntToStr(PArme.Encombrement);
    if PArme.Portee <> '' then
      Texte  := Texte + '|' + GetTexteLibelle('RULES-LAB_057') + ' : ' + LibellePortee(PArme.Portee);
    if (PArme.Munition <> 0) and (IntToStr(PArme.Munition) <> '-') then
      Texte  := Texte + '|' + GetTexteLibelle('RULES-LAB_060') + ' : ' + IntToStr(PArme.Munition);
    if PArme.ListeBonus <> '' then
      Texte  := Texte + '|' + GetTexteLibelle('RULES-LAB_034') + ' : ' + GetAllArmeBonusLibelle(PArme.ListeBonus);
    Result   := Texte;
  end;

Function CheminArmeImage(CodeCompetence: String; Indice: String): String;
  begin
    Result := CheminImageVersion('WEAPON', ExtractStringAfter(FamilleCompetence(CodeCompetence),SeparateurLivre)+Indice+'.JPG');
  end;


initialization
  ListArmePerso := TListArme.Create;

end.
