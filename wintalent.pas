unit WinTalent;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ComCtrls,
  Grids, StdCtrls, ExtCtrls, BCButton, ChargeTalent, ChargeConstantes,
  GlobalFonts, ChargeTexte, UnitCalcul, ChargeMetierTalent, ChargeMetier,
  WinMetier, ChargeTalentCreation, WinFiltre, AncrageProportionnel, BCLabelContour;

type

  { TWintTalent }

  TWintTalent = class(TForm)
    AffAttribut: TEdit;
    AffLivre: TEdit;
    AffMaxi: TEdit;
    AffCode: TEdit;
    AffDescription: TMemo;
    AffLib: TEdit;
    AffTest: TEdit;
    AffDecrShort: TEdit;
    ButtonFiltre: TBCButton;
    ImageWar: TImage;
    LabAttribut: TLabelContour;
    LabDescription1: TLabelContour;
    LabLivre: TLabelContour;
    LabMetierTalent: TLabelContour;
    LabMaxi: TLabelContour;
    LabCode: TLabelContour;
    LabDescription: TLabelContour;
    LabLib: TLabelContour;
    LabSpe: TLabelContour;
    LabTest: TLabelContour;
    TabMetierTalent: TStringGrid;
    TabSpe: TStringGrid;
  TabTalent: TStringGrid;
  procedure ButtonFiltreClick({%H-}Sender: TObject);
  procedure FormClose({%H-}Sender: TObject; var CloseAction: TCloseAction);
  procedure FormCreate({%H-}Sender: TObject);
  procedure FormKeyPress({%H-}Sender: TObject; var Key: char);
    procedure FormResize({%H-}Sender: TObject);
  procedure TabMetierTalentDblClick({%H-}Sender: TObject);
  procedure TabTalentDblClick({%H-}Sender: TObject);
  procedure TabTalentSelection({%H-}Sender: TObject; aCol, aRow: Integer);
  procedure WinCharger();
  Procedure WinVider();

  private
    Ancrage: TAncrageProportionnel;
    CaseTraits:      TCheckBox;        // creee a l'execution : afficher aussi les traits (decochee)
    EtiquetteTraits: TLabelContour;
    procedure CreerCaseTraits();
    procedure CaseTraitsChange({%H-}Sender: TObject);
    procedure EtiquetteTraitsClick({%H-}Sender: TObject);
  public

  end;

var
  FenMetier:    TWinMetiers;
  FiltreLivre:  String;
  FenFiltre:    TWinFiltre;

implementation

uses XmlExportImport, ChargeRace;

{$R *.lfm}

// Une entree de carriere (talent, liste "A/B/C" de choix, ou groupe de talents SpecieTrait)
// donne-t-elle ce talent ?
function EntreeDonneTalent(const Entree, CodeTalent: String): Boolean;
var
  Elements, ListOpt, ListTal: TStringList;
  I, J, K: Integer;
begin
  Result := False;
  Elements := TStringList.Create;
  try
    Elements.StrictDelimiter := True;
    Elements.Delimiter       := '/';
    Elements.DelimitedText   := Entree;
    for I := 0 to Elements.Count - 1 do
      begin
        if Elements[I] = CodeTalent then
          Exit(True);
        if ChercheTrait(Elements[I]).CodeTrait <> '' then
          begin
            ListOpt := OptionsDuTrait(Elements[I]);
            ListTal := TStringList.Create;
            try
              for J := 0 to ListOpt.Count - 1 do
                begin
                  ListTal.Clear;
                  DecoupeTexte([','], [' '], PChar(ChercheTraitOption(ListOpt[J]).ListeTalent), ListTal);
                  for K := 0 to ListTal.Count - 1 do
                    if ListTal[K] = CodeTalent then
                      Exit(True);
                end;
            finally
              ListTal.Free;
              ListOpt.Free;
            end;
          end;
      end;
  finally
    Elements.Free;
  end;
end;

{ TWintTalent }

procedure TWintTalent.FormResize(Sender: TObject);
begin
    if Ancrage <> nil then
      Ancrage.Appliquer;
end;

procedure TWintTalent.FormCreate(Sender: TObject);
begin
    FiltreLivre := SelectWinLivre;
    SelectWinLivre := '';   // lecture unique (pas de fuite vers la fenetre suivante)
    CreerCaseTraits();      // avant WinCharger : MiseEnFormeDesChamp et le chargement la lisent
    WinCharger();
    // Ancrage proportionnel, meme regle que WinRace (voir AncrageProportionnel).
    Ancrage := TAncrageProportionnel.Create(Self);
    Ancrage.Ajouter(ButtonFiltre, 0, 0.5);
    Ancrage.Ajouter(TabTalent, 0, 0.5);
    Ancrage.Ajouter(AffCode, 0.5, 0);
    Ancrage.Ajouter(LabCode, 0.5, 0);
    Ancrage.Ajouter(LabLib, 0.5, 0);
    Ancrage.Ajouter(AffLib, 0.5, 0.5);
    Ancrage.Ajouter(LabAttribut, 0.5, 0);
    Ancrage.Ajouter(AffAttribut, 0.5, 0);
    Ancrage.Ajouter(LabDescription, 0.5, 0);
    Ancrage.Ajouter(AffDescription, 0.5, 0.5);
    Ancrage.Ajouter(LabTest, 0.5, 0);
    Ancrage.Ajouter(AffTest, 0.5, 0.5);
    Ancrage.Ajouter(LabMaxi, 0.5, 0);
    Ancrage.Ajouter(AffMaxi, 0.5, 0);
    Ancrage.Ajouter(ImageWar, 0.25, 0);
    Ancrage.Ajouter(TabMetierTalent, 1, 0);
    Ancrage.Ajouter(LabMetierTalent, 1, 0);
    Ancrage.Ajouter(LabLivre, 1, 0);
    Ancrage.Ajouter(AffLivre, 1, 0);
    Ancrage.Ajouter(LabSpe, 1, 0);
    Ancrage.Ajouter(TabSpe, 1, 0);
    Ancrage.Ajouter(LabDescription1, 0.5, 0);
    Ancrage.Ajouter(AffDecrShort, 0.5, 0.5);
    Ancrage.Fixer;
end;

procedure TWintTalent.CreerCaseTraits();
  begin
    CaseTraits          := TCheckBox.Create(Self);
    CaseTraits.Name     := 'CaseTraits';      // nom pose pour que --script la retrouve
    CaseTraits.Parent   := Self;
    CaseTraits.Caption  := '';
    CaseTraits.Left     := TabTalent.Left + 3;
    CaseTraits.Top      := ButtonFiltre.Top + ButtonFiltre.Height + 8;
    CaseTraits.OnChange := @CaseTraitsChange;
    // le texte d'une case a cocher reste noir sur le fond noir : il est porte par un libelle
    EtiquetteTraits            := TLabelContour.Create(Self);
    EtiquetteTraits.Parent     := Self;
    EtiquetteTraits.Caption    := GetTexteLibelle('RULES-LAB_FILTRE_TRAITS');
    EtiquetteTraits.Font.Color := clWhite;
    EtiquetteTraits.Left       := CaseTraits.Left + 28;
    EtiquetteTraits.Top        := CaseTraits.Top;
    EtiquetteTraits.OnClick    := @EtiquetteTraitsClick;
  end;

procedure TWintTalent.CaseTraitsChange(Sender: TObject);
  begin
    WinVider();
    WinCharger();
  end;

procedure TWintTalent.EtiquetteTraitsClick(Sender: TObject);
  begin
    CaseTraits.Checked := not CaseTraits.Checked;
  end;

// Libelle affiche : un trait de creature est signale, pour le distinguer d un talent de meme nom
// (« Beni (au choix) » du Rulebook V4). Affichage seulement, le libelle stocke ne change pas.
function LibelleAvecTrait(const PTalent: StructureTalent): String;
begin
  Result := PTalent.Libelle;
  if PTalent.Trait then
    Result := Result + ' (' + LowerCase(GetTexteLibelle('RULES-LAB_TAB_TRAIT', 'Trait')) + ')';
end;

procedure TWintTalent.WinCharger();
var
  PTalent:   StructureTalent;
  Accord:    Boolean;
  IndTab:    Integer;
begin
    // Appeler la procédure SetGlobalFonts au démarrage du formulaire
    MiseEnFormeDesChamp(self);
    // Ces trois tableaux se lisent par ligne (Cells[x, aRow]) : selection de la ligne entiere
    SelectionGrilleWarhammer(TabTalent);
    SelectionGrilleWarhammer(TabMetierTalent);
    SelectionGrilleWarhammer(TabSpe);
    IndTab             := 0;

    // on met toutes les données dans la table pour les afficher directement dans les champs
    TabTalent.RowCount     := 1;
    if TabTalent.ColCount < 2 then
      begin
        TabTalent.ColCount     := 1;
        GridAjouteColonne(TabTalent, GetTexteLibelle('RULES-LAB_001'));
        GridAjouteColonne(TabTalent, GetTexteLibelle('RULES-LAB_002'), 265);
        GridAjouteColonne(TabTalent, GetTexteLibelle('RULES-LAB_008'));
        GridAjouteColonne(TabTalent, GetTexteLibelle('RULES-LAB_003'));
        GridAjouteColonne(TabTalent, GetTexteLibelle('RULES-LAB_110'));
        GridAjouteColonne(TabTalent, GetTexteLibelle('RULES-LAB_111'));
        GridAjouteColonne(TabTalent, GetTexteLibelle('RULES-LAB_128'), 100);
        GridAjouteColonne(TabTalent, GetTexteLibelle('RULES-LAB_001'), 100);
        GridAjouteColonne(TabTalent, GetTexteLibelle('RULES-LAB_002'), 100);
        GridAjouteColonne(TabTalent, GetTexteLibelle('RULES-LAB_001'), 0);
      end;
    TabTalent.ColWidths[0] := 20;

    if TabMetierTalent.ColCount < 2 then
      begin
        TabMetierTalent.ColCount        := 1;
        GridAjouteColonne(TabMetierTalent, GetTexteLibelle('RULES-LAB_001'), 0);
        GridAjouteColonne(TabMetierTalent, GetTexteLibelle('RULES-LAB_006'), 250);
        GridAjouteColonne(TabMetierTalent, GetTexteLibelle('RULES-LAB_019'), 70);
      end;
    TabMetierTalent.RowCount        := 2;
    TabMetierTalent.ColWidths[0]    := 20;

    if TabSpe.ColCount < 2 then
      begin
        TabSpe.ColCount        := 1;
        GridAjouteColonne(TabSpe, GetTexteLibelle('RULES-LAB_001'), 0);
        GridAjouteColonne(TabSpe, GetTexteLibelle('RULES-LAB_006'), 250);
      end;
    TabSpe.RowCount        := 2;
    TabSpe.ColWidths[0]    := 20;

    // Lien explicite (CONTEXT.md 2.67) prioritaire sur la deduction par radical, qui
    // gardait le prefixe de livre de SelectWinTalent au lieu de celui de la generique -
    // seul repli quand <Generique> n'est pas renseigne.
    PTalent := ChercheTalent(SelectWinTalent);
    if PTalent.CodeGenerique <> '' then
      SelectWinTalent := PTalent.CodeGenerique
    else if CodeFamilleTalent(SelectWinTalent) <> '' then
      SelectWinTalent := CodeFamilleTalent(SelectWinTalent);

    For PTalent in ListTalent do
      begin
        if (SelectWinTalent <> '') and (SelectWinTalent <> PTalent.CodeTalent) then
          Accord := false
        else
          Accord := true;
        // Case « Talents V5 » du personnage : une seule version de chaque talent concerne est proposee
        if Accord and (SelectWinV5Talents = 1) and (Copy(PTalent.CodeTalent, 1, Length(ConstCodeLivreV5Talents) + 1) = ConstCodeLivreV5Talents + '-') then
          Accord := false;
        if Accord and (SelectWinV5Talents = 2) and (CodeTalentVersionV5(PTalent.CodeTalent, True) <> PTalent.CodeTalent) then
          Accord := false;
        // Les traits sont masques sauf case cochee ; un talent demande explicitement reste affiche
        if Accord and PTalent.Trait and (SelectWinTalent = '') and not CaseTraits.Checked then
          Accord := false;
        if Accord and (PTalent.SousTalent = false) and VerifieFiltre(PTalent.Livre, FiltreLivre) then
            Begin
              Inc(IndTab);
              TabTalent.RowCount := TabTalent.RowCount + 1;
              TabTalent.Cells[ 1, IndTab] := PTalent.CodeTalent;
              TabTalent.Cells[ 2, IndTab] := LibelleAvecTrait(PTalent);
              TabTalent.Cells[ 3, IndTab] := '';  // plus d'attribut de talent : ModifyCarac fait foi
              TabTalent.Cells[ 4, IndTab] := TexteOuPage(PTalent.Description, ConstXmlDataTalent, PTalent.Livre, PTalent.CodeTalent);
              TabTalent.Cells[ 5, IndTab] := PTalent.Tests;
              TabTalent.Cells[ 6, IndTab] := ReplaceTexteLibelle(PTalent.MaxiTalent);
              TabTalent.Cells[ 7, IndTab] := GetTexteLibelle(PTalent.Livre,'','',true);
              TabTalent.Cells[ 8, IndTab] := PTalent.CodeTalent;
              TabTalent.Cells[ 9, IndTab] := PTalent.Resume;
            end;
    end;
    TabTalent.SortColRow(true,2);

    if FileExists(CheminImage(GetCurrentDir+ConstCheminLogo1)) then
     LogoSurPlaque(ImageWar);

    Self.Caption              := GetTexteLibelle('RULES-LAB_007');
    Labcode.Caption           := GetTexteLibelle('RULES-LAB_001');
    LabLib.Caption            := GetTexteLibelle('RULES-LAB_002');
    LabAttribut.Caption       := GetTexteLibelle('RULES-LAB_008');
    LabTest.caption           := GetTexteLibelle('RULES-LAB_110');
    LabDescription.caption    := GetTexteLibelle('RULES-LAB_003');
    LabMaxi.caption           := GetTexteLibelle('RULES-LAB_111');
    LabMetierTalent.caption   := GetTexteLibelle('RULES-LAB_006');
    LabLivre.caption          := GetTexteLibelle('RULES-LAB_128');
    LabSpe.caption            := GetTexteLibelle('RULES-LAB_078');
    ButtonFiltre.Caption      := GetTexteLibelle('RULES-LAB_133');

    if SelectWinTalent <> '' then
     begin
       TabTalentSelection(Self, 1,1);
       tabTalent.visible := false;
     end;

    AdjustGridColumnsWidth(TabTalent, self.Height, false, true);
    TabTalent.Row := 1;
    TabTalent.Col := 1;
    TabTalentSelection(TabTalent, 1, 1);
    KeyPreview := true;
end;

Procedure TWintTalent.WinVider();
  begin
      TabTalent.Clear;
      TabTalent.RowCount:= 1;
      AffDescription.Clear;
  end;

procedure TWintTalent.ButtonFiltreClick(Sender: TObject);
  begin
    SelectWinLivre      := FiltreLivre;
    WinFiltreAppelant   := ConstXmlTalent;
    FenFiltre           := TWinFiltre.Create(Application);
    FenFiltre.Position  := poOwnerFormCenter;
    FenFiltre.ShowModal;
    if (ChoixWinLivre <> FiltreLivre) then
     Begin
       FiltreLivre := ChoixWinLivre;
       WinVider();
       WinCharger();
     end;
  end;

procedure TWintTalent.FormKeyPress(Sender: TObject; var Key: char);
begin
  if Key = #27 then close;
end;

procedure TWintTalent.TabMetierTalentDblClick(Sender: TObject);
  begin
    if ChoixWinTypeFichier <> '' then
      begin
        SelectWinTalent := TabSpe.Cells[1, Tabspe.Row];
        close;
      end;
  end;

procedure TWintTalent.TabTalentDblClick(Sender: TObject);
begin
  if ChoixWinTypeFichier <> '' then
    begin
      if TabSpe.Visible then
        showmessage(GetTexteLibelle('RULES-MESS_034'))
      else
        begin
          SelectWinTalent := TabTalent.Cells[1, TabTalent.Row];
          close;
        end;
    end;
end;

procedure TWintTalent.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
    TabTalent.Clear;
    AffDescription.Clear;
    CloseAction := caFree;

    ModalResult := mrOk;
end;

procedure TWintTalent.TabTalentSelection(Sender: TObject; aCol, aRow: Integer);
var
  PMetierTalent:   StructureMetierTalent;
  PMetier:         StructureMetier;
  Ind:             Integer;
  IndDoublon:      Integer;
  Doublon:         Boolean;
  PTalent:         StructureTalent;
  PrefixeGenerique: String;

begin
    // liste vide (ex. talent V4 precis ouvert avec la case Talents V5 cochee) : aucune ligne a lire
    if (aRow < 1) or (aRow >= TabTalent.RowCount) then
      Exit;
    // renseigner les données
    IndTab                   := aCol;                        // bidon pour compilateur
    AffCode.Text             := TabTalent.Cells[1,aRow];
    AffLib.Text              := TabTalent.Cells[2,aRow];
    AffAttribut.Text         := TabTalent.Cells[3,aRow];
    Affdescription.Text      := DescriptionTalentOuPage(TabTalent.Cells[1,aRow], ConstCodeRaceCreationGenerique);
    AffTEst.Text             := TabTalent.Cells[5,aRow];
    AffMaxi.Text             := TabTalent.Cells[6,aRow];
    AffLivre.Text            := TabTalent.Cells[7,aRow];
    AffDecrShort.Text        := TabTalent.Cells[9,aRow];

    // cacher les spécialisations si elles ne sont pas nécessaire
    AffTest.Visible          := (AffTest.Text <> '');
    LabTest.Visible          := (AffTest.Text <> '');
    AffMaxi.Visible          := (AffMaxi.Text <> '');
    LabMaxi.Visible          := (AffMaxi.Text <> '');
    AffAttribut.Visible      := (AffAttribut.Text <> '');
    LabAttribut.Visible      := (AffAttribut.Text <> '');

    ClearStringGrid(TabMetierTalent);
    TabMetierTalent.RowCount := 2;
    Ind := 0;
    For PMetierTalent in ListMetierTalent do
      // "A/B/C" = liste de choix de la carriere : le talent y figure s'il est l'un des elements
      if EntreeDonneTalent(PMetierTalent.CodeTalent, AffCode.Text) then
        begin
          PMetier := chercheMetier(PMetierTalent.CodeMetier);
          // une liste repetee (2 choix identiques) ne doit pas doubler la ligne
          Doublon := False;
          for IndDoublon := 1 to Ind do
            if (TabMetierTalent.Cells[1, IndDoublon] = PMetier.CodeMetier)
               and (TabMetierTalent.Cells[3, IndDoublon] = IntToStr(PMetierTalent.NiveauMetier)) then
              Doublon := True;
          if Doublon then
            Continue;
          Inc(Ind);
          if Ind = TabMetierTalent.RowCount then
            TabMetierTalent.RowCount    := TabMetierTalent.RowCount + 1;
          TabMetierTalent.Cells[1, Ind] := PMetier.CodeMetier;
          TabMetierTalent.Cells[2, Ind] := PMetier.Libelle;
          TabMetierTalent.Cells[3, Ind] := IntToStr(PMetierTalent.NiveauMetier);
        end;
    AdjustGridColumnsWidth(TabMetierTalent, self.Height, false, false);
    TabMetierTalent.SortColRow(True, 2);

    ClearStringGrid(TabSpe);
    TabSpe.RowCount := 2;
    Ind := 0;
    if Pos(ValeurGenerique, AffCode.Text) > 0 then
      begin
        // Prefixe COMPLET de la generique, sans le livre et sans l'etoile : T0001_ en V4, mais
        // T_VIRTUE_OF_KNIGHTHOOD_ en V2 (le radical "avant le premier _" y vaudrait T, donc tous
        // les talents).
        PrefixeGenerique := ExtractStringBefore(CodeSansLivre(AffCode.Text), '*');
        For PTalent in ListTalent do
          // Sans le livre : une specialisation de talent peut venir d'un livre different de son
          // talent generique (meme piege que wincompetence.pas). <Generique> renseigne fait foi.
          if (PTalent.CodeTalent <> AffCode.Text) and ((PTalent.CodeGenerique = AffCode.Text) or (Pos(PrefixeGenerique, CodeSansLivre(PTalent.CodeTalent)) = 1)) then
            begin
              Inc(Ind);
              if Ind = TabSpe.RowCount then
                TabSpe.RowCount    := TabSpe.RowCount + 1;
              TabSpe.Cells[1, Ind]    := PTalent.CodeTalent;
              TabSpe.Cells[2, Ind]    := LibelleAvecTrait(PTalent);
            end;
        AdjustGridColumnsWidth(TabSpe, self.Height, false, false);
      end;
    LabSpe.Visible := (Ind > 0);
    TabSpe.Visible := (Ind > 0);
    TabSpe.SortColRow(True, 2);
  end;

end.


