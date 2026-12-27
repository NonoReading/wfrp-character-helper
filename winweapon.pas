unit WinWeapon;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, Grids, StdCtrls,
  ExtCtrls, BCButton, ChargeArme, GlobalFonts, ChargeConstantes,
  ChargeCompetence, UnitCalcul, ChargeArmeBonus, ChargeTexte, WinFiltre,
  AncrageProportionnel, ChargeFabrication, BCLabelContour;

type

  { TWinWeapons }

  TWinWeapons = class(TForm)
    AffCode: TEdit;
    AffDegat: TEdit;
    AffDescription: TMemo;
    AffLivre: TEdit;
    AffMunition: TEdit;
    AffPortee: TEdit;
    AffMain: TEdit;
    AffCompetence: TEdit;
    AffLib: TEdit;
    AffDisponbilite: TEdit;
    AffPrix: TEdit;
    AffEncombrement: TEdit;
    ButtonFiltre: TBCButton;
    Image2: TImage;
    Image1: TImage;
    ImageWar: TImage;
    LabCode: TLabelContour;
    LabDegat: TLabelContour;
    LabBonus: TLabelContour;
    LabLivre: TLabelContour;
    LabMunition: TLabelContour;
    LabPortee: TLabelContour;
    LabDisponibilite: TLabelContour;
    LabPrix: TLabelContour;
    LabMain: TLabelContour;
    LabCompetence: TLabelContour;
    LabLib: TLabelContour;
    LabEncombrement: TLabelContour;
    LabFabIntegree: TLabelContour;
    TabBonus: TStringGrid;
    TabFabIntegree: TStringGrid;
    TabWeapon: TStringGrid;
    procedure ButtonFiltreClick({%H-}Sender: TObject);
    procedure FormCreate({%H-}Sender: TObject);
    procedure FormKeyPress({%H-}Sender: TObject; var Key: char);
    procedure FormResize({%H-}Sender: TObject);
    procedure CheckCompetenceChange({%H-}Sender: TObject);
    procedure TabBonusSelection({%H-}Sender: TObject; {%H-}aCol, aRow: Integer);
    procedure TabFabIntegreeSelection({%H-}Sender: TObject; {%H-}aCol, aRow: Integer);
    procedure TabWeaponAfterSelection({%H-}Sender: TObject; {%H-}aCol, aRow: Integer);
    procedure TabWeaponDblClick({%H-}Sender: TObject);
    procedure WinCharger();
    Procedure WinVider();
  private
    Ancrage: TAncrageProportionnel;
    // Cree en code (pas dans le .lfm) : visible seulement depuis WinPersonnage.
    CheckCompetence: TCheckBox;
    LabCompetenceFiltre: TLabel;
    LabCompetenceTitre: TLabel;
    procedure LabCompetenceTitreClick(Sender: TObject);
    function ArmeSelonCompetences(PArme: StructureArme): Boolean;
    function ArmeSelonTalentsV2(PArme: StructureArme): Boolean;
    function ArmeSelonFiltres(PArme: StructureArme): Boolean;

  public

  end;

var
  WinWeapons:     TWinWeapons;
  FiltreLivre:    String;
  FiltreMains:    String;   // filtre de la fenetre de filtre : codes entre accolades, vide = pas de filtre
  FiltreComp:     String;
  FiltreBonus:    String;
  FenFiltre:      TWinFiltre;

implementation

uses XmlExportImport;

{$R *.lfm}

{ TWinWeapons }

procedure TWinWeapons.WinCharger();
var
  PArme:        StructureArme;
  Code:         String;
  Code1:        String;
  Code2:        String;
  PCompetence:  StructureCompetence;
  IndTab:       integer;
begin
      // Appeler la procédure SetGlobalFonts au démarrage du formulaire
    MiseEnFormeDesChamp(self);
    // Tables liees lues par ligne : selection de la ligne entiere
    SelectionGrilleWarhammer(TabWeapon);
    SelectionGrilleWarhammer(TabBonus);
    SelectionGrilleWarhammer(TabFabIntegree);

    TabWeapon.RowCount      := 1;
    // on met toutes les données dans la table pour les afficher directement dans les champs
    if TabWeapon.ColCount < 2 then
      begin
        TabWeapon.ColCount      := 1;
        GridAjouteColonne(TabWeapon,GetTexteLibelle('RULES-LAB_001'));
        GridAjouteColonne(TabWeapon,GetTexteLibelle('RULES-LAB_018'),120);
        GridAjouteColonne(TabWeapon,GetTexteLibelle('RULES-LAB_009'));
        GridAjouteColonne(TabWeapon,GetTexteLibelle('RULES-LAB_002'),200);
        GridAjouteColonne(TabWeapon,GetTexteLibelle('RULES-LAB_053'),100);
        GridAjouteColonne(TabWeapon,GetTexteLibelle('RULES-LAB_054'),110);
        GridAjouteColonne(TabWeapon,GetTexteLibelle('RULES-LAB_055'),90);
        GridAjouteColonne(TabWeapon,GetTexteLibelle('RULES-LAB_056'));
        GridAjouteColonne(TabWeapon,GetTexteLibelle('RULES-LAB_057'));
        GridAjouteColonne(TabWeapon,GetTexteLibelle('RULES-LAB_058'),100);
        GridAjouteColonne(TabWeapon,GetTexteLibelle('RULES-LAB_059'));
        GridAjouteColonne(TabWeapon,GetTexteLibelle('RULES-LAB_060'));
        GridAjouteColonne(TabWeapon,GetTexteLibelle('RULES-LAB_128'),100);
        GridAjouteColonne(TabWeapon,GetTexteLibelle('RULES-LAB_001'),180);
        GridAjouteColonne(TabWeapon,GetTexteLibelle('RULES-LAB_009'),100);
        // Colonne 16, cachee : fabrication D'ORIGINE (PArme.Fabrication), lue par
        // TabWeaponAfterSelection pour remplir TabFabIntegree ci-dessous.
        GridAjouteColonne(TabWeapon,'',0);
      end;
    TabWeapon.ColWidths[0]  := 20;

        // on met toutes les données dans la table pour les afficher directement dans les champs
    TabBonus.RowCount      := 7;
    If TabBonus.ColCount < 2 then
      begin
        TabBonus.ColCount      := 1;
        TabBonus.ColWidths[0]  := 20;
        GridAjouteColonne(TabBonus,GetTexteLibelle('RULES-LAB_002'),100);
        GridAjouteColonne(TabBonus,GetTexteLibelle('RULES-LAB_072'));
        GridAjouteColonne(TabBonus,GetTexteLibelle('RULES-LAB_073'),380);
      end;

        // Fabrication D'ORIGINE (chantier "objets a fabrication integree", CONTEXT.md 2.29) :
        // meme moule que TabBonus ci-dessus, mais lit PArme.Fabrication au lieu de ListeBonus.
    TabFabIntegree.RowCount := 7;
    If TabFabIntegree.ColCount < 2 then
      begin
        TabFabIntegree.ColCount      := 1;
        TabFabIntegree.ColWidths[0]  := 20;
        GridAjouteColonne(TabFabIntegree,GetTexteLibelle('RULES-LAB_002'),100);
        // Colonne cachee (largeur 0, meme moule que TabBonus/LAB_072 ci-dessus) : le texte
        // COMPLET (long), affiche seulement dans AffDescription au clic sur la ligne. C'est
        // l'avoir mis ici, en clair, dans une colonne VISIBLE qui faisait deborder le tableau
        // de la fenetre - corrige le 23/09/2026.
        GridAjouteColonne(TabFabIntegree,GetTexteLibelle('RULES-LAB_072'));
        GridAjouteColonne(TabFabIntegree,GetTexteLibelle('RULES-LAB_073'),380);
      end;

    IndTab := 0;
    For Parme In ListArme do
      begin
        if (Pos(ValeurGenerique,PArme.CodeArme) = 0) and VerifieFiltre(PArme.Livre, FiltreLivre) and ArmeSelonCompetences(PArme) and ArmeSelonFiltres(PArme)
           and (SelectWinMunitions or (Pos(EquipementMU, PArme.CodeArme) = 0)) then
          begin
            Inc(IndTab);
            if TabWeapon.RowCount <= IndTab then
              TabWeapon.RowCount := TabWeapon.RowCount + 1;

            TabWeapon.Cells[1, IndTab]   := PArme.CodeArme;
            // Le code porte son prefixe de livre (RULES-COMB_BASE_10) : tester les cinq
            // premiers caracteres du code COMPLET donnait "RULES", donc AUCUNE arme ne
            // matchait et toutes prenaient le libelle du else. Meme moule que
            // GetTypeMetierEquipement (unitcalcul.pas l.218) : decouper d'abord.
            DecoupeCodeValeur(PArme.CodeArme);
            if copy(CodeValeur,1,5) = EquipementMU then
              TabWeapon.Cells[2, IndTab] := GetTexteLibelle('RULES-LAB_060')
            else if copy(CodeValeur,1,5) = EquipementCC then
              TabWeapon.Cells[2, IndTab] := GetTexteLibelle('RULES-LAB_061')
            else
              TabWeapon.Cells[2, IndTab] := GetTexteLibelle('RULES-LAB_062');
            TabWeapon.Cells[3, IndTab]   := PArme.CodeCompetence;
            TabWeapon.Cells[4, IndTab]   := PArme.Libelle;
            TabWeapon.Cells[5, IndTab]   := IntToStr(PArme.Mains);
            TabWeapon.Cells[6, IndTab]   := TraduirePrix(PArme.Prix);
            TabWeapon.Cells[7, IndTab]   := IntToStr(PArme.Encombrement);
            TabWeapon.Cells[8, IndTab]   := GetAllTexteLibelle(PArme.Disponibilite);
            TabWeapon.Cells[9, IndTab]   := ReplaceTexteLibelle(PArme.Portee);
            TabWeapon.Cells[10,IndTab]   := ReplaceTexteLibelle(PArme.CalculDegat);
            TabWeapon.Cells[11,IndTab]   := PArme.ListeBonus;
            TabWeapon.Cells[12,IndTab]   := IntToStr(PArme.Munition);
            TabWeapon.Cells[13,IndTab]   := GetTexteLibelle(PArme.Livre,'','',true);
            TabWeapon.Cells[14,IndTab]   := PArme.CodeArme;
            TabWeapon.Cells[16,IndTab]   := PArme.Fabrication;
            Code := PArme.CodeCompetence;
            if CountOccurrences(Code,SeparateurMulti) = 1 then
              begin
                Code1                := ExtractChaine(SeparateurMulti, Code, 1);
                PCompetence          := ChercheCompetence(Code1);
                TabWeapon.Cells[15,IndTab]   := PCompetence.Libelle;
                Code2                := ExtractChaine(SeparateurMulti, Code, 2);
                PCompetence          := ChercheCompetence(Code2);
                TabWeapon.Cells[15,IndTab]   := TabWeapon.Cells[15,IndTab]+' / '+PCompetence.Libelle;
              end
            else
              begin
                PCompetence          := ChercheCompetence(Code);
                TabWeapon.Cells[15,IndTab]   := PCompetence.Libelle;
              end;
         end
    end;
    //Sort
    TabWeapon.SortColRow(true,2);
    AdjustGridColumnsWidth(TabWeapon, self.Height, false, true);
    AdjustGridColumnsWidth(TabBonus, self.Height, false, false);
    AdjustGridColumnsWidth(TabFabIntegree, self.Height, false, false);

    if FileExists(CheminImage(GetCurrentDir+ConstCheminLogo1)) then
      LogoSurPlaque(ImageWar);

    Self.Caption              := GetTexteLibelle('RULES-LAB_063');
    Labcode.Caption           := GetTexteLibelle('RULES-LAB_001');
    LabMain.Caption           := GetTexteLibelle('RULES-LAB_053');
    LabPrix.Caption           := GetTexteLibelle('RULES-LAB_054');
    LabEncombrement.Caption   := GetTexteLibelle('RULES-LAB_055');
    LabMunition.Caption       := GetTexteLibelle('RULES-LAB_112');
    LabLib.Caption            := GetTexteLibelle('RULES-LAB_002');
    LabCompetence.Caption     := GetTexteLibelle('RULES-LAB_009');
    LabPortee.Caption         := GetTexteLibelle('RULES-LAB_057');
    LabDisponibilite.Caption  := GetTexteLibelle('RULES-LAB_056');
    LabDegat.Caption          := GetTexteLibelle('RULES-LAB_058');
    LabBonus.Caption          := GetTexteLibelle('RULES-LAB_034');
    LabLivre.Caption          := GetTexteLibelle('RULES-LAB_128');
    ButtonFiltre.Caption      := GetTexteLibelle('RULES-LAB_133');
    // Liste vide (filtre "selon mes competences" sans arme correspondante) : pas de ligne 1.
    if TabWeapon.RowCount > 1 then
      begin
        TabWeapon.Row := 1;
        // arme demandee par le double-clic de WinPersonnage : on se place dessus
        if VoirWinArme <> '' then
          for IndTab := 1 to TabWeapon.RowCount - 1 do
            if TabWeapon.Cells[1, IndTab] = VoirWinArme then
              begin
                TabWeapon.Row := IndTab;
                Break;
              end;
        TabWeaponAfterSelection(TabWeapon, 1, TabWeapon.Row);
      end;

    KeyPreview := true;
end;

procedure TWinWeapons.FormResize(Sender: TObject);
begin
    if Ancrage <> nil then
      Ancrage.Appliquer;
end;

// Groupe d'armes V2 entoure de '_' (_TWO_HANDED_), sous un seul nom : les livres ecrivent le meme
// groupe de plusieurs facons (Engineer / Engineering, Throwing / Thrown...).
function GroupeArmeV2(Groupe: String): String;
  const
    Variantes: array[0..9, 0..1] of String = (
      ('_ENGINEERING_', '_ENGINEER_'), ('_CROSSBOWS_', '_CROSSBOW_'), ('_LONG_BOW_', '_LONGBOW_'),
      ('_THROWN_', '_THROWING_'),      ('_BLOWPIPE_', '_BLOWGUN_'),   ('_EXPLOSIVES_', '_EXPLOSIVE_'),
      ('_FIREARM_', '_GUNPOWDER_'),    ('_GUNS_', '_GUNPOWDER_'),     ('_WHITE_WOLF_HAMMER_', '_WHITE_WOLF_'),
      ('_ARABYAN_ARC_', '_REFLECTIVE_'));   // seule arme du type Reflective
  var
    Ind: Integer;
  begin
    Result := '_' + UpperCase(Trim(Groupe)) + '_';
    for Ind := Low(Variantes) to High(Variantes) do
      Result := StringReplace(Result, Variantes[Ind, 0], Variantes[Ind, 1], [rfReplaceAll]);
  end;

// Case cochee en V2 : les armes ordinaires, plus celles des groupes connus du personnage
// (talents Specialist Weapon Group, passes dans SelectWinArmeCompetences).
function TWinWeapons.ArmeSelonTalentsV2(PArme: StructureArme): Boolean;
  const
    PrefixeType   = 'WTYPE2_';
    PrefixeTalent = 'T_SPECIALIST_WEAPON_GROUP__';
  var
    Codes:  TStringList;
    Groupe: String;
    Connu:  String;
    Ind:    Integer;
  begin
    Result := True;
    Ind := Pos(PrefixeType, PArme.TypeArme);
    if Ind = 0 then Exit;
    Groupe := GroupeArmeV2(Copy(PArme.TypeArme, Ind + Length(PrefixeType), MaxInt));
    if Groupe = '_ORDINARY_' then Exit;
    Codes := TStringList.Create;
    try
      DecoupeTexte([','], [], PChar(SelectWinArmeCompetences), Codes);
      for Ind := 0 to Codes.Count - 1 do
        if Pos(PrefixeTalent, Codes[Ind]) > 0 then
          begin
            Connu := GroupeArmeV2(Copy(Codes[Ind], Pos(PrefixeTalent, Codes[Ind]) + Length(PrefixeTalent), MaxInt));
            // _ANY_..., _CHOOSE_... : choix pas encore fait. Pos : un talent peut nommer deux groupes.
            if (Pos('_ANY_', Connu) <> 1) and (Pos('_CHOOSE_', Connu) <> 1) and (Pos(Groupe, Connu) > 0) then
              Exit;
          end;
    finally
      Codes.Free;
    end;
    Result := False;
  end;

// Case cochee : ne garde que les armes dont une competence (CodeCompetence, plusieurs separees par
// SeparateurMulti) figure parmi celles du personnage. Sans case ou non cochee : toutes.
function TWinWeapons.ArmeSelonCompetences(PArme: StructureArme): Boolean;
  var
    Codes:   TStringList;
    IndArme: Integer;
    IndPers: Integer;
    CodeArme: String;
  begin
    Result := True;
    if (CheckCompetence = nil) or (not CheckCompetence.Checked) then Exit;
    if ValVersion = 'WFRP2' then Exit(ArmeSelonTalentsV2(PArme));
    Result := False;
    Codes := TStringList.Create;
    try
      DecoupeTexte([','], [], PChar(SelectWinArmeCompetences), Codes);
      for IndArme := 1 to CountOccurrences(PArme.CodeCompetence, SeparateurMulti) + 1 do
        begin
          CodeArme := ExtractChaine(SeparateurMulti, PArme.CodeCompetence, IndArme);
          for IndPers := 0 to Codes.Count - 1 do
            if CompareRechercheValeur(CodeArme, Codes[IndPers]) or CompareRechercheValeur(Codes[IndPers], CodeArme) then
              begin
                Result := True;
                Exit;
              end;
        end;
    finally
      Codes.Free;
    end;
  end;

// Filtres de la fenetre de filtre : mains (OU), competence (OU, une des competences de l'arme),
// bonus (ET : l'arme a TOUS les bonus coches). Filtre vide = pas de contrainte.
function TWinWeapons.ArmeSelonFiltres(PArme: StructureArme): Boolean;
  var
    Ind: Integer;
    Ok:  Boolean;
    Bonus: TStringList;
    Voulus: TStringList;
    IndCode: Integer;
  begin
    Result := False;
    if (FiltreMains <> '') and (Pos(AjouteAccolade(IntToStr(PArme.Mains)), FiltreMains) = 0) then Exit;
    if FiltreComp <> '' then
      begin
        Ok := False;
        for Ind := 1 to CountOccurrences(PArme.CodeCompetence, SeparateurMulti) + 1 do
          if Pos(AjouteAccolade(ExtractChaine(SeparateurMulti, PArme.CodeCompetence, Ind)), FiltreComp) > 0 then
            Ok := True;
        if not Ok then Exit;
      end;
    if FiltreBonus <> '' then
      begin
        Bonus := TStringList.Create;
        Voulus := TStringList.Create;
        try
          for Ind := 1 to NbBonusArme(PArme.ListeBonus) do
            Bonus.Add(CodeBonusArme(PArme.ListeBonus, Ind));
          // filtre = [code1][code2] (AjouteAccolade) : decoupe a la main
          Voulus.Text := StringReplace(StringReplace(FiltreBonus, '][', LineEnding, [rfReplaceAll]),
                           '[', '', [rfReplaceAll]);
          Voulus.Text := StringReplace(Voulus.Text, ']', '', [rfReplaceAll]);
          // chaque ligne cochee = un bonus (ET entre lignes) ; ses codes alternatifs (un par livre,
          // separes par '|') comptent pour un seul : l'arme en a au moins un
          for Ind := 0 to Voulus.Count - 1 do
            if Voulus[Ind] <> '' then
              begin
                Ok := False;
                for IndCode := 1 to CountOccurrences(Voulus[Ind], '|') + 1 do
                  if Bonus.IndexOf(ExtractChaine('|', Voulus[Ind], IndCode)) >= 0 then
                    Ok := True;
                if not Ok then Exit;
              end;
        finally
          Voulus.Free;
          Bonus.Free;
        end;
      end;
    Result := True;
  end;

procedure TWinWeapons.CheckCompetenceChange(Sender: TObject);
  begin
    WinVider();
    WinCharger();
  end;

procedure TWinWeapons.LabCompetenceTitreClick(Sender: TObject);
  begin
    CheckCompetence.Checked := not CheckCompetence.Checked;
  end;

procedure TWinWeapons.FormCreate(Sender: TObject);
begin
    FiltreLivre := SelectWinLivre;
    SelectWinLivre := '';   // lecture unique (pas de fuite vers la fenetre suivante)
    FiltreMains := '';      // globaux : remis a zero a chaque ouverture de la fenetre
    FiltreComp  := '';
    FiltreBonus := '';
    // Case "selon mes competences" : seulement quand on vient de WinPersonnage. Elle prend la
    // droite du bouton de filtre, qui est retreci d autant.
    if SelectWinArmeCompetences <> '' then
      begin
        ButtonFiltre.Width := ButtonFiltre.Width - 180;
        CheckCompetence := TCheckBox.Create(Self);
        CheckCompetence.Name     := 'CheckCompetence';   // avant Caption ; sert aux tests --script
        CheckCompetence.Parent   := Self;
        CheckCompetence.SetBounds(ButtonFiltre.Left + ButtonFiltre.Width + 8, ButtonFiltre.Top - 12, 20, 24);
        // Titre dans un libelle a part : Windows dessine la legende d une case en noir et ignore
        // Font.Color (PIEGES_LAZARUS.md). Un clic sur le libelle bascule la case.
        CheckCompetence.Caption := '';
        LabCompetenceTitre := TLabelContour.Create(Self);
        LabCompetenceTitre.Name     := 'LabCompetenceTitre';   // avant Caption ; sert aux tests --script
        LabCompetenceTitre.Parent   := Self;
        LabCompetenceTitre.SetBounds(CheckCompetence.Left + 22, CheckCompetence.Top, 160, 18);
        LabCompetenceTitre.Font.Size := 9;
        LabCompetenceTitre.OnClick  := @LabCompetenceTitreClick;
        if ValVersion = 'WFRP2' then
          LabCompetenceTitre.Caption := GetTexteLibelle('RULES-LAB_1084')
        else
          LabCompetenceTitre.Caption := GetTexteLibelle('RULES-LAB_240');
        // Cochee par defaut, avant d'affecter OnChange (la liste n'est pas encore chargee).
        CheckCompetence.Checked  := True;
        CheckCompetence.OnChange := @CheckCompetenceChange;
        // Explication sous la case.
        LabCompetenceFiltre := TLabelContour.Create(Self);
        LabCompetenceFiltre.Parent   := Self;
        LabCompetenceFiltre.SetBounds(CheckCompetence.Left, CheckCompetence.Top + 24, 170, 56);
        LabCompetenceFiltre.AutoSize := False;
        LabCompetenceFiltre.WordWrap := True;
        LabCompetenceFiltre.Font.Size := 8;
        if ValVersion = 'WFRP2' then
          LabCompetenceFiltre.Caption := GetTexteLibelle('RULES-LAB_1085')
        else
          LabCompetenceFiltre.Caption := GetTexteLibelle('RULES-LAB_241');
      end;
    WinCharger();
    // Ancrage proportionnel, meme regle que WinRace (voir AncrageProportionnel).
    Ancrage := TAncrageProportionnel.Create(Self);
    Ancrage.Ajouter(TabWeapon, 0, 0.5);
    Ancrage.Ajouter(AffCode, 0.5, 0);
    Ancrage.Ajouter(LabCode, 0.5, 0);
    Ancrage.Ajouter(LabLib, 0.5, 0);
    Ancrage.Ajouter(AffLib, 0.5, 0.5);
    Ancrage.Ajouter(ImageWar, 0.25, 0);
    Ancrage.Ajouter(LabCompetence, 0.5, 0);
    Ancrage.Ajouter(AffCompetence, 0.5, 0.5);
    Ancrage.Ajouter(LabMain, 0.5, 0);
    Ancrage.Ajouter(AffMain, 0.5, 0);
    Ancrage.Ajouter(LabPrix, 0.5, 0);
    Ancrage.Ajouter(AffPrix, 0.5, 0);
    Ancrage.Ajouter(LabEncombrement, 0.5, 0);
    Ancrage.Ajouter(AffEncombrement, 0.5, 0);
    Ancrage.Ajouter(LabPortee, 0.5, 0);
    Ancrage.Ajouter(AffPortee, 0.5, 0);
    Ancrage.Ajouter(LabDisponibilite, 0.5, 0);
    Ancrage.Ajouter(AffDisponbilite, 0.5, 0);
    Ancrage.Ajouter(LabDegat, 0.5, 0);
    Ancrage.Ajouter(AffDegat, 0.5, 0);
    Ancrage.Ajouter(LabMunition, 0.5, 0);
    Ancrage.Ajouter(AffMunition, 0.5, 0);
    Ancrage.Ajouter(TabBonus, 0.5, 0);
    Ancrage.Ajouter(AffDescription, 0.5, 0.5);
    Ancrage.Ajouter(LabBonus, 0.5, 0);
    Ancrage.Ajouter(TabFabIntegree, 0.5, 0);
    Ancrage.Ajouter(LabFabIntegree, 0.5, 0);
    Ancrage.Ajouter(LabLivre, 1, 0);
    Ancrage.Ajouter(AffLivre, 1, 0);
    Ancrage.Ajouter(Image2, 1, 0);
    Ancrage.Ajouter(Image1, 1, 0);
    Ancrage.Ajouter(ButtonFiltre, 0, 0.5);
    if CheckCompetence <> nil then
      begin
        Ancrage.Ajouter(CheckCompetence, 0, 0);
        Ancrage.Ajouter(LabCompetenceTitre, 0, 0);
        Ancrage.Ajouter(LabCompetenceFiltre, 0, 0);
      end;
    Ancrage.Fixer;
end;

procedure TWinWeapons.ButtonFiltreClick(Sender: TObject);
  begin
    SelectWinLivre      := FiltreLivre;
    SelectWinRace       := FiltreMains;
    SelectWinGroupe     := FiltreComp;
    SelectWinTalent     := FiltreBonus;
    ChoixWinLivre       := FiltreLivre;   // croix = mrCancel : on garde les filtres courants
    ChoixWinRace        := FiltreMains;
    ChoixWinGroupe      := FiltreComp;
    ChoixWinTalent      := FiltreBonus;
    WinFiltreAppelant   := ConstXmlArme;
    FenFiltre           := TWinFiltre.Create(Application);
    FenFiltre.Position  := poOwnerFormCenter;
    FenFiltre.ShowModal;
    SelectWinRace := '';
    SelectWinGroupe := '';
    SelectWinTalent := '';
    if (ChoixWinLivre <> FiltreLivre) or (ChoixWinRace <> FiltreMains)
       or (ChoixWinGroupe <> FiltreComp) or (ChoixWinTalent <> FiltreBonus) then
     Begin
       FiltreLivre  := ChoixWinLivre;
       FiltreMains  := ChoixWinRace;
       FiltreComp   := ChoixWinGroupe;
       FiltreBonus  := ChoixWinTalent;
       WinVider();
       WinCharger();
     end;
  end;

procedure TWinWeapons.FormKeyPress(Sender: TObject; var Key: char);
begin
  if Key = #27 then close;
end;

procedure TWinWeapons.TabBonusSelection(Sender: TObject; aCol, aRow: Integer);
begin
    AffDescription.Text := TabBonus.Cells[2, aRow];
    if AffDescription.Text = '' then
      AffDescription.Visible := false
    else
      AffDescription.Visible := true;
end;

procedure TWinWeapons.TabFabIntegreeSelection(Sender: TObject; aCol, aRow: Integer);
begin
    AffDescription.Text := TabFabIntegree.Cells[2, aRow];
    if AffDescription.Text = '' then
      AffDescription.Visible := false
    else
      AffDescription.Visible := true;
end;

procedure TWinWeapons.TabWeaponAfterSelection(Sender: TObject; aCol,
  aRow: Integer);
var
  ListeBonus:   String;
  NbBonus:      Integer;
  Ind:          Integer;
  I,J:          Integer;
  PArmeBonus:   StructureArmeBonus;
  Bonus:        String;
  CheminImage1: String;
  CheminImage2: String;
  ListeFabIntegree: String;
  NbFabIntegree:    Integer;
  Fab:              String;
  CodeFab:          String;
  NiveauFab:        String;
  PFabrication:     StructureFabrication;
begin
    // renseigner les données
    AffCode.Text             := TabWeapon.Cells[ 1,aRow];
    AffCompetence.Text       := TabWeapon.Cells[15,aRow];
    AffLib.Text              := TabWeapon.Cells[ 4,aRow];
    AffMain.Text             := TabWeapon.Cells[ 5,aRow];
    AffPrix.Text             := TabWeapon.Cells[ 6,aRow];
    AffEncombrement.Text     := TabWeapon.Cells[ 7,aRow];
    AffDisponbilite.Text     := TabWeapon.Cells[ 8,aRow];
    AffPortee.Text           := TabWeapon.Cells[ 9,aRow];
    AffDegat.Text            := TabWeapon.Cells[10,aRow];
    ListeBonus               := TabWeapon.Cells[11,aRow];
    AffMunition.Text         := TabWeapon.Cells[12,aRow];
    AffLivre.Text            := TabWeapon.Cells[13,aRow];
    ListeFabIntegree         := TabWeapon.Cells[16,aRow];

    if (ListeBonus <> '') and (ListeBonus <> '-') then
      NbBonus                := CountOccurrences(ListeBonus,',')+1
    else
      NbBonus                := 0;

    // TabBonus.RowCount est initialise a 7 (une fois, a l'ouverture de la fenetre) et
    // n'etait jamais agrandi ensuite : une arme avec 7 qualites ou plus (ex. Double Barrel
    // Pistol) faisait planter TabBonus.Cells[1, Ind+1] en ecrivant sur la ligne 7, hors
    // plage (EGridException Cell[Col=1 Row=7], leve par Nono le 07/09/2026 - sans rapport
    // avec le chantier ModifyWeapon en cours, CONTEXT.md/Log.txt). Meme reflexe que
    // TabWeapon.RowCount plus haut dans cette unite (l.124-125).
    if TabBonus.RowCount <= NbBonus then
      TabBonus.RowCount := NbBonus + 1;

    For I := 1 to TabBonus.ColCount -1 do
      for J := 1 to TabBonus.RowCount -1 do
        TabBonus.Cells[I, J] := '';

    For ind := 0 to NbBonus - 1 do
      begin
        // meme regle que le filtre : le code s'arrete au premier espace (valeur : 3, +1, 1d10...)
        Bonus := CodeBonusArme(ListeBonus, Ind+1);
        PArmeBonus := ChercheArmeBonus(Bonus);
        TabBonus.Cells[1, Ind+1] := PArmeBonus.Libelle;
        TabBonus.Cells[2, Ind+1] := TexteOuPage(PArmeBonus.Description, ConstXmlDataWeaponBonus, PArmeBonus.Livre, PArmeBonus.CodeArmeBonus);
        TabBonus.Cells[3, Ind+1] := PArmeBonus.Resume;
      end;

    // Fabrication D'ORIGINE (Durable/Fine imprimes sur l objet lui-meme, chantier "objets a
    // fabrication integree", CONTEXT.md 2.29) : meme moule que TabBonus ci-dessus, colonne 16
    // cachee de TabWeapon au lieu de la colonne 11 (ListeBonus).
    if (ListeFabIntegree <> '') and (ListeFabIntegree <> '-') then
      NbFabIntegree           := CountOccurrences(ListeFabIntegree,',')+1
    else
      NbFabIntegree           := 0;

    if TabFabIntegree.RowCount <= NbFabIntegree then
      TabFabIntegree.RowCount := NbFabIntegree + 1;

    For I := 1 to TabFabIntegree.ColCount -1 do
      for J := 1 to TabFabIntegree.RowCount -1 do
        TabFabIntegree.Cells[I, J] := '';

    For ind := 0 to NbFabIntegree - 1 do
      begin
        Fab       := Trim(ExtractChaine(',', ListeFabIntegree, Ind+1));
        CodeFab   := Trim(ExtractStringBefore(Fab, ' '));
        NiveauFab := Trim(ExtractStringAfter(Fab, ' '));
        PFabrication := ChercheFabrication(CodeFab);
        if PFabrication.Maximum = '1' then
          TabFabIntegree.Cells[1, Ind+1] := PFabrication.Libelle
        else
          TabFabIntegree.Cells[1, Ind+1] := PFabrication.Libelle + ' ' + NiveauFab;
        // Col 2 cachee : texte complet, pour AffDescription au clic (TabFabIntegreeSelection).
        // Col 3 visible : le resume court, seul a tenir dans la largeur du tableau.
        TabFabIntegree.Cells[2, Ind+1] := TexteOuPage(PFabrication.Description, ConstXmlDataCraftsmanship, PFabrication.Livre, PFabrication.CodeFabrication);
        TabFabIntegree.Cells[3, Ind+1] := PFabrication.Resume;
      end;

    AffDescription.Text := '';


    if AffMain.Text = '0' then
      begin
        LabMain.Visible:= false;
        AffMain.Visible:= false;
      end
    else
      begin
        LabMain.Visible:= true;
        AffMain.Visible:= true;
      end;

    if AffMunition.Text = '0' then
      begin
        LabMunition.Visible:= false;
        AffMunition.Visible:= false;
      end
    else
      begin
        LabMunition.Visible:= true;
        AffMunition.Visible:= true;
      end;

    if AffEncombrement.Text = '0' then
      begin
        LabEncombrement.Visible:= false;
        AffEncombrement.Visible:= false;
      end
    else
      begin
        LabEncombrement.Visible:= true;
        AffEncombrement.Visible:= true;
      end;

    if NbBonus = 0 then
      begin
        LabBonus.Visible       := false;
        TabBonus.Visible       := false;
      end
    else
      begin
        LabBonus.Visible      := true;
        TabBonus.Visible      := true;
      end;

    if NbFabIntegree = 0 then
      begin
        LabFabIntegree.Visible := false;
        TabFabIntegree.Visible := false;
      end
    else
      begin
        LabFabIntegree.Visible := true;
        TabFabIntegree.Visible := true;
      end;

    CheminImage1       := CheminArmeImage(TabWeapon.Cells[3,aRow],'2');
    CheminImage2       := CheminArmeImage(TabWeapon.Cells[3,aRow],'1');
    if FileExists(CheminImage1) then
       Image1.Picture.LoadFromFile(CheminImage1)
    else
       Image1.Picture := nil;
    if FileExists(CheminImage2) then
       Image2.Picture.LoadFromFile(CheminImage2)
    else
       Image2.Picture := nil;
    Image1.BringToFront;

    AffDescription.Visible := false;
    AdjustGridColumnsWidth(TabBonus, self.Height, false, false);
    // MaxWidth=false, MEME REGLAGE QUE TabBonus (pas true : bug corrige le 23/09/2026 - avec
    // true, le tableau reste coince a la taille minuscule de son tout premier calcul, fait par
    // WinCharger avant tout chargement de donnees, et ne regrandit plus jamais).
    AdjustGridColumnsWidth(TabFabIntegree, self.Height, false, false);

end;

Procedure TWinWeapons.WinVider();
  begin
      TabWeapon.Clear;
      TabWeapon.RowCount:= 1;
      AffDescription.Clear;
  end;


procedure TWinWeapons.TabWeaponDblClick(Sender: TObject);
begin
  if (SelectWinArme <> '') and (TabWeapon.Row >= 1) and (TabWeapon.Row < TabWeapon.RowCount) then
    begin
      ChoixWinArme := TabWeapon.Cells[1,TabWeapon.Row];
      close;
    end;
end;

end.

