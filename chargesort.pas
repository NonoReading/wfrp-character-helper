unit ChargeSort;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, ChargeConstantes, UnitCalcul, ChargeTalent, Dialogs, Generics.Collections;

Type
  StructureSort       = Record
	CodeSort:	  string;
        ListeTalent:	  string;
        Libelle:	  string;
        Portee:	          string;
        Cible:	          string;
        Duree:	          string;
        Description:      string;
        Niveau:	          string;
        TypeSort:         String;
        Livre:            String;
        // Cout fixe en XP (rituels de Winds of Magic) : vide = le cout vient du talent.
        XpFixe:           String;
        // Sorts WFRP2 (DATA_SPELL_V2) : ingredient et temps d'incantation, que la grille de WinSorts
        // n'a pas en colonne (ils sont ajoutes a la description, voir TWinSpells.WinCharger). Vides en V4.
        Ingredient:       String;
        TempsIncantation: String;
        // Sorts WFRP1 (DATA_SPELL_V1) : cout en points de magie (colonne MP de la feuille).
        CoutMagieV1:      String;
        // Realms of Sorcery : listes du Lore auxquelles appartient le sort ("Elemental, Mystical").
        ListesSorts:      String;
        // Tome of Salvation : culte dont le sort est la priere propre (vide = tous les pretres).
        Culte:            String;
        // Rituels de Realms of Sorcery (Lore "Rituals") : champs propres a la fiche d'un rituel.
        TypeRituel:       String;
        LangueArcanique:  String;
        MagieMin:         String;
        CoutXP:           String;
        ConditionsRituel: String;
        ConsequencesRituel: String;
end;

  // Bloc DATA_SPELL_TALENT, ajoute le 03/09/2026 : une ligne = "ce talent donne acces a
  // ce sort", portee par n'importe quel livre. Voir TalentsDuSort et CONTEXT.md 2.39.
  StructureSortTalent = Record
        CodeSort:         string;
        ListeTalent:      string;
        Livre:            String;
end;

  TListSort = specialize TList<StructureSort>;
  TListSortTalent = specialize TList<StructureSortTalent>;

Var
  ListSort:        TListSort;
  NbSort:          Integer;
  ListSortTalent:  TListSortTalent;
  NbSortTalent:    Integer;

function ChercheSort(CodeSort :String): StructureSort;
function TalentsDuSort(const PSort: StructureSort): String;
Function CheminSortImage(CodeTalent: String): String;
Function CheminSortImageDiscipline(const TypeSort: String): String;

implementation


function ChercheSort(CodeSort :String): StructureSort;
  var
    PSort:        StructureSort;
  Begin
  // Sans cette ligne, Result garde le contenu du PRECEDENT appel quand rien n'est trouve
  // (une fonction Pascal renvoyant un record ne l'initialise pas). Symptomes vus le
  // 22/08/2026 : un libelle de talent recopie d'une ligne a l'autre, une competence
  // affichee deux fois. CONTEXT.md 2.17.
    Result := Default(StructureSort);
    For PSort in ListSort do
      if CompareRechercheValeur(PSort.CodeSort, CodeSort) then
         Begin
           Result := PSort;
           break;
         end;
  end;

function TalentsDuSort(const PSort: StructureSort): String;
  // SEUL point de lecture de la relation "ce talent donne acces a ce sort". Elle a deux
  // sources depuis le 03/09/2026 : le champ <Talent> du sort, et le bloc DATA_SPELL_TALENT
  // qu'un livre quelconque peut porter. Le second est purement ADDITIF, il n'efface jamais
  // le premier.
  // Motif : les benedictions RULES-BENED_* du Rulebook sont accordees par des dieux
  // introduits par d'AUTRES livres (les six dieux de Nations of Mankind). Ecrire la
  // relation dans le sort obligeait un livre a modifier le fichier d'un autre, et
  // ChercheSort ne fusionne pas deux entrees de meme code : il prend la premiere et sort.
  // CONTEXT.md 2.39.
  var
    PSortTalent:  StructureSortTalent;
    Liste:        TStringList;
    Ligne:        TStringList;
    Code:         String;
  Begin
    Liste := TStringList.Create;
    Ligne := TStringList.Create;
    try
      DecoupeTexte([',', ' '], [], PChar(PSort.ListeTalent), Liste);
      For PSortTalent in ListSortTalent do
        if CompareRechercheValeur(PSortTalent.CodeSort, PSort.CodeSort) then
          Begin
            Ligne.Clear;
            DecoupeTexte([',', ' '], [], PChar(PSortTalent.ListeTalent), Ligne);
            For Code in Ligne do
              if Liste.IndexOf(Code) < 0 then
                Liste.Add(Code);
          end;
      Result := '';
      For Code in Liste do
        Begin
          if Result <> '' then
            Result := Result + ',';
          Result := Result + Code;
        end;
    finally
      Ligne.Free;
      Liste.Free;
    end;
  end;

Function CheminSortImage(CodeTalent: String): String;
  var
    Res:     String;
    Cod:     String;
    Dossier: String;
  begin
    if pos(ValeurGenerique, CodeTalent) = 0 then
      Cod := CodeTalent
    else
      Cod := RadicalTalent(CodeTalent);
    // Code COMPLET, prefixe de livre inclus : voir CheminMetierImage dans ChargeMetier.
    //
    // LA BOUCLE SUR ListBook A DISPARU, et elle ne servait deja plus a rien : elle etait
    // ecrite pour un chemin par livre, '\DATABASE\BOOKS\%BOOK%\PICTURE\SPELL\', mais
    // warhammersource l.829-831 ecrase ces constantes au demarrage par des chemins PLATS,
    // sans %BOOK%. Le StringReplace ne remplacait donc rien et la boucle refaisait N fois
    // exactement le meme test, N etant le nombre de livres charges.
    Dossier := GetCurrentDir+ConstCheminImageSort;
    Res     := CheminImage(Dossier+Cod+'.PNG');
    Result := res;
  end;

// IMPMAL : tous les pouvoirs ont le meme talent (RULES-T_PSYKER), l image se choisit donc par la
// discipline (TypSpell : Biomancy, Divination, Pyromancy, Telekinesis, Telepathy, Minor Power).
// Fichier : SPELL\RULES-PSY_<TYPSPELL EN MAJUSCULES, espaces -> _>.PNG (18/12/2026).
Function CheminSortImageDiscipline(const TypeSort: String): String;
  begin
    Result := CheminImage(GetCurrentDir + ConstCheminImageSort + 'RULES-PSY_'
                          + StringReplace(UpperCase(Trim(TypeSort)), ' ', '_', [rfReplaceAll]) + '.PNG');
  end;

end.

