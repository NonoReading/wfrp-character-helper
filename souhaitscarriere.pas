unit SouhaitsCarriere;

// Souhaits de nouvelle carriere (V4 / V5, A_FAIRE SOUHAITS-NOUVELLE-CARRIERE) : classe les carrieres
// selon les caracteristiques, competences et talents souhaites. Calcul seul, aucune fenetre.

{$mode ObjFPC}{$H+}
{$ModeSwitch ArrayOperators}

interface

uses
  Classes, SysUtils, ChargePersonnage;

const
  SouhaitCoefDefaut = '4,3,2,1';
  // paliers de statut proposes en filtre ; tableau type : un ['..', '..'] en direct tronque a la longueur du premier
  SouhaitPaliers: array[0..2] of String = ('TIERS_BRASS', 'TIERS_SILVER', 'TIERS_GOLD');

type
  StructureSouhaitResultat = record
    CodeMetier:  String;
    Libelle:     String;
    Score:       Integer;
    NiveauDebut: Integer;   // 2 ou plus : variante qui commence a ce niveau
    Via:         String;    // codes des carrieres meres (MetierParent), vide pour une carriere de base
    Detail:      String;    // "Libelle (niveau n) : points" separes par " ; "
  end;
  TSouhaitResultats = array of StructureSouhaitResultat;

// Coefficient du niveau 1 a 4 (au-dela : celui du niveau 4) ; Coefs vide = valeurs par defaut
function SouhaitCoef(const Coefs: String; Niveau: Integer): Integer;
// Carrieres des livres autorises, ouvertes a la race, sauf la carriere en cours, de score non nul,
// triees par score decroissant puis par libelle
function SouhaitsClasse(const Personnage: StructurePersonnage): TSouhaitResultats;
// Libelle d'un souhait, et des carrieres meres d'une variante (champ Via)
function SouhaitLibelle(const Genre, Code: String): String;
function SouhaitVia(const Via: String): String;

implementation

uses
  ChargeConstantes, UnitCalcul, ChargeCompetence, ChargeTalent, ChargeMetier, ChargeMetierNiveau,
  ChargeMetierAttribut, ChargeMetierCompetence, ChargeMetierTalent, ChargeRaceMetier, ChargeAttribut,
  ChargeTexte;

function SouhaitLibelle(const Genre, Code: String): String;
  begin
    if Genre = SouhaitAttribut then
      Result := ChercheAttribut(Code).Libelle
    else if Genre = SouhaitCompetence then
      Result := ChercheCompetence(Code).Libelle
    else
      Result := ChercheTalent(Code).Libelle;
    if Result = '' then
      Result := Code;
  end;

function SouhaitVia(const Via: String): String;
  var
    Code, Libelle: String;
  begin
    Result := '';
    for Code in Via.Split([SeparateurMulti]) do
      if Trim(Code) <> '' then
        begin
          Libelle := ChercheMetier(Trim(Code)).Libelle;
          if Libelle = '' then
            Libelle := Trim(Code);
          if Result <> '' then
            Result := Result + ', ';
          Result := Result + Libelle;
        end;
  end;

function SouhaitCoef(const Coefs: String; Niveau: Integer): Integer;
  var
    Liste: TStringList;
  begin
    Result := 0;
    if Niveau < 1 then
      Exit;
    Liste := TStringList.Create;
    try
      if Trim(Coefs) = '' then
        Liste.CommaText := SouhaitCoefDefaut
      else
        Liste.CommaText := Coefs;
      if Niveau > 4 then
        Niveau := 4;
      if Niveau <= Liste.Count then
        Result := StrToIntDef(Liste[Niveau - 1], 0);
    finally
      Liste.Free;
    end;
  end;

// Le code propose par la carriere (choix "A/B", generique "au choix" compris) couvre-t-il le souhait ?
function Couvre(const Genre, CodeCarriere, CodeSouhait: String): Boolean;
  var
    Branches: TStringList;
    Branche:  String;
    P:        Integer;
  begin
    Result := false;
    Branches := TStringList.Create;
    try
      Branches.StrictDelimiter := True;
      Branches.Delimiter       := SeparateurMulti;
      Branches.DelimitedText   := CodeCarriere;
      for Branche in Branches do
        begin
          if Genre = SouhaitTalent then
            begin
              Result := MemeTalent(Branche, CodeSouhait);
              P := Pos(ValeurGeneriqueTalent, Branche);
              if (not Result) and (P > 0) then
                Result := Pos(CodeSansLivre(Copy(Branche, 1, P - 1)) + SeparateurSpecialisationTalent,
                              CodeSansLivre(CodeSouhait)) = 1;
            end
          else
            begin
              Result := CompareRechercheValeur(Branche, CodeSouhait);
              if (not Result) and (Genre = SouhaitCompetence) and (Pos('*', Branche) > 0) then
                Result := FamilleCompetence(CodeSansLivre(Branche)) = FamilleCompetence(CodeSansLivre(CodeSouhait));
            end;
          if Result then
            Break;
        end;
    finally
      Branches.Free;
    end;
  end;

// Talent a prise unique que le personnage possede deja : le souhait ne compte plus (ni obligatoire)
function SouhaitAcquis(const Personnage: StructurePersonnage; const Souhait: StructurePersonnageSouhait): Boolean;
  var
    Maxi: Integer;
    PT:   StructurePersonnageTalent;
  begin
    Result := false;
    if Souhait.Genre <> SouhaitTalent then
      Exit;
    if not (TryStrToInt(ChercheTalent(Souhait.Code).MaxiTalent, Maxi) and (Maxi <= 1)) then
      Exit;
    for PT in Personnage.CreationTalent do
      if (not PT.Apprenable) and (PT.Valeur > 0) and MemeTalent(PT.CodeTalent, Souhait.Code) then
        Exit(true);
    for PT in Personnage.AugmentationTalent do
      if (PT.Valeur > 0) and MemeTalent(PT.CodeTalent, Souhait.Code) then
        Exit(true);
  end;

// Premier niveau de la carriere, de coefficient non nul, qui offre le souhait ; 0 = aucun
function NiveauOffert(const Personnage: StructurePersonnage; const CodeMetier: String;
                      const Souhait: StructurePersonnageSouhait): Integer;
  var
    PAttribut:   StructureMetierAttribut;
    PCompetence: StructureMetierCompetence;
    PTalent:     StructureMetierTalent;
    Meilleur:    Integer = 0;

  procedure Retient(Niveau: Integer);
    begin
      if (SouhaitCoef(Personnage.SouhaitCoefs, Niveau) > 0) and ((Meilleur = 0) or (Niveau < Meilleur)) then
        Meilleur := Niveau;
    end;

  begin
    if Souhait.Genre = SouhaitAttribut then
      begin
        for PAttribut in ListMetierAttribut do
          if CompareRechercheValeur(PAttribut.CodeMetier, CodeMetier) and
             Couvre(Souhait.Genre, PAttribut.CodeAttribut, Souhait.Code) then
            Retient(PAttribut.NiveauMetier);
      end
    else if Souhait.Genre = SouhaitCompetence then
      begin
        for PCompetence in ListMetierCompetence do
          if CompareRechercheValeur(PCompetence.CodeMetier, CodeMetier) and
             Couvre(Souhait.Genre, AdapterElement(CodeMetier, Personnage.Race, Personnage.ChoixAdaptation,
                    PCompetence.NiveauMetier, ConstXmlCompetence, PCompetence.CodeCompetence), Souhait.Code) then
            Retient(PCompetence.NiveauMetier);
      end
    else if Souhait.Genre = SouhaitTalent then
      begin
        for PTalent in ListMetierTalent do
          if CompareRechercheValeur(PTalent.CodeMetier, CodeMetier) and
             Couvre(Souhait.Genre, AdapterElement(CodeMetier, Personnage.Race, Personnage.ChoixAdaptation,
                    PTalent.NiveauMetier, ConstXmlTalent, PTalent.CodeTalent), Souhait.Code) then
            Retient(PTalent.NiveauMetier);
      end;
    Result := Meilleur;
  end;

// Meme regle que EthnieAutorise de WinPersonnage : une ligne ethnie / carriere autre que '-'
function Ouverte(const CodeRace, CodeMetier: String): Boolean;
  var
    PRaceMetier: StructureRaceMetier;
  begin
    Result := false;
    for PRaceMetier in ListRaceMetier do
      if CompareRechercheValeur(PRaceMetier.CodeRace, CodeRace) and
         CompareRechercheValeur(PRaceMetier.CodeMetier, CodeMetier) and
         (PRaceMetier.Chance <> SeparateurChance) then
        Exit(true);
  end;

// Un niveau de la carriere au moins a le palier demande (statut adapte a la race)
function RangOffert(const Personnage: StructurePersonnage; const CodeMetier: String): Boolean;
  var
    PNiveau: StructureMetierNiveau;
  begin
    if Personnage.SouhaitStatut = '' then
      Exit(true);
    Result := false;
    for PNiveau in ListMetierNiveau do
      if CompareRechercheValeur(PNiveau.CodeMetier, CodeMetier) and
         (Pos(Personnage.SouhaitStatut, StatutAdapte(PNiveau.SalaireMetier, CodeMetier, Personnage.Race,
              Personnage.ChoixAdaptation)) > 0) then
        Exit(true);
  end;

function SouhaitsClasse(const Personnage: StructurePersonnage): TSouhaitResultats;
  var
    PMetier: StructureMetier;
    Souhait:  StructurePersonnageSouhait;
    R, Tmp:   StructureSouhaitResultat;
    Vus:      TStringList;
    Niveau:   Integer;
    Points:   Integer;
    Ecartee:  Boolean;
    I, J:     Integer;
  begin
    Result := nil;
    if Length(Personnage.Souhaits) = 0 then
      Exit;
    Vus := TStringList.Create;
    try
      for PMetier in ListMetier do
        begin
          if (Vus.IndexOf(PMetier.CodeMetier) >= 0) or
             CompareRechercheValeur(PMetier.CodeMetier, Personnage.MetierEnCours.CodeMetier) or
             not (VerifieFiltre(PMetier.Livre, Personnage.LivresAcceptes) or (PMetier.Livre = ConstRulesBook)) or
             not Ouverte(Personnage.Race, PMetier.CodeMetier) or
             ((Personnage.SouhaitClasse <> '') and (PMetier.LibelleGroupe <> Personnage.SouhaitClasse)) or
             not RangOffert(Personnage, PMetier.CodeMetier) then
            Continue;
          Vus.Add(PMetier.CodeMetier);
          R.Score  := 0;
          R.Detail := '';
          Ecartee  := false;
          for Souhait in Personnage.Souhaits do
            begin
              if SouhaitAcquis(Personnage, Souhait) then
                Continue;
              Niveau := NiveauOffert(Personnage, PMetier.CodeMetier, Souhait);
              if Niveau = 0 then
                begin
                  if Souhait.Obligatoire then
                    Ecartee := true;
                  Continue;
                end;
              Points := Souhait.Poids * SouhaitCoef(Personnage.SouhaitCoefs, Niveau);
              R.Score := R.Score + Points;
              if R.Detail <> '' then
                R.Detail := R.Detail + ' ; ';
              R.Detail := R.Detail + SouhaitLibelle(Souhait.Genre, Souhait.Code) + ' (' + GetTexteLibelle('RULES-LAB_1054') +
                          ' ' + IntToStr(Niveau) + ') : ' + IntToStr(Points);
            end;
          if Ecartee or (R.Score <= 0) then
            Continue;
          R.CodeMetier  := PMetier.CodeMetier;
          R.Libelle     := PMetier.Libelle;
          R.NiveauDebut := ChercheMinMetierNiveau(PMetier.CodeMetier);
          R.Via         := PMetier.MetierParent;
          Result := Result + [R];
        end;
    finally
      Vus.Free;
    end;
    // tri par insertion : score decroissant, puis ordre alphabetique
    for I := 1 to High(Result) do
      begin
        Tmp := Result[I];
        J   := I - 1;
        while (J >= 0) and ((Result[J].Score < Tmp.Score) or
              ((Result[J].Score = Tmp.Score) and (AnsiCompareText(Result[J].Libelle, Tmp.Libelle) > 0))) do
          begin
            Result[J + 1] := Result[J];
            Dec(J);
          end;
        Result[J + 1] := Tmp;
      end;
  end;

end.
