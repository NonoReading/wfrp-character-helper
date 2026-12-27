unit ChargeMetier;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, ChargeConstantes, Generics.Collections, ChargeTexte, PdfUtils, FileUtil, Unitcalcul,
  ChargeRace, Dialogs, Controls;

Type
  StructureMetier	= Record
  	CodeMetier:	String;
  	Libelle:	String;
  	LibelleGroupe:	String;
        Description:	String;
        Livre:          String;
        CodeCompetence: String;
        // Dossier d'icones de niveau propre a ce metier, sous \PICTURES\. C'est le seul
        // recours dans WinMetier, qui affiche un metier sans savoir quelle ethnie le joue.
        // Vide = dossier generique NIV.
        DossierNiveau:  String;
        // Carriere dont celle-ci est la SUITE, vide dans la quasi-totalite des cas. Un ou
        // plusieurs codes de metier separes par SeparateurMulti. Ce champ ne dit PAS a lui
        // seul que le metier est inaccessible : c'est ChercheMinMetierNiveau > 1 qui le
        // dit. Les deux vont ensemble - un parent sans niveau minimum n'aurait aucun effet,
        // un niveau minimum sans parent rendrait le metier definitivement inatteignable.
        MetierParent:   String;
        // V1 : cout en EP pour entrer dans ce niveau d'une carriere magique (balise EntryCost),
        // 0 = pas de cout propre (le cout de sortie habituel s'applique).
        CoutEntree:     Integer;
        // Imperium Maledictum : avances a repartir a la creation (balises SkillAdvances sur la
        // Faction et le Role, SpecialisationAdvances sur le Role), 0 ailleurs.
        AvancesCompetence:     Integer;
        AvancesSpecialisation: Integer;
  End;

  TListMetier = specialize TList<StructureMetier>;

  // Bloc DATA_CAREER_BONUS, ajoute le 04/09/2026. Une APPARTENANCE (regiment de
  // l'Empire, ordre de chevalerie, culte) qui, sous condition d'une ethnie ET d'un
  // metier, greffe des competences et des talents supplementaires palier par palier.
  // Nations of Mankind p.6 : "All Lore Skills and Talents granted to the soldier by
  // their Regiment are treated AS IF ADDED TO THEIR CAREER".
  // Pourquoi un objet de LIVRE et pas un champ de l'ethnie ou du metier : les
  // Reiklander viennent du Rulebook, et un fanbook ne doit pas avoir a reecrire le
  // fichier du Rulebook pour leur ajouter une option. Meme raisonnement que
  // DATA_SPELL_TALENT (2.39). CONTEXT.md 2.44.
  StructureCareerBonus = Record
        CodeBonus:      String;
        Libelle:        String;
        // Metier sur lequel l'appartenance se greffe (ex. Soldier du Rulebook).
        CodeMetier:     String;
        // ETHNIE requise pour y avoir droit - ConstXmlRace ('Specie'), donc bien
        // l'ethnie et non la race. VIDE = aucune condition d'origine : c'est le cas de
        // Marienburg, que le livre dispense explicitement ("who hires anyone").
        CodeRace:       String;
        Livre:          String;
  End;

  // Un palier = "au niveau N, tu gagnes ceci". ListeCompetence et ListeTalent sont des
  // listes separees par des virgules dont chaque element garde les formes deja connues,
  // notamment A/B pour un choix entre deux (Lore (Morr or Undead)) - meme convention que
  // StructureTraitOption.ListeTalent (2.41). Un palier qui n'accorde qu'un talent laisse
  // ListeCompetence vide.
  StructureCareerBonusNiveau = Record
        CodeBonus:        String;
        CodeNiveau:       String;
        Niveau:           Integer;
        ListeCompetence:  String;
        ListeTalent:      String;
        // <TalentLearnable> : talents que l'appartenance permet d'APPRENDRE (menu d'achat,
        // non imprimes comme possedes au PDF V2). Meme forme que ListeTalent. Vide = aucun.
        ListeTalentApprenable: String;
        Livre:            String;
        // <SkillChoice Count="N" Value="V"/> - voir ConstXmlSkillChoice, ChargeConstantes.
        // NbChoixCompetence = 0 : aucun choix sur ce palier (cas normal, quasi tous les
        // paliers existants).
        NbChoixCompetence:     Integer;
        ValeurChoixCompetence: Integer;
  End;

  // StructureCareerBonusCompetenceModif (<ModifySkill>), StructureCareerBonusArmeModif
  // (<ModifyWeapon>) et StructureCareerBonusAttributModif (<ModifyCarac>, supprimee le
  // 11/09/2026) sont toutes trois passees au moteur generique - voir
  // ChargeModificateur.StructureModificateur (champ Niveau) et
  // ChargeCareerBonusModificateur.ListCareerBonusModificateur.

  // Le pendant "regle narrative" des precedents - <SpecialRule name="Nom court">
  // Texte descriptif</SpecialRule> pose dans un <LevelN>. Necessaire parce que le palier 4
  // ("Knight of the Inner Circle") de la quasi-totalite des Ordres de Chevalerie n'est PAS
  // un bonus chiffre (Trait automatique conditionnel, relance de des, Blessures Critiques
  // supplementaires, arme qui devient magique, ignorer une Qualite, immunite...) - le
  // Reiksguard (2.51 point 1) etait un cas chanceux, seul parmi les 17 a n'avoir que des
  // bonus chiffres a ce palier. Affichee sur le PDF comme un "talent virtuel" de plus dans
  // le bloc Talents (les deux gabarits) - decision Nono, CONTEXT.md 2.51, 08/09/2026.
  StructureCareerBonusSpecialRule = Record
        CodeBonus:      String;
        Niveau:         Integer;
        Libelle:        String;
        Texte:          String;
        Livre:          String;
  End;

  // Bloc DATA_CAREER_ADAPTATION : une adaptation = une carriere jouee par une ethnie.
  // Facultative = 'may choose' du livre (choix du joueur) ; sinon imposee. Standing = bonus
  // de Standing applique a tous les paliers.
  StructureCareerAdaptation = Record
        CodeAdaptation: String;
        Libelle:        String;
        CodeMetier:     String;
        CodeRace:       String;
        Facultative:    Boolean;
        Standing:       Integer;
        Livre:          String;
  End;

  // Une substitution : au palier N, Retire (vide = simple ajout) est remplace par Ajoute
  // (vide = simple retrait). Nature = ConstXmlCompetence, ConstXmlTalent ou ConstXmlTrapping.
  StructureCareerAdaptationLigne = Record
        CodeAdaptation: String;
        Niveau:         Integer;
        Nature:         String;
        Retire:         String;
        Ajoute:         String;
        Livre:          String;
  End;

  TListCareerAdaptation      = specialize TList<StructureCareerAdaptation>;
  TListCareerAdaptationLigne = specialize TList<StructureCareerAdaptationLigne>;

  TListCareerBonus       = specialize TList<StructureCareerBonus>;
  TListCareerBonusNiveau = specialize TList<StructureCareerBonusNiveau>;
  TListCareerBonusSpecialRule = specialize TList<StructureCareerBonusSpecialRule>;

var
  ListMetier:     TListMetier;
  NbMetier:       Integer;
  ListCareerBonus:        TListCareerBonus;
  NbCareerBonus:          Integer;
  ListCareerBonusNiveau:  TListCareerBonusNiveau;
  NbCareerBonusNiveau:    Integer;
  ListCareerBonusSpecialRule: TListCareerBonusSpecialRule;
  NbCareerBonusSpecialRule:   Integer;
  ListCareerAdaptation:       TListCareerAdaptation;
  NbCareerAdaptation:         Integer;
  ListCareerAdaptationLigne:  TListCareerAdaptationLigne;
  NbCareerAdaptationLigne:    Integer;

function chercheMetier(CodeMetier :String): StructureMetier;
Function CheminMetierImage(CodeMetier: String): String;
Function CoutEntreeMetier(CodeMetier: String): Integer;
Function DossierNiveauMetier(CodeMetier: String): String;
Function CheminNiveauImageMetier(CodeMetier: String; Niveau: Integer): String;
Function CheminNiveauImageMetierRace(CodeMetier: String; CodeRace: String; Niveau: Integer): String;
Function EstMetierEnfantDe(CodeMetier: String; CodeParent: String): Boolean;
function ChercheCareerBonus(CodeBonus :String): StructureCareerBonus;
function NiveauxDuCareerBonus(CodeBonus :String): TListCareerBonusNiveau;
Function AppartenancesCandidates(CodeMetier: String; CodeRace: String;
                                 DejaAcquises: String): String;
// Libelles resolus d'une liste d'appartenances (Personnage.Appartenance), joints
// par une virgule-espace pour l'affichage. Meme convention de code nu tolere que
// ChercheCareerBonus (CompareRechercheValeur, second argument). Chaine vide si
// Codes est vide ou si aucun code ne resout.
Function LibelleAppartenances(Codes: String): String;
// Adaptations de carriere (DATA_CAREER_ADAPTATION, Adapting Careers p.60-62).
// AdaptationApplicable : l'adaptation vise-t-elle cette carriere ET cette ethnie (ou la
// Nation de l'ethnie) ? CodeRace peut etre une liste separee par SeparateurMulti.
// Choix = liste (virgules) des adaptations FACULTATIVES retenues par le joueur ; une
// adaptation imposee s'applique toujours.
// AdapterElement : code que le personnage a REELLEMENT a ce palier pour cette Nature
// (ConstXmlCompetence, ConstXmlTalent ou ConstXmlTrapping). Rend Code inchange si aucune
// adaptation ne le remplace, l'Ajoute si oui, et une chaine VIDE si la ligne du livre
// retire simplement l'element.
// StandingAdaptation : total des bonus de Standing applicables a la carriere.
Function AdaptationApplicable(PAdapt: StructureCareerAdaptation; CodeMetier: String;
                              CodeRace: String; Choix: String): Boolean;
Function AdapterElement(CodeMetier: String; CodeRace: String; Choix: String;
                        Niveau: Integer; Nature: String; Code: String): String;
Function StandingAdaptation(CodeMetier: String; CodeRace: String; Choix: String): Integer;
// DemanderAdaptationsFacultatives : pour chaque adaptation FACULTATIVE de cette carriere et de
// cette ethnie, demande au joueur et rend Choix mis a jour (code ajoute si oui, retire si non).
Function DemanderAdaptationsFacultatives(CodeMetier: String; CodeRace: String; Choix: String): String;
// StatutAdapte : code de statut (ex. 'TIERS_BRASS 2') decale du Standing de l'adaptation ;
// au-dela de 5 on passe au palier superieur (Brass 6 = Silver 1).
Function StatutAdapte(Statut: String; CodeMetier: String; CodeRace: String; Choix: String): String;

implementation


function ChercheMetier(CodeMetier :String): StructureMetier;
Var
  PMetier:  StructureMetier;
  PVide:    StructureMetier;
  // Sans l'initialisation explicite, Trouve demarre a une valeur indeterminee (variable
  // locale non initialisee) : "if not trouve" pouvait tomber juste par hasard. Meme famille
  // que le Result non reinitialise des autres Cherche*, CONTEXT.md 2.17.
  Trouve:   Boolean=false;
Begin
  for PMetier in ListMetier do
    if CompareRechercheValeur(PMetier.CodeMetier, CodeMetier) then
      begin
        Result := PMetier;
        Trouve := true;
        break;
      end;
  if not trouve then
    begin
      PVide.Libelle := GetTexteLibelle('RULES-LAB_138');
      result:= PVide;
    end;
end;

function ChercheCareerBonus(CodeBonus :String): StructureCareerBonus;
Var
  PBonus:  StructureCareerBonus;
Begin
  // Default() obligatoire : sans lui le record garde le contenu du PRECEDENT appel
  // quand rien n'est trouve. Voir CONTEXT.md 2.17.
  Result := Default(StructureCareerBonus);
  for PBonus in ListCareerBonus do
    if CompareRechercheValeur(PBonus.CodeBonus, CodeBonus) then
      begin
        Result := PBonus;
        break;
      end;
end;

function NiveauxDuCareerBonus(CodeBonus :String): TListCareerBonusNiveau;
// Renvoie les paliers d'une appartenance, dans l'ordre du fichier. L'APPELANT est
// proprietaire de la liste rendue et doit la liberer - meme contrat que OptionsDuTrait
// (ChargeRace, 2.41).
Var
  PNiveau:  StructureCareerBonusNiveau;
Begin
  Result := TListCareerBonusNiveau.Create;
  for PNiveau in ListCareerBonusNiveau do
    if CompareRechercheValeur(PNiveau.CodeBonus, CodeBonus) then
      Result.Add(PNiveau);
end;

// Appartenances qu'on peut PROPOSER a un personnage qui entre dans une carriere.
// Les deux conditions du livre ne servent
// qu'ICI, a la saisie, jamais a la relecture d'une fiche (on garde ce qu'un regiment a
// donne meme apres l'avoir quitte). CONTEXT.md 2.44.
//
// CodeMetier   = la carriere dans laquelle on entre.
// CodeRace     = l'ETHNIE du personnage (Personnage.Race).
// DejaAcquises = le champ Appartenance de la fiche, pour ne pas reproposer un regiment
//                dont il est deja membre - le choix est cumulatif, jamais exclusif.
//
// Le resultat sort dans la forme attendue par WinSpecialisation : des codes separes par
// des virgules, comme la liste d'equipement. Chaine vide = aucun candidat, l'appelant
// n'ouvre alors aucune fenetre.
//
// Une entree dont le CodeRace est VIDE est ouverte a tous : c'est Marienburg, que le
// livre dispense de la condition d'origine ("who hires anyone").
Function AppartenancesCandidates(CodeMetier: String; CodeRace: String;
                                 DejaAcquises: String): String;
Var
  PBonus:   StructureCareerBonus;
  Acquis:   TStringList;
  Especes:  TStringList;
  Ind:      Integer;
  IndEsp:   Integer;
  Trouve:   Boolean;
  Eligible: Boolean;
Begin
  Result := '';
  if Trim(CodeMetier) = '' then
    Exit;

  Acquis := TStringList.Create;
  try
    if Trim(DejaAcquises) <> '' then
      DecoupeTexte([','], [], PChar(DejaAcquises), Acquis);

    for PBonus in ListCareerBonus do
      begin
        if not CompareRechercheValeur(PBonus.CodeMetier, CodeMetier) then
          continue;
        // <Specie> peut viser une ETHNIE (Averland...), une NATION (Reiksguard ->
        // l'Empire, 2.51), ou depuis ce lot (Regiments of Renown, 2.44) PLUSIEURS
        // ethnies separees par SeparateurMulti ("MIDDE-RACE_HMIDL/RULES-RACE_HUM",
        // Carroburg Great Swords recrute Middenland OU Reikland) : match si l'ethnie
        // du personnage OU la Nation de cette ethnie correspond a L'UNE des valeurs.
        if Trim(PBonus.CodeRace) <> '' then
          begin
            Eligible := false;
            Especes := TStringList.Create;
            try
              DecoupeTexte([SeparateurMulti], [], PChar(PBonus.CodeRace), Especes);
              for IndEsp := 0 to Especes.Count - 1 do
                if CompareRechercheValeur(Especes[IndEsp], CodeRace) or
                   CompareRechercheValeur(Especes[IndEsp], ChercheRace(CodeRace).Nation) then
                  begin
                    Eligible := true;
                    break;
                  end;
            finally
              Especes.Free;
            end;
            if not Eligible then
              continue;
          end;

        Trouve := false;
        // ORDRE DES ARGUMENTS : CompareRechercheValeur n'est PAS symetrique, sa
        // tolerance au code nu ne porte que sur le SECOND argument. Le code dont
        // on est sur (l'id= charge, donc prefixe) va en PREMIER, la reference a
        // resoudre (ici un element de DejaAcquises, qui peut etre nu) en SECOND.
        // Inverse, un acquis nu ne matchait aucun bonus prefixe et le bonus etait
        // repropose alors qu'il etait deja pris, en silence. CONTEXT.md 2.49.
        for Ind := 0 to Acquis.Count - 1 do
          if CompareRechercheValeur(PBonus.CodeBonus, Trim(Acquis[Ind])) then
            begin
              Trouve := true;
              break;
            end;
        if Trouve then
          continue;

        if Result = '' then
          Result := PBonus.CodeBonus
        else
          Result := Result + ',' + PBonus.CodeBonus;
      end;
  finally
    Acquis.Free;
  end;
End;

Function AdaptationApplicable(PAdapt: StructureCareerAdaptation; CodeMetier: String;
                              CodeRace: String; Choix: String): Boolean;
Var
  Especes:  TStringList;
  Retenues: TStringList;
  Ind:      Integer;
Begin
  Result := false;
  if not CompareRechercheValeur(PAdapt.CodeMetier, CodeMetier) then
    Exit;
  Especes := TStringList.Create;
  try
    DecoupeTexte([SeparateurMulti], [], PChar(PAdapt.CodeRace), Especes);
    for Ind := 0 to Especes.Count - 1 do
      if CompareRechercheValeur(Especes[Ind], CodeRace) or
         CompareRechercheValeur(Especes[Ind], ChercheRace(CodeRace).Nation) then
        begin
          Result := true;
          break;
        end;
  finally
    Especes.Free;
  end;
  if Result and PAdapt.Facultative then
    begin
      Result   := false;
      Retenues := TStringList.Create;
      try
        DecoupeTexte([','], [], PChar(Choix), Retenues);
        for Ind := 0 to Retenues.Count - 1 do
          if CompareRechercheValeur(PAdapt.CodeAdaptation, Trim(Retenues[Ind])) then
            begin
              Result := true;
              break;
            end;
      finally
        Retenues.Free;
      end;
    end;
End;

Function AdapterElement(CodeMetier: String; CodeRace: String; Choix: String;
                        Niveau: Integer; Nature: String; Code: String): String;
Var
  PAdapt: StructureCareerAdaptation;
  PLigne: StructureCareerAdaptationLigne;
Begin
  Result := Code;
  for PAdapt in ListCareerAdaptation do
    if AdaptationApplicable(PAdapt, CodeMetier, CodeRace, Choix) then
      for PLigne in ListCareerAdaptationLigne do
        if (PLigne.CodeAdaptation = PAdapt.CodeAdaptation) and (PLigne.Niveau = Niveau) and
           (PLigne.Nature = Nature) and (PLigne.Retire = Code) then
          begin
            Result := PLigne.Ajoute;
            Exit;
          end;
End;

Function DemanderAdaptationsFacultatives(CodeMetier: String; CodeRace: String; Choix: String): String;
Var
  PAdapt:   StructureCareerAdaptation;
  Retenues: TStringList;
  Ind:      Integer;
Begin
  Retenues := TStringList.Create;
  try
    DecoupeTexte([','], [], PChar(Choix), Retenues);
    for PAdapt in ListCareerAdaptation do
      if PAdapt.Facultative and
         AdaptationApplicable(PAdapt, CodeMetier, CodeRace, PAdapt.CodeAdaptation) then
        begin
          Ind := Retenues.IndexOf(PAdapt.CodeAdaptation);
          if Ind >= 0 then
            Retenues.Delete(Ind);
          if MessageDlg(PAdapt.Libelle, 'Appliquer cette adaptation facultative ?', mtConfirmation,
                        [mbYes, mbNo], 0) = mrYes then
            Retenues.Add(PAdapt.CodeAdaptation);
        end;
    Result := Retenues.CommaText;
  finally
    Retenues.Free;
  end;
End;

Function StandingAdaptation(CodeMetier: String; CodeRace: String; Choix: String): Integer;
Var
  PAdapt: StructureCareerAdaptation;
Begin
  Result := 0;
  for PAdapt in ListCareerAdaptation do
    if AdaptationApplicable(PAdapt, CodeMetier, CodeRace, Choix) then
      Result += PAdapt.Standing;
End;

Function StatutAdapte(Statut: String; CodeMetier: String; CodeRace: String; Choix: String): String;
Const
  Paliers: array[0..2] of String = ('TIERS_BRASS', 'TIERS_SILVER', 'TIERS_GOLD');
Var
  Bonus, Niveau, Palier, Ind, Sep: Integer;
Begin
  Result := Statut;
  Bonus := StandingAdaptation(CodeMetier, CodeRace, Choix);
  Sep := Pos(' ', Statut);
  if (Bonus = 0) or (Sep = 0) then
    Exit;
  Palier := -1;
  for Ind := 0 to 2 do
    if Copy(Statut, 1, Sep - 1) = Paliers[Ind] then
      Palier := Ind;
  Niveau := StrToIntDef(Copy(Statut, Sep + 1, 10), 0);
  if (Palier < 0) or (Niveau = 0) then
    Exit;
  Niveau += Bonus;
  while (Niveau > 5) and (Palier < 2) do
  begin
    Niveau -= 5;
    Inc(Palier);
  end;
  Result := Paliers[Palier] + ' ' + IntToStr(Niveau);
End;

Function LibelleAppartenances(Codes: String): String;
Var
  PBonus:  StructureCareerBonus;
  Liste:   TStringList;
  Ind:     Integer;
Begin
  Result := '';
  if Trim(Codes) = '' then
    Exit;

  Liste := TStringList.Create;
  try
    DecoupeTexte([','], [], PChar(Codes), Liste);
    for Ind := 0 to Liste.Count - 1 do
      begin
        if Trim(Liste[Ind]) = '' then
          continue;
        PBonus := ChercheCareerBonus(Trim(Liste[Ind]));
        if Result = '' then
          Result := PBonus.Libelle
        else
          Result := Result + ', ' + PBonus.Libelle;
      end;
  finally
    Liste.Free;
  end;
End;

Function CheminMetierImage(CodeMetier: String): String;
  var
    PMetier:        StructureMetier;
    ResTrans:     String;
    ResNormal:    String;
    Res:          String;
    Dossier:      String;
  begin
    for PMetier in ListMetier do
      if CompareRechercheValeur(PMetier.CodeMetier, CodeMetier) then
        Begin
          // NOM DE FICHIER = CODE COMPLET, prefixe de livre inclus. Tous les livres
          // partagent un seul dossier ; nommer les images sur le code AMPUTE (CodeValeur)
          // interdisait a deux livres d'avoir chacun leur WORK001 et forcait la numerotation
          // continue entre supplements.
          //
          Dossier   := GetCurrentDir+StringReplace(ConstCheminImageMetier, ConstLivre, PMetier.Livre, [rfReplaceAll]);
          // Repli PICTURES_DEFAULT (CONTEXT.md 2.117) : la version transparente, si elle
          // doit etre fabriquee, l'est a cote de l'image normale effectivement trouvee.
          ResNormal := CheminImage(Dossier+PMetier.CodeMetier+'.PNG');
          ResTrans  := CheminImage(Dossier+PMetier.CodeMetier+ConstTransparent+'.PNG');
          // Une image de PICTURES passe avant la transparente par defaut : la sienne est
          // alors fabriquee a cote d'elle.
          if (not FileExists(ResTrans)) or
             ((Pos('\PICTURES\', UpperCase(ResNormal)) > 0) and (Pos('\PICTURES_DEFAULT\', UpperCase(ResTrans)) > 0)
              and FileExists(ResNormal)) then
            ResTrans := ExtractFilePath(ResNormal)+PMetier.CodeMetier+ConstTransparent+'.PNG';
          if not FileExists(ResTrans) then
            if FileExists(ResNormal) then
              // V2 : fond de parchemin non detourable par la couleur du coin (16/10/2026)
              if (ValVersion <> 'WFRP2') and (ValVersion <> 'WFRP1') and (Not TestPixelZeroZero(ResNormal)) then
                RemplacerPixelParTransparent(ResNormal,ResTrans);

          if FileExists(ResTrans) then
            Res    := ResTrans
          else
            Res    := ResNormal;

          break;
        end;
    Result := Res;
  end;

// Dossier declare par un METIER, chaine vide s'il n'en declare pas.
// V1 : cout d'entree en EP d'un niveau de carriere magique, 0 si la fiche n'en declare pas.
Function CoutEntreeMetier(CodeMetier: String): Integer;
  var
    PMetier:  StructureMetier;
  begin
    Result := 0;
    for PMetier in ListMetier do
      if CompareRechercheValeur(PMetier.CodeMetier, CodeMetier) then
        begin
          Result := PMetier.CoutEntree;
          break;
        end;
  end;

Function DossierNiveauMetier(CodeMetier: String): String;
  var
    PMetier:  StructureMetier;
  begin
    Result := '';
    for PMetier in ListMetier do
      if CompareRechercheValeur(PMetier.CodeMetier, CodeMetier) then
        begin
          Result := Trim(PMetier.DossierNiveau);
          break;
        end;
  end;

// Icone de niveau vue depuis un METIER SEUL. C'est le cas de WinMetier, qui affiche un
// metier sans savoir quelle ethnie le joue - la branche "Possible species" en liste
// souvent plusieurs.
Function CheminNiveauImageMetier(CodeMetier: String; Niveau: Integer): String;
  begin
    Result := CheminNiveauDossier(DossierNiveauMetier(CodeMetier), Niveau);
  end;

// Resolution complete pour une vue qui connait A LA FOIS le metier et l'ethnie, comme la
// fiche de personnage. LE METIER L'EMPORTE, et la raison n'est pas esthetique : un metier
// ne declare un dossier que s'il vient d'un livre, et il n'existe que si ce livre est
// charge. Sa declaration prouve donc que le supplement est actif, ce que l'ethnie seule ne
// dit pas. Si le metier ne declare rien, on retombe sur l'ethnie, puis sa race, puis le
// dossier generique.
Function CheminNiveauImageMetierRace(CodeMetier: String; CodeRace: String; Niveau: Integer): String;
  var
    Dossier: String;
  begin
    Dossier := DossierNiveauMetier(CodeMetier);
    if Dossier <> '' then
      Result := CheminNiveauDossier(Dossier, Niveau)
    else
      Result := CheminNiveauImage(CodeRace, Niveau);
  end;

// Vrai si CodeMetier declare CodeParent parmi ses carrieres parentes. Le champ MetierParent
// peut en contenir plusieurs, separees par SeparateurMulti - d'ou le decoupage plutot qu'une
// simple egalite, qui ferait repondre "non" a un metier dont le parent cherche n'est pas le
// premier de la liste.
//
// Un metier sans parent - l'immense majorite - sort immediatement : cette fonction est
// appelee sur TOUS les metiers charges a chaque ouverture de la combo.
Function EstMetierEnfantDe(CodeMetier: String; CodeParent: String): Boolean;
  var
    PMetier: StructureMetier;
    Liste:   TStringList;
    Ind:     Integer;
  begin
    Result  := false;
    if (Trim(CodeMetier) = '') or (Trim(CodeParent) = '') then
      Exit;
    PMetier := ChercheMetier(CodeMetier);
    if Trim(PMetier.MetierParent) = '' then
      Exit;
    Liste := TStringList.Create;
    try
      DecoupeTexte([SeparateurMulti], [], PChar(PMetier.MetierParent), Liste);
      for Ind := 0 to Liste.Count - 1 do
        if CompareRechercheValeur(Trim(Liste[Ind]), CodeParent) then
          begin
            Result := true;
            break;
          end;
    finally
      Liste.Free;
    end;
  end;

end.
