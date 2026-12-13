unit WinFabrication;

{$mode ObjFPC}{$H+}

interface

uses
  BCLabelContour, Classes, SysUtils, Forms, Controls, Graphics, Dialogs, MessageTest, Grids, StdCtrls,
  BCButton, ChargeTexte, ChargeConstantes, ChargeFabrication, GlobalFonts,
  Unitcalcul, ChargeArmeBonus;

type

  { TWinFabrications }

  TWinFabrications = class(TForm)
    CombTheme: TComboBox;
    ButtonOk: TBCButton;
    TabFabrication: TStringGrid;
    procedure ButtonOkClick({%H-}Sender: TObject);
    procedure CombThemeChange({%H-}Sender: TObject);
    procedure FormCreate({%H-}Sender: TObject);
    procedure TabFabricationSelectEditor({%H-}Sender: TObject; aCol, aRow: Integer;
      var Editor: TWinControl);
    procedure TabFabricationValidateEntry({%H-}Sender: TObject; aCol, aRow: Integer;
      const OldValue: string; var NewValue: String);

  private
    // Qualites d'arme (DATA_WEAPON_BONUS) proposees avec les fabrications : armes V2 seulement,
    // aucun livre WFRP2 n'ayant de fabrication.
    Qualites: array of StructureArmeBonus;

    // Filtre la grille (deja entierement remplie) sur le theme choisi dans CombTheme, en jouant
    // sur RowHeights (meme ruse que ColWidths[1]:=0 pour la colonne Code cachee) plutot qu'en
    // reconstruisant les lignes : preserve les quantites deja saisies par Nono sur les entrees
    // qui sortent temporairement du filtre. 25/09/2026.
    procedure FiltreTheme;

  public

  end;

var
  WinFabric: TWinFabrications;

implementation

{$R *.lfm}

{ TWinFabrications }

procedure TWinFabrications.FormCreate(Sender: TObject);
  Var
    I,J:          Integer;
    PFabrication: StructureFabrication;
    IndTab:       Integer               = 0;
    strings:      TStringList;
    Code:         String;
    Qte:          String;
    Tri:          TStringList;
    PQualite:     StructureArmeBonus;

  procedure AjouteQualite(const P: StructureArmeBonus);
    begin
      SetLength(Qualites, Length(Qualites) + 1);
      Qualites[High(Qualites)] := P;
      // index negatif : distingue une qualite d'arme d'une fabrication
      Tri.AddObject('WEAPQ|' + P.Libelle, TObject(PtrInt(-Length(Qualites))));
    end;

  begin
     MiseEnFormeDesChamp(self);
       // Mise en forme dy tableau de choix des Compétences de race
     TabFabrication.Options          := TabFabrication.Options + [goEditing, goAlwaysShowEditor];
     TabFabrication.ColCount         := 8;
     TabFabrication.RowCount         := NbFabrication + ListArmeBonus.Count + ListArmeBonusPerso.Count + 1;
     TabFabrication.ColWidths[0]     := 30;
     TabFabrication.Cells[1, 0]      := GetTexteLibelle('RULES-LAB_001');
     TabFabrication.ColWidths[1]     := 0;
     TabFabrication.Cells[2, 0]      := GetTexteLibelle('RULES-LAB_019');
     TabFabrication.ColWidths[2]     := 125;
     TabFabrication.Cells[3, 0]      := GetTexteLibelle('RULES-LAB_045');
     TabFabrication.ColWidths[3]     := 50;
     TabFabrication.Cells[4, 0]      := GetTexteLibelle('RULES-LAB_111');
     TabFabrication.ColWidths[4]     := 50;
     TabFabrication.Cells[5, 0]      := GetTexteLibelle('RULES-LAB_018');
     TabFabrication.ColWidths[5]     := 70;
     TabFabrication.Cells[6, 0]      := GetTexteLibelle('RULES-LAB_073');
     TabFabrication.ColWidths[6]     := 500;
     TabFabrication.Cells[7, 0]      := GetTexteLibelle('RULES-LAB_289');
     TabFabrication.ColWidths[7]     := 90;

     // Regroupe par theme (RUNE, QUALITY, DEFECT...) deduit du code, plutot que par ordre de
     // chargement des livres : sinon les 71 runes naines se melent aux qualites du Rulebook des
     // qu'un personnage a plusieurs livres actifs, illisible. CONTEXT.md 1.1, 25/09/2026.
     // Tri : cle "theme|libelle" associee a l'index dans ListFabrication (stocke comme objet),
     // pour retrouver l'entree d'origine sans la rechercher a nouveau et sans risque de collision
     // entre deux entrees de meme theme/libelle (chacune garde son propre index).
     Tri := TStringList.Create;
     try
       Tri.Sorted := True;
       Tri.Duplicates := dupAccept;
       for J := 0 to ListFabrication.Count - 1 do
       begin
         PFabrication := ListFabrication[J];
         // Seules les fabrications applicables au type de l objet (Applique), plus celles deja
         // posees sur lui pour ne pas les perdre a la validation. 20/09/2026.
         if (PFabrication.Applique = '') or (SelectWinFabricationType = '')
            or (Pos(SelectWinFabricationType, PFabrication.Applique) > 0)
            or (Pos(PFabrication.CodeFabrication + ' ', SelectWinFabrication + ',') > 0) then
           Tri.AddObject(FabricationTheme(PFabrication.CodeFabrication) + '|' + PFabrication.Libelle,
                          TObject(PtrInt(J)));
       end;

       if (ValVersion = 'WFRP2') and (SelectWinFabricationType = 'Weapon') then
         begin
           for PQualite in ListArmeBonus do
             AjouteQualite(PQualite);
           for PQualite in ListArmeBonusPerso do
             AjouteQualite(PQualite);
         end;

       for I := 0 to Tri.Count - 1 do
       begin
         if PtrInt(Tri.Objects[I]) < 0 then
           begin
             PQualite := Qualites[-PtrInt(Tri.Objects[I]) - 1];
             inc(IndTab);
             TabFabrication.Cells[1, IndTab] := PQualite.CodeArmeBonus;
             TabFabrication.Cells[2, IndTab] := PQualite.Libelle;
             if PQualite.NeedsValue = '' then
               TabFabrication.Cells[4, IndTab] := '1'
             else
               TabFabrication.Cells[4, IndTab] := '10';
             TabFabrication.Cells[5, IndTab] := PQualite.PlusMoins;
             TabFabrication.Cells[6, IndTab] := PQualite.Resume;
             TabFabrication.Cells[7, IndTab] := GetTexteLibelle('RULES-LAB_720');
             continue;
           end;
         PFabrication := ListFabrication[PtrInt(Tri.Objects[I])];
         inc(IndTab);
         TabFabrication.Cells[1, IndTab] := PFabrication.CodeFabrication;
         TabFabrication.Cells[2, IndTab] := PFabrication.Libelle;
         TabFabrication.Cells[4, IndTab] := PFabrication.Maximum;
         TabFabrication.Cells[5, IndTab] := PFabrication.TypeQualite;
         TabFabrication.Cells[6, IndTab] := PFabrication.Resume;
         TabFabrication.Cells[7, IndTab] := FabricationThemeLibelle(PFabrication.CodeFabrication);
       end;
     finally
       Tri.Free;
     end;

     // la grille a ete dimensionnee sur les seules fabrications
     TabFabrication.RowCount := IndTab + 1;

     // Liste deroulante des themes presents, dans l'ordre ou ils apparaissent (deja tries avec
     // la grille), precedee de "Tous" (RULES-LAB_200, meme libelle que le filtre Theme de
     // WinEquipement). 25/09/2026.
     CombTheme.Items.Clear;
     CombTheme.Items.Add(GetTexteLibelle('RULES-LAB_200'));
     for I := 1 to IndTab do
       if CombTheme.Items.IndexOf(TabFabrication.Cells[7, I]) < 0 then
         CombTheme.Items.Add(TabFabrication.Cells[7, I]);
     CombTheme.ItemIndex := 0;

     ButtonOk.Caption := getTexteLibelle('RULES-LAB_106');

     if SelectWinFabrication <> '' then
       begin
         strings            := TStringList.Create;
         DecoupeTexte([','], [], PChar(SelectWinFabrication), Strings);
         for I := 0 to Strings.Count -1 do
           Begin
             Code := ExtractStringBefore(Strings[I],' ');
             Qte  := ExtractStringAfter(Strings[I],' ');
             if Pos(' ', Strings[I]) = 0 then Qte := '1';   // qualite d'arme sans valeur : "CODE" seul
             For J := 1 to TabFabrication.RowCount -1 do
               if TabFabrication.Cells[1, J] = Code then
                 TAbFAbrication.Cells[3, J] := Qte;
           end;
         strings.FRee;
       end;

     ChoixWinFabrication := SelectWinFabrication;
     // Hauteur maximale = haut du bouton, pas de la fenetre : avec une longue liste (runes naines,
     // 19/09/2026) la grille s etirait jusqu en bas et recouvrait ButtonOk.
     AdjustGridColumnsWidth(TabFabrication, ButtonOk.Top, false, true);

     KeyPreview := true;
end;

procedure TWinFabrications.ButtonOkClick(Sender: TObject);
  Var
    IndTab:  Integer;
    Res:     String = '';
    Origine: TStringList;
    Code:    String;
    I:       Integer;
    Presente: Boolean;

  procedure Ajoute(const Element: String);
    begin
      if Res <> '' then Res := Res + ',';
      Res := Res + Element;
    end;

  begin

    For IndTab := 1 to TabFabrication.RowCount - 1 do
      begin
        if StrToIntDef(TabFabrication.Cells[3, IndTab],0) > 0 then
          Begin
            Code := TabFabrication.Cells[1, IndTab];
            if (ChercheFabrication(Code).CodeFabrication = '')
               and (ChercheArmeBonus(Code).CodeArmeBonus <> '')
               and (ChercheArmeBonus(Code).NeedsValue = '') then
              Ajoute(Code)
            else
              Ajoute(Code+' '+TabFabrication.Cells[3, IndTab]);
          end;
      end;
    // une entree de l'objet absente de la grille (livre inactif, marqueur) est conservee
    Origine := TStringList.Create;
    try
      DecoupeTexte([','], [], PChar(SelectWinFabrication), Origine);
      for I := 0 to Origine.Count - 1 do
        begin
          Code     := ExtractStringBefore(Trim(Origine[I]), ' ');
          Presente := False;
          for IndTab := 1 to TabFabrication.RowCount - 1 do
            if TabFabrication.Cells[1, IndTab] = Code then
              Presente := True;
          if not Presente then
            Ajoute(Trim(Origine[I]));
        end;
    finally
      Origine.Free;
    end;
    ChoixWinFabrication := Res;
    Close;
  end;

procedure TWinFabrications.FiltreTheme;
var
  I:     Integer;
  Theme: String;
begin
  Theme := '';
  if CombTheme.ItemIndex > 0 then
    Theme := CombTheme.Items[CombTheme.ItemIndex];
  for I := 1 to TabFabrication.RowCount - 1 do
    if (Theme = '') or (TabFabrication.Cells[7, I] = Theme) then
      TabFabrication.RowHeights[I] := TabFabrication.DefaultRowHeight
    else
      TabFabrication.RowHeights[I] := 0;
end;

procedure TWinFabrications.CombThemeChange(Sender: TObject);
begin
  FiltreTheme;
end;

procedure TWinFabrications.TabFabricationSelectEditor(Sender: TObject; aCol,
  aRow: Integer; var Editor: TWinControl);
begin
  if (aRow = 0) or (ACol <> 3) then
    Editor := nil;
end;

procedure TWinFabrications.TabFabricationValidateEntry(Sender: TObject; aCol,
  aRow: Integer; const OldValue: string; var NewValue: String);
var
  Value:  Integer;
  Max:    Integer;
begin
  if (ARow > 0) and (ACol = 3) then
    begin
      if NewValue <> '' then
      begin
        // Vérifiez si la valeur est un entier valide
        if TryStrToInt(NewValue, Value) then
        begin
          // Vérifiez si la valeur est comprise entre 0 et 10
          Max := StrToIntDef(TabFabrication.Cells[4, TabFabrication.Row],0);
          if (Value < 0) or (Value > MAx) then
          begin
            // La valeur est en dehors de la plage autorisée, vous pouvez afficher un message d'erreur
            ShowMessage(GetTexteLibelle('RULES-MESS_040'));
            // Rétablir la valeur précédente
            NewValue := OldValue;
          end;
        end
        else
        begin
          // La valeur n'est pas un entier valide, vous pouvez afficher un message d'erreur
          ShowMessage(GetTexteLibelle('RULES-MESS_040'));
          // Rétablir la valeur précédente
          NewValue := OldValue;
        end;
      end;

    end;

end;


end.

