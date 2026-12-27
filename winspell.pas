unit WinSpell;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, Grids,
  StdCtrls, BCButton, ChargeSort, GlobalFonts, ChargeConstantes, ChargeTalent,
  ChargeTexte, PdfUtils, WinFiltre, UnitCalcul, AncrageProportionnel, BCLabelContour;

type

  { TWinSpells }

  TWinSpells = class(TForm)
    AffEffet: TMemo;
    AffNiveau: TEdit;
    AffCode: TEdit;
    AffLivre: TEdit;
    AffType: TEdit;
    AffLib: TEdit;
    AffPortee: TEdit;
    AffCible: TEdit;
    AffDuree: TEdit;
    AffTemps: TEdit;
    AffIngredient: TEdit;
    AffListes: TEdit;
    LabListes: TLabelContour;
    AffCulte: TEdit;
    LabCulte: TLabelContour;
    // Un panneau par famille de version pour les champs qui lui sont propres (les champs communs restent
    // sur la fiche) : une version de plus = un panneau de plus. Voir A FAIRE CHAMPS-PAR-VERSION.
    PanelV1: TPanel;
    LabMagieV1: TLabelContour;
    AffMagieV1: TEdit;
    LabIngredientV1: TLabelContour;
    AffIngredientV1: TMemo;
    PanelV2: TPanel;
    PanelV4: TPanel;
    LabTemps: TLabelContour;
    LabIngredient: TLabelContour;
    ButtonFiltre: TBCButton;
    Image1: TImage;
    ImageWar: TImage;
    LabNiveau: TLabelContour;
    LabCode: TLabelContour;
    LabLivre: TLabelContour;
    LabType: TLabelContour;
    LabLib: TLabelContour;
    LabPortee: TLabelContour;
    LabCible: TLabelContour;
    LabDuree: TLabelContour;
    TabTalent: TStringGrid;
    TabSpell: TStringGrid;
    procedure ButtonFiltreClick({%H-}Sender: TObject);
    procedure FormClose({%H-}Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate({%H-}Sender: TObject);
    procedure FormKeyPress({%H-}Sender: TObject; var Key: char);
    procedure FormResize({%H-}Sender: TObject);
    procedure TabSpellDblClick({%H-}Sender: TObject);
    procedure TabSpellSelection({%H-}Sender: TObject; {%H-}aCol, aRow: Integer);
    procedure WinCharger();
    procedure WinVider();
    Function SpellFiltre(PSort: StructureSort):Boolean;
  private
    Ancrage: TAncrageProportionnel;

  public

  end;

var
  WinSpells:    TWinSpells;
  FiltreLivre:  String;
  FiltreTalent: String;
  FiltreGroupe: String;     // WFRP2 : listes de sorts (FiltreTalent y porte le Lore)
  FenFiltre:    TWinFiltre;

// Un sort cite-t-il l'un des talents du personnage (explication a l'implementation)
Function SortTalentAccessible(TalentsDuSort, TalentsDuPersonnage: String): Boolean;

implementation

uses XmlExportImport;

{$R *.lfm}

{ TWinSpells }

// Un sort est proposable si l'UN des talents qu'il cite correspond a l'UN des talents que porte
// le personnage. Le sort peut citer une FAMILLE entiere - "RULES-T0088_*" veut dire "n'importe
// quel Domaine arcanique" - alors que le personnage porte une specialisation precise, par exemple
// "RULES-T0088_FEU".
//
// Remplace, le 23/08/2026, un test qui tronquait la liste du sort a 5 caracteres des qu'elle
// contenait "_*" (ValT := copy(ValT,1,5)). Cette troncature datait d'avant les prefixes de livre,
// ou elle donnait bien "T0088" ; depuis, elle donne "RULES", present dans TOUS les codes - donc
// le test "Pos(ValT, SelectWinSort)" reussissait pour n'importe quel personnage et TOUS les sorts
// a talent generique etaient proposes a tout le monde. Symptome trouve par Nono : Kuno, pretre de
// Sigmar, se voyait offrir les sorts arcaniques en plus de ses miracles. CONTEXT.md 2.18.
//
// CompareRechercheValeur ne peut pas servir ici : VerifieRecherche compare les codes a
// l'IDENTIQUE et ne connait pas la generique "_*" (c'est ChercheTalent qui la traite a part,
// avec son repli explicite). Elle ne sait lever que le prefixe de livre.
//
// Les deux listes n'ont pas le meme separateur : le sort separe ses talents par ',' (donnees),
// ButtonSortClick construit la sienne avec des ' '. Les deux sont acceptes.
Function SortTalentAccessible(TalentsDuSort, TalentsDuPersonnage: String): Boolean;
  var
    ListeSort:  TStringList;
    ListePerso: TStringList;
    IndS:       Integer;
    IndP:       Integer;
  begin
    Result     := False;
    ListeSort  := TStringList.Create;
    ListePerso := TStringList.Create;
    try
      DecoupeTexte([',', ' '], [], PChar(TalentsDuSort), ListeSort);
      DecoupeTexte([',', ' '], [], PChar(TalentsDuPersonnage), ListePerso);
      for IndS := 0 to ListeSort.Count - 1 do
        for IndP := 0 to ListePerso.Count - 1 do
          begin
            // meme talent, au prefixe de livre pres
            if CompareRechercheValeur(ListeSort[IndS], ListePerso[IndP])
                or CompareRechercheValeur(ListePerso[IndP], ListeSort[IndS]) then
              Result := True
            // le sort ouvre toute une famille : on compare les familles
            else if Pos(ValeurGenerique, ListeSort[IndS]) > 0 then
              if RadicalTalent(ListeSort[IndS]) = RadicalTalent(ListePerso[IndP]) then
                Result := True;
          end;
    finally
      ListeSort.Free;
      ListePerso.Free;
    end;
  end;

Function TWinSpells.SpellFiltre(PSort: StructureSort):Boolean;
var
  ResLivre:    Boolean = True;
  ResTalent:   Boolean = True;
  ResListe:    Boolean = True;
  ListesDuSort: TStringList;
  Ind:         Integer;
begin
  if FiltreLivre <> '' then
    if not VerifieFiltre(PSort.Livre, FiltreLivre) then
      ResLivre := false;

  if ValVersion = 'WFRP2' then
    begin
      // V2 : le filtre "talent" est le Lore du sort, le filtre "groupe" ses listes de sorts
      if FiltreTalent <> '' then
        if not VerifieFiltre(PSort.TypeSort, FiltreTalent) then
          ResTalent := false;
      if FiltreGroupe <> '' then
        begin
          ListesDuSort := TStringList.Create;
          try
            DecoupeTexte([','], [' '], PChar(PSort.ListesSorts), ListesDuSort);
            ResListe := False;
            for Ind := 0 to ListesDuSort.Count - 1 do
              if VerifieFiltre(Trim(ListesDuSort[Ind]), FiltreGroupe) then
                ResListe := True;
          finally
            ListesDuSort.Free;
          end;
        end;
    end
  else if filtreTalent <> '' then
    // TalentsDuSort et non PSort.ListeTalent : voir CONTEXT.md 2.39.
    if not VerifieFiltre(TalentsDuSort(PSort), filtreTalent) then
      ResTalent:= false;

  Result := (ResLivre and ResTalent and ResListe);
end;

procedure TWinSpells.WinCharger();
  var
    PSort:        StructureSort;
    Nb:           Integer = 0;
    Acc:          Boolean;
  begin
      // Appeler la procédure SetGlobalFonts au démarrage du formulaire
      MiseEnFormeDesChamp(self);
      // Tables liees lues par ligne : selection de la ligne entiere
      SelectionGrilleWarhammer(TabSpell);
      SelectionGrilleWarhammer(TabTalent);

      TabSpell.RowCount      := 1;
      // on met toutes les données dans la table pour les afficher directement dans les champs
      if TabSpell.ColCount < 2 then
        begin
          TabSpell.ColCount      := 1;
          GridAjouteColonne(TabSpell, GetTexteLibelle('RULES-LAB_001'));
          GridAjouteColonne(TabSpell, GetTexteLibelle('RULES-LAB_116'),20);
          GridAjouteColonne(TabSpell, GetTexteLibelle('RULES-LAB_002'),250);
          GridAjouteColonne(TabSpell, GetTexteLibelle('RULES-LAB_057'));
          GridAjouteColonne(TabSpell, GetTexteLibelle('RULES-LAB_108'));
          GridAjouteColonne(TabSpell, GetTexteLibelle('RULES-LAB_109'));
          GridAjouteColonne(TabSpell, GetTexteLibelle('RULES-LAB_117'));
          GridAjouteColonne(TabSpell, GetTexteLibelle('RULES-LAB_019'));
          GridAjouteColonne(TabSpell, GetTexteLibelle('RULES-LAB_007'));
          GridAjouteColonne(TabSpell, GetTexteLibelle('RULES-LAB_128'),100);
          GridAjouteColonne(TabSpell, GetTexteLibelle('RULES-LAB_001'),100);
          GridAjouteColonne(TabSpell, GetTexteLibelle('RULES-LAB_709'));
          GridAjouteColonne(TabSpell, GetTexteLibelle('RULES-LAB_710'));
          GridAjouteColonne(TabSpell, GetTexteLibelle('RULES-LAB_757'));
          GridAjouteColonne(TabSpell, GetTexteLibelle('RULES-LAB_781'));
          GridAjouteColonne(TabSpell, GetTexteLibelle('RULES-LAB_867'));
        end;
      TabSpell.ColWidths[0]  := 20;

      Nb := 0;
      For PSort in ListSort do
        begin
          Acc   := true;

          if Pos(ValeurGenerique,PSort.CodeSort) <> 0 then
            Acc := False;

          // Le test etait ecrit DEUX FOIS a l'identique ici (lignes 122 et 125 avant le
          // 23/08/2026) ; la seconde copie ne faisait rien de plus, elle a ete retiree.
          if (SelectWinSort <> '') and not SortTalentAccessible(TalentsDuSort(PSort), SelectWinSort) then
            Acc := false;

          // IMPMAL : pouvoirs mineurs pour tous, discipline seulement si elle est ouverte
          if (SelectWinTypesSort <> '') and (Pos('PSY_', PSort.CodeSort) > 0)
             and (Pos('|' + Trim(PSort.TypeSort) + '|', '|' + SelectWinTypesSort + '|') = 0) then
            Acc := False;

          if Not SpellFiltre(PSort) then
            Acc := False;

          if Acc then
            begin
              Inc(Nb);
              TabSpell.RowCount       := TabSpell.RowCount + 1;
              TabSpell.Cells[ 1,Nb]   := PSort.CodeSort;
              TabSpell.Cells[ 2,Nb]   := GetTexteLibelle(PSort.TypeSort);
              TabSpell.Cells[ 3,Nb]   := PSort.Libelle;
              TabSpell.Cells[ 4,Nb]   := ReplaceTexteLibelle(PSort.Portee);
              TabSpell.Cells[ 5,Nb]   := ReplaceTexteLibelle(PSort.Cible);
              TabSpell.Cells[ 6,Nb]   := ReplaceTexteLibelle(PSort.Duree);
              TabSpell.Cells[ 7,Nb]   := TexteOuPage(PSort.Description, ConstXmlDataSpell, PSort.Livre, PSort.CodeSort);
              TabSpell.Cells[ 8,Nb]   := LibelleValeurLivre(PSort.Niveau);
              // Colonne 9 = la liste COMPLETE des talents (champ du sort + DATA_SPELL_TALENT).
              // C'est elle que relit TabSpellSelection pour remplir TabTalent : en la
              // remplissant ici avec TalentsDuSort, l'affichage du detail suit sans autre
              // modification. CONTEXT.md 2.39.
              TabSpell.Cells[ 9,Nb]   := TalentsDuSort(PSort);
              TabSpell.Cells[10,Nb]   := GetTexteLibelle(PSort.Livre,'','',true);
              TabSpell.Cells[11,Nb]   := PSort.CodeSort;
              // Sorts WFRP2 seulement (vides en V4), sauf l'ingredient, commun a WFRP1
              TabSpell.Cells[12,Nb]   := PSort.TempsIncantation;
              TabSpell.Cells[13,Nb]   := PSort.Ingredient;
              TabSpell.Cells[14,Nb]   := PSort.ListesSorts;
              TabSpell.Cells[15,Nb]   := PSort.Culte;
              TabSpell.Cells[16,Nb]   := PSort.CoutMagieV1;   // WFRP1 seulement
              // Rituels (Realms of Sorcery) : la fiche du rituel et ses conditions s'ajoutent au texte
              // du sort (pas de champ propre : trop long pour une zone de saisie).
              if PSort.TypeRituel <> '' then
                TabSpell.Cells[7,Nb] := GetTexteLibelle('RULES-LAB_758') + ' : ' + GetTexteLibelle(PSort.TypeRituel, PSort.TypeRituel) + ' - ' +
                  GetTexteLibelle('RULES-LAB_759') + ' : ' + PSort.LangueArcanique + ' - ' +
                  GetTexteLibelle('RULES-LAB_760') + ' : ' + PSort.MagieMin + ' - ' +
                  GetTexteLibelle('RULES-LAB_761') + ' : ' + PSort.CoutXP + LineEnding + LineEnding +
                  TabSpell.Cells[7,Nb];
              if PSort.ConditionsRituel <> '' then
                TabSpell.Cells[7,Nb] := TabSpell.Cells[7,Nb] + LineEnding + LineEnding +
                  GetTexteLibelle('RULES-LAB_762') + ' : ' + PSort.ConditionsRituel;
              if PSort.ConsequencesRituel <> '' then
                TabSpell.Cells[7,Nb] := TabSpell.Cells[7,Nb] + LineEnding + LineEnding +
                  GetTexteLibelle('RULES-LAB_763') + ' : ' + PSort.ConsequencesRituel;
           end
      end;

      TabTalent.RowCount      := 2;
      if TabTalent.ColCount < 2 then
        begin
          TabTalent.ColCount      := 1;
          TabTalent.ColWidths[0]  := 20;
          GridAjouteColonne(TabTalent, GetTexteLibelle('RULES-LAB_007'),100);
          GridAjouteColonne(TabTalent, GetTexteLibelle('RULES-LAB_001'));
        end;

      //Sort
      TabSpell.SortColRow(true,2);
      AdjustGridColumnsWidth(TabSpell, self.Height, false, true);
      AdjustGridColumnsWidth(TabTalent,self.Height, false, false);

      if FileExists(CheminImage(GetCurrentDir+ConstCheminLogo1)) then
        LogoSurPlaque(ImageWar);

      Self.Caption              := GetTexteLibelle('RULES-LAB_083');
      Labcode.Caption           := GetTexteLibelle('RULES-LAB_001');
      LabLib.Caption            := GetTexteLibelle('RULES-LAB_002');
      LabType.Caption           := GetTexteLibelle('RULES-LAB_018');
      LabPortee.Caption         := GetTexteLibelle('RULES-LAB_057');
      LabCible.Caption          := GetTexteLibelle('RULES-LAB_108');
      LabDuree.Caption          := GetTexteLibelle('RULES-LAB_109');
      LabTemps.Caption          := GetTexteLibelle('RULES-LAB_709');
      LabIngredient.Caption     := GetTexteLibelle('RULES-LAB_710');
      LabListes.Caption         := GetTexteLibelle('RULES-LAB_757');
      LabCulte.Caption          := GetTexteLibelle('RULES-LAB_781');
      LabMagieV1.Caption        := GetTexteLibelle('RULES-LAB_867');
      LabIngredientV1.Caption   := GetTexteLibelle('RULES-LAB_868');
      LabNiveau.Caption         := GetTexteLibelle('RULES-LAB_019');
      LabLivre.Caption          := GetTexteLibelle('RULES-LAB_128');
      ButtonFiltre.Caption      := GetTexteLibelle('RULES-LAB_133');

      TabSpell.Row := 1;
      TabSpellSelection(TabSpell, 1, 1);

      KeyPreview := true;
  end;

procedure TWinSpells.FormResize(Sender: TObject);
begin
    if Ancrage <> nil then
      Ancrage.Appliquer;
end;

procedure TWinSpells.FormCreate(Sender: TObject);
  var
    Bas: Integer;   // haut du memo de description, sous le panneau V1 ou V2
  Begin
      FiltreLivre := SelectWinLivre;
      SelectWinLivre := '';   // lecture unique (pas de fuite vers la fenetre suivante)
      WinCharger();
    // Panneau des champs propres a la version ; en V1 et V2 la fiche perd la place de la rangee de Cible (V4)
    // et le memo de description descend sous le panneau.
    PanelV1.Visible := (ValVersion = 'WFRP1');
    PanelV2.Visible := (ValVersion = 'WFRP2');
    PanelV4.Visible := not (PanelV1.Visible or PanelV2.Visible);
    if not PanelV4.Visible then
      begin
        if PanelV1.Visible then
          Bas := PanelV1.Top + PanelV1.Height + 8
        else
          Bas := PanelV2.Top + PanelV2.Height + 8;
        AffEffet.Height := AffEffet.Height - (Bas - AffEffet.Top);
        AffEffet.Top    := Bas;
      end;
    // Ancrage proportionnel, meme regle que WinRace (voir AncrageProportionnel).
    Ancrage := TAncrageProportionnel.Create(Self);
    Ancrage.Ajouter(ImageWar, 0.25, 0);
    Ancrage.Ajouter(TabSpell, 0, 0.5);
    Ancrage.Ajouter(LabCode, 0.5, 0);
    Ancrage.Ajouter(AffCode, 0.5, 0);
    Ancrage.Ajouter(LabLib, 0.5, 0);
    Ancrage.Ajouter(AffLib, 0.5, 0.5);
    Ancrage.Ajouter(LabType, 0.5, 0);
    Ancrage.Ajouter(AffType, 0.5, 0);
    Ancrage.Ajouter(LabPortee, 0.5, 0);
    Ancrage.Ajouter(AffPortee, 0.5, 0);
    Ancrage.Ajouter(PanelV4, 0.5, 0);
    Ancrage.Ajouter(LabDuree, 0.5, 0);
    Ancrage.Ajouter(AffDuree, 0.5, 0);
    Ancrage.Ajouter(PanelV1, 0.5, 0);
    Ancrage.Ajouter(PanelV2, 0.5, 0);
    Ancrage.Ajouter(LabNiveau, 0.5, 0);
    Ancrage.Ajouter(AffNiveau, 0.5, 0);
    Ancrage.Ajouter(AffEffet, 0.5, 0.5);
    Ancrage.Ajouter(TabTalent, 1, 0);
    Ancrage.Ajouter(LabLivre, 0.5, 0);
    Ancrage.Ajouter(AffLivre, 0.5, 0);
    Ancrage.Ajouter(Image1, 1, 0);
    Ancrage.Ajouter(ButtonFiltre, 0, 0.5);
    Ancrage.Fixer;
  end;

procedure TWinSpells.ButtonFiltreClick(Sender: TObject);
  begin
    SelectWinLivre      := FiltreLivre;
    SelectWinTalent     := FiltreTalent;
    SelectWinGroupe     := FiltreGroupe;
    WinFiltreAppelant   := ConstXmlSort;
    FenFiltre           := TWinFiltre.Create(Application);
    FenFiltre.Position  := poOwnerFormCenter;
    if FenFiltre.ShowModal <> mrOk then exit;   // ferme par la croix : filtre inchange
    if (ChoixWinLivre <> FiltreLivre) or (ChoixWinTalent <> FiltreTalent)
        or ((ValVersion = 'WFRP2') and (ChoixWinGroupe <> FiltreGroupe)) then
     Begin
       FiltreLivre := ChoixWinLivre;
       FiltreTalent:= ChoixWinTalent;
       if ValVersion = 'WFRP2' then
         FiltreGroupe := ChoixWinGroupe;
       WinVider();
       WinCharger();
       TabSpellSelection(TabSpell, 1,1);
     end;
  end;

procedure TWinSpells.FormClose(Sender: TObject; var CloseAction: TCloseAction);
  begin
    WinVider();
    CloseAction := caFree;
  end;

Procedure TWinSpells.WinVider();
  begin
    TabSpell.Clear;
    TabSpell.RowCount:= 1;
  end;

procedure TWinSpells.FormKeyPress(Sender: TObject; var Key: char);
  begin
    if Key = #27 then close;
  end;

procedure TWinSpells.TabSpellDblClick(Sender: TObject);
  begin
    if SelectWinSort <> '' then
     begin
       ChoixWinSort := TabSpell.Cells[1, TabSpell.Row];
       Close;
     end;
  end;

procedure TWinSpells.TabSpellSelection(Sender: TObject; aCol, aRow: Integer);
  Var
    PTalent:      StructureTalent;
    strings:      TStringList;
    ListeTalent:  String;
    PSortImg:     StructureSort;
    Ind:          Integer;
    CheminImage:  String;
  begin
      // La grille peut n'avoir que sa ligne d'en-tete (aucun sort ne correspond aux talents du
      // personnage) : l'evenement de selection arrive quand meme et lisait alors une ligne
      // inexistante -> EGridException "Index Out of range". Vu le 22/08/2026 sur Kuno
      // Kreutzberg, dont les codes de talents sont enregistres SANS prefixe de livre et ne
      // matchent donc aucun sort (cause reelle, voir CONTEXT.md 2.19).
      if (aRow < 1) or (aRow >= TabSpell.RowCount) then Exit;
      AffCode.Text         := TabSpell.Cells[ 1,aRow];
      AffType.Text         := TabSpell.Cells[ 2,aRow];
      AffLib.Text          := TabSpell.Cells[ 3,aRow];
      AffPortee.Text       := TabSpell.Cells[ 4,aRow];
      AffLivre.Text        := TabSpell.Cells[10,aRow];
      if AffPortee.Text <> '' then
        Begin
          LabPortee.visible := true;
          AffPortee.visible := true;
         end
      else
        begin
          LabPortee.visible := false;
          AffPortee.visible := false;
        end;
      AffCible.Text        := TabSpell.Cells[ 5,aRow];
      if AffCible.Text <> '' then
        Begin
          LabCible.visible := true;
          AffCible.visible := true;
         end
      else
        begin
          LabCible.visible := false;
          AffCible.visible := false;
        end;
      AffDuree.Text        := TabSpell.Cells[ 6,aRow];
      if AffDuree.Text <> '' then
        Begin
          LabDuree.visible := true;
          AffDuree.visible := true;
         end
      else
        begin
          LabDuree.visible := false;
          AffDuree.visible := false;
        end;
      // Sorts WFRP2 : temps d'incantation et ingredient, masques quand ils sont vides (V4)
      AffTemps.Text        := TabSpell.Cells[12,aRow];
      LabTemps.Visible     := AffTemps.Text <> '';
      AffTemps.Visible     := AffTemps.Text <> '';
      AffIngredient.Text   := TabSpell.Cells[13,aRow];
      LabIngredient.Visible := AffIngredient.Text <> '';
      AffIngredient.Visible := AffIngredient.Text <> '';
      // Sorts WFRP1 : points de magie et ingredients (memo : jusqu'a 160 caracteres), masques quand vides
      AffMagieV1.Text      := TabSpell.Cells[16,aRow];
      LabMagieV1.Visible   := AffMagieV1.Text <> '';
      AffMagieV1.Visible   := AffMagieV1.Text <> '';
      AffIngredientV1.Text := TabSpell.Cells[13,aRow];
      LabIngredientV1.Visible := TabSpell.Cells[13,aRow] <> '';
      AffIngredientV1.Visible := TabSpell.Cells[13,aRow] <> '';
      // Listes de sorts (Realms of Sorcery, Tome of Salvation) et culte (Tome of Salvation) : masques quand vides
      AffListes.Text       := TabSpell.Cells[14,aRow];
      LabListes.Visible    := AffListes.Text <> '';
      AffListes.Visible    := AffListes.Text <> '';
      AffCulte.Text        := TabSpell.Cells[15,aRow];
      LabCulte.Visible     := AffCulte.Text <> '';
      AffCulte.Visible     := AffCulte.Text <> '';
      AffEffet.Text        := TabSpell.Cells[ 7,aRow];
      AffNiveau.Text       := TabSpell.Cells[ 8,aRow];
      if AffNiveau.Text <> '' then
        Begin
          LabNiveau.visible := true;
          AffNiveau.visible := true;
         end
      else
        begin
          LabNiveau.visible := false;
          AffNiveau.visible := false;
        end;
      ListeTalent := TabSpell.Cells[ 9,aRow];

      if ListeTalent <> '' then
        Begin
          TabTalent.visible := true;
          strings            := TStringList.Create;
          for Ind := 1 to TabTalent.RowCount - 1 do
            TabTalent.Cells[1, Ind] := '';
          DecoupeTexte([','], [], PChar(ListeTalent), Strings);
          TabTalent.RowCount := Strings.Count + 1;
          For Ind := 0 to Strings.Count-1 do
            begin
              PTalent := ChercheTalent(Strings[Ind]);
              TabTalent.Cells[1,ind+1] := PTalent.Libelle;
              TabTalent.Cells[2,ind+1] := PTalent.CodeTalent;
            end;
          strings.Free;
           AdjustGridColumnsWidth(TabTalent,self.Height, false, true);
           CheminImage       := CheminSortImage(TabTalent.Cells[2,1]);
           // IMPMAL : image par discipline (tous les pouvoirs ont le talent RULES-T_PSYKER)
           if Pos('PSY_', TabSpell.Cells[1,aRow]) > 0 then
             begin
               PSortImg := ChercheSort(TabSpell.Cells[1,aRow]);
               if PSortImg.TypeSort <> '' then
                 CheminImage := CheminSortImageDiscipline(PSortImg.TypeSort);
             end;
           // AfficheIconeSort (image generique) laisse Image1.Transparent a True : sans cette remise a zero,
           // le fond blanc du dessin suivant devenait transparent, trait noir sur fond noir (13/12/2026).
           Image1.Transparent := False;
           if not FileExists(CheminImage) then
             CheminImage := CheminIconeSortGenerique(TabTalent.Cells[2,1]);
           // carte rouge sur fond creme, comme les images de race et de metier (21/12/2026, CheminImageCarte)
           if FileExists(CheminImage) then
             CheminImage := CheminImageCarte(CheminImage, '_CARTE', RGBToColor(140, 42, 30), CouleurDefColor);
           if FileExists(CheminImage) then
              Image1.Picture.LoadFromFile(CheminImage)
           else
             Image1.Picture := nil;
         end
      else
        begin
          TabTalent.visible := false;
          Image1.Picture := nil;
        end;
      Image1.BringToFront;
      AdjustGridColumnsWidth(TabTalent,self.Height, false, false);
  end;

end.

