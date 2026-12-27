unit PdfMetier;

{$mode ObjFPC}{$H+}
{$ModeSwitch ArrayOperators}

interface

uses
  Classes, SysUtils, fpPDF, Dialogs, MessageTest, PicsLib, Graphics, LCLIntf,
  ChargeRaceMetier, ChargeMetierNiveau, ChargeMetier, ChargeConstantes,
  ChargeMetierAttribut, ChargeAttribut, ChargeMetierCompetence,
  ChargeCompetence, ChargeTalent, ChargeMetierTalent, ChargeMetierEquipement,
  ChargeArme, ChargeArmure, ChargeTrapping, PdfPersonnage,
  ChargeTexte, UnitCalcul, PdfUtils;

function PdfPositionFeuille(Base:Integer; NbLigne:Integer; NbDetail:Integer): Real;
Procedure PdfMetierDoc(ListeMetier: String);
Procedure PdfMetierPage(PDFDoc: TPDFDocument; PDFPage: TPDFPage; MetierEnCours: String);

Var
  CheminClass:    String;
  HautFeuille:    Integer = 0;
  PasDetail:      Real = 3.5;   // interligne du detail, voir AjustePasDetail
  TailleCellule:  Integer = 8;
  HautAttribut:   Integer = 5;
  PdfImgFront:    Integer;
  PdfImgFeuille:  Integer;
  PdfImgGauche:   Integer;
  PdfImgDroite:   Integer;
  APdfImgClasse:  Array of array of String;
  NbPdfImgClasse: Integer = 0;
  ColorList:      array of TColor;
  PdfImgNv:       Array of Integer;
  // Controle : carrieres a niveaux dont la colonne de droite descend sous le cadre ou dont
  // l interligne a du etre fortement resserre. Rempli seulement si la liste est creee (--pdfmetier).
  PdfControleMetiers: TStringList = nil;

implementation

uses ChargeCreationTow, IndicateurChargement, Math;

function PdfPositionFeuille(Base:Integer; NbLigne:Integer; NbDetail:Integer): Real;
var
  TailleLigne:  Real = 5.5;
begin
  Result := Base - (NbLigne * TailleLigne) - (NbDetail * PasDetail) + 1 - HautFeuille;
end;

// Nom du fichier PDF d une carriere : son libelle ; si le meme libelle existe dans un autre livre
// (deux Agitator : Rulebook et Book of the Rat), les doublons prennent le livre entre
// parentheses, sauf le Rulebook, sinon le lot ecrase l un par l autre.
Function NomFichierMetier(const PMetier: StructureMetier): String;
var
  PAutre: StructureMetier;
  Doublon: Boolean;
  Liv: String;
begin
  Result := TrimRight(PMetier.Libelle);
  Doublon := False;
  for PAutre in ListMetier do
    if (PAutre.CodeMetier <> PMetier.CodeMetier) and (TrimRight(PAutre.Libelle) = Result) then
      begin
        Doublon := True;
        Break;
      end;
  // Le Rulebook est le livre principal : il garde le nom simple (Agitator.PDF), comme dans les
  // listes de carrieres liees ou son livre n est pas precise.
  if Doublon and (Pos('RULESBOOK', UpperCase(PMetier.Livre)) = 0) then
    begin
      Liv := GetTexteLibelle(PMetier.Livre, '', '', true);
      if Copy(Liv, 1, 4) = '(F) ' then
        Liv := Copy(Liv, 5, MaxInt);
      if Liv <> '' then
        Result := Result + ' (' + Liv + ')';
    end;
end;

Procedure PdfMetierDoc(ListeMetier: String);
var
  PDFDoc:             TPDFDocument;
  PDFSection:         TPDFSection;
  PDFPage:            TPDFPage;
  PdfChemin:          String;
  PDFOption:          TPDFOptions;
  Strings:            TStringList;
  PMetier:            StructureMetier;
  IndL:               Integer;
begin
  strings          := TStringList.Create;
  DecoupeTexte([SeparateurMulti], [], PChar(ListeMetier), strings);
  // Chemin de l'image que vous souhaitez ajouter
  PMetier      := chercheMetier(Strings[0]);
  if strings.Count = 1 then
    PdfChemin    := GetCurrentDir+ConstCheminPersonnage+'\'+NomFichierSur(NomFichierMetier(PMetier))+'.PDF'
  else
    PdfChemin    := GetCurrentDir+ConstCheminPersonnage+'\'+NomFichierSur(TrimRight(GetTexteLibelle('RULES-LAB_006')))+'.PDF';

  if FileExists(PdfChemin) then
    if not DeleteFile(PdfChemin) then
    begin
      ShowMessage(GetTexteLibelle('RULES-MESS_038'));
      exit;
    end;
  PDFDoc           := TPDFDocument.Create(nil);
  PDFOption        := [poUseImageTransparency, poCompressImages, poCompressFonts, poCompressText];
  PDFDoc.Options   := PDFOption;
  PDFDoc.StartDocument;
  PdfSection       := PDFDoc.Sections.AddSection;

  PdfImgFront       := PdfDoc.Images.AddFromFile(CheminImagePdf(GetCurrentDir+StringReplace(ConstCheminPdfMetierBack, ConstLangue, ValLangue, [rfReplaceAll])));
  PdfImgGauche      := PdfDoc.Images.AddFromFile(CheminImagePdf(GetCurrentDir+ConstCheminPdfMetierLigneG),false);
  PdfImgDroite      := PdfDoc.Images.AddFromFile(CheminImagePdf(GetCurrentDir+ConstCheminPdfMetierLigneD),false);
  PdfImgFeuille     := PdfDoc.Images.AddFromFile(CheminImagePdf(GetCurrentDir+ConstCheminPdfMetierAdvance),false);
  // une ligne par image de classe, ajoutee au besoin (le nombre de classes depend des livres : 9 avec Sea of Claws)
  SetLength(APdfImgClasse,0,2);
  NbPdfImgClasse := 0;

  PdfPolicesDeRepli;
  PdfFontBold      := PdfDoc.AddFont(PdfCheminPolice('CaslonAntique-Bold.ttf'), ConstPoliceCarlson+ConstPoliceGras);
  PdfFontValue     := PdfDoc.AddFont(PdfCheminPolice('CaslonAntique.ttf'), ConstPoliceCarlson);
  PdfFontItalique  := PdfDoc.AddFont(PdfCheminPolice('CaslonAntique-Italic.ttf'), ConstPoliceCarlson+ConstPoliceItalique);

  // plusieurs carrieres : barre de progression (une etape par page + l'ecriture du fichier)
  if strings.Count > 1 then
    ChargementDebut(TrimRight(GetTexteLibelle('RULES-LAB_006')), strings.Count + 1);
  try
    For IndL := 0 to strings.count-1 do
      begin
        ChargementAvance(Format('%d / %d : %s', [IndL + 1, strings.Count, ChercheMetier(strings[IndL]).Libelle]));
        PdfPage          := PDFDoc.Pages.AddPage;
        PdfSection.AddPage(PdfPage);
        PdfPage.PaperType:= ptA4;
        PdfPage.UnitOfMeasure := uomMillimeters;
        PdfMetierPage(PDFDoc, PDFPage, strings[IndL]);
      end;

    ChargementAvance(ExtractFileName(PdfChemin));
    PDFDoc.SaveToFile(PdfChemin);
  finally
    ChargementFin;
  end;
  PDFDoc.Free;

  if not PdfSansOuverture then
    OpenDocument(PdfChemin);

  NbPdfImgClasse := 0;
  for IndL := low(APdfImgClasse) to High(APdfImgClasse) do
    APdfImgClasse[IndL,0] := '';

end;

// Adapting Careers : lignes du bas du pave de droite, de haut en bas (titre, Standing, une ligne
// par substitution). Meme resolution de libelles que WinMetier.
Procedure PdfLignesAdaptation(MetierEnCours: String; Lignes: TStringList);
  function LibelleElement(Nature, Code: String): String;
    begin
      if Code = '' then
        Exit('-');
      if Nature = ConstXmlTalent then
        Result := ChercheTalent(Code).Libelle
      else if Nature = ConstXmlTrapping then
        begin
          Result := ChercheArme(Code).Libelle;
          if Result = '' then
            Result := ChercheArmure(Code).Libelle;
          if Result = '' then
            Result := ChercheTrapping(Code).Libelle;
        end
      else
        Result := ChercheCompetence(Code).Libelle;
      if Result = '' then
        Result := Code;
    end;
Var
  PAdapt: StructureCareerAdaptation;
  PLigne: StructureCareerAdaptationLigne;
  Titre:  String;
Begin
  for PAdapt in ListCareerAdaptation do
    if CompareRechercheValeur(PAdapt.CodeMetier, MetierEnCours) then
      begin
        Titre := PAdapt.Libelle;
        if PAdapt.Facultative then
          Titre := Titre + ' *';
        Lignes.Add(Titre);
        if PAdapt.Standing <> 0 then
          Lignes.Add('¤Standing +' + IntToStr(PAdapt.Standing));
        for PLigne in ListCareerAdaptationLigne do
          if PLigne.CodeAdaptation = PAdapt.CodeAdaptation then
            Lignes.Add('¤' + IntToStr(PLigne.Niveau) + '. ' + LibelleElement(PLigne.Nature, PLigne.Retire)
              + ' -> ' + LibelleElement(PLigne.Nature, PLigne.Ajoute));
      end;
End;

Procedure PdfMetierPage(PDFDoc: TPDFDocument; PDFPage: TPDFPage; MetierEnCours: String);
var
  PMetier:            StructureMetier;
  DebutImgMetier:     Integer = 10;
  DebutFeuille:       Integer = 100;
  NbLigne:            Integer;
  DebutTexte:         Integer;
  NbDetail:           Integer;
  IndDetail:          Integer;
  DecDetail:          Real;
  MaxDetail:          Integer;
  DebutSous:          Integer = 10;
  DebutDetail:        Integer = 15;
  LargeurFeuille:     Integer = 100;
  MargeDroite:        Integer = 5;
  DebutTalent:        Integer = 45;
  FinAttribut:        Double = 0;
  // ATTENTION : NbNiveauMetier est un NOMBRE DE LIGNES, pas un numero de niveau. Les deux
  // se confondaient tant que toute carriere commencait au niveau 1 ; ce n'est plus vrai.
  NbNiveauMetier:     Integer = 0;
  NvMinMetier:        Integer = 1;
  TotalEquip:         Integer = 0;
  TotalTalent:        Integer = 0;
  MaxTailleDetail:    Integer = 110;
  MinPolice:          integer = 7;
  ListPage:           TStringList;
  PdfImgClasse:       Integer;
  AddImg:             Boolean = true;

  // Talent a etoile (ROS-T_RUNE__*) : aucune fiche, seulement des specialisations. On imprime le nom
  // de la famille (libelle de la premiere specialisation avant sa parenthese) suivi de {Au choix}.
  // Vide si le code n'est pas une famille ou si aucune specialisation n'est chargee.
  function LibelleFamilleTalent(Code: String): String;
    var
      Liste: TStringList;
      Lib: String;
      P: Integer;
    begin
      Result := '';
      if Pos(ValeurGenerique, Code) = 0 then Exit;
      Liste := ListeTalent(Code);
      try
        if Liste.Count = 0 then Exit;
        Lib := Trim(ChercheTalent(Liste[0]).Libelle);
        P := Pos(' (', Lib);
        if P > 0 then
          Lib := Copy(Lib, 1, P - 1);
        if Lib <> '' then
          Result := Lib + ' ' + ConstArbreAuChoix;
      finally
        Liste.Free;
      end;
    end;

  // V2 : un code peut etre un choix "A/B" (ex. Savvy or Suave). Libelles joints par " / ".
  // « X (Various) » d une specialisation libre ou d un talent a etoile : famille + {Au choix}.
  function FamilleAuChoix(Lib: String; Libre: Boolean): String;
    begin
      Result := Trim(Lib);
      if Libre and (Pos(' (', Result) > 0) then
        Result := Copy(Result, 1, Pos(' (', Result) - 1) + ' ' + ConstArbreAuChoix;
    end;

  function LibelleChoix(Talent: Boolean; Code: String): String;
    var
      Parties: TStringList;
      Ind: Integer;
      Lib: String;
      PCompetence: StructureCompetence;
      Famille: String;
      Specs: String;
      P: Integer;
      Groupe: Boolean;
    begin
      Famille := '';
      Specs   := '';
      Groupe  := ChercheMaxMetierNiveau(MetierEnCours) > 0;   // V4 / V5 seulement
      Parties := TStringList.Create;
      try
        DecoupeTexte(['/'], [], PChar(Code), Parties);
        Result := '';
        for Ind := 0 to Parties.Count - 1 do
          begin
            if Talent then
              Lib := FamilleAuChoix(ChercheTalent(Parties[Ind]).Libelle, Pos(ValeurGenerique, Parties[Ind]) > 0)
            else
              begin
                PCompetence := ChercheCompetence(Parties[Ind]);
                Lib := FamilleAuChoix(PCompetence.Libelle, PCompetence.SpecLibre);
              end;
            if Lib = '' then
              Lib := Parties[Ind];
            if Result <> '' then
              Result := Result + ' / ';
            Result := Result + Trim(Lib);
            // Tous les choix de la forme « Famille (X) » avec la meme famille ?
            Lib := Trim(Lib);
            P := Pos(' (', Lib);
            if Groupe and (P > 0) and (Lib[Length(Lib)] = ')') and ((Ind = 0) or (Copy(Lib, 1, P - 1) = Famille)) then
              begin
                Famille := Copy(Lib, 1, P - 1);
                if Specs <> '' then
                  Specs := Specs + ' / ';
                Specs := Specs + Copy(Lib, P + 2, Length(Lib) - P - 2);
              end
            else
              Groupe := False;
          end;
        // « Channelling (Ghur / Shyish) » : la famille n est ecrite qu une fois.
        if Groupe and (Parties.Count > 1) then
          Result := Famille + ' (' + Specs + ')';
      finally
        Parties.Free;
      end;
    end;

  // Libelle d un talent de carriere, jamais vide : fiche, famille a etoile, choix A/B ; puis fiche
  // generique d une famille sans specialisation (UTOC-T_BATTLE_ASPECT__*) ; sinon le texte du livre
  // tel qu ecrit dans le XML (« Sharp Eyes », « Ritual (any 2 Necromantic) »).
  function LibelleTalentCarriere(Code: String): String;
    begin
      Result := FamilleAuChoix(ChercheTalent(Code).Libelle, Pos(ValeurGenerique, Code) > 0);
      if Result = '' then
        Result := LibelleFamilleTalent(Code);
      if (Result = '') and (Pos('/', Code) > 0) then
        Result := LibelleChoix(True, Code);
      if (Result = '') and (Pos('_' + ValeurGenerique, Code) > 0) then   // '__*'
        begin
          Result := Trim(ChercheTalent(Copy(Code, 1, Pos('_' + ValeurGenerique, Code) - 1)).Libelle);
          if Result <> '' then
            Result := Result + ' ' + ConstArbreAuChoix;
        end;
      if Result = '' then
        Result := Code;
    end;

  // Icones et couleurs de ce metier, reconstruites a chaque page.
  procedure PrepareIcones;
    var
      IndL: Integer;
      CheminIcone: String;
    begin
      // ICONES ET COULEURS DE CE METIER, reconstruites A CHAQUE PAGE.
      //
      // Elles etaient construites UNE SEULE FOIS dans PdfMetierDoc, pour le PREMIER metier de la
      // liste : tous les suivants dessinaient donc avec ses images, ses couleurs et son nombre de
      // niveaux. Sans consequence tant que tout le monde partageait les icones generiques ; le
      // devenu depuis que le dossier depend du livre - un PDF melant une carriere elfique et une
      // du Rulebook donnait les glyphes elfiques aux deux. Signale le 31/08/2026, corrige le
      // 01/09 sur demande de Nono, qui note qu'on ne le voit qu'en lancant plusieurs metiers.
      //
      // Les indices restent comptes depuis 1 - PdfImgNv[Nv-1] - meme quand le metier commence
      // au niveau 3 : seules les boucles de DESSIN partent de NvMinMetier.
      //
      // Cote taille du fichier : une meme icone ajoutee a deux pages est stockee deux fois par
      // PdfDoc.Images. C'est le prix d'une image juste, et il ne se paie que sur un PDF
      // multi-metiers.
      ColorList := [];
      PdfImgNv  := [];
      SetLength(ColorList, ChercheMaxMetierNiveau(MetierEnCours) + 1);
      For IndL := 1 to ChercheMaxMetierNiveau(MetierEnCours) do
        begin
          CheminIcone := CheminNiveauImageMetier(MetierEnCours, IndL);
          // Icone absente : on garde la place avec -1 plutot que d'echouer, et les dessins
          // testent ce -1. Un niveau peut ne pas avoir d'image.
          if FileExists(CheminIcone) then
            PdfImgNv += [PdfDoc.Images.AddFromFile(CheminIcone,false)]
          else
            PdfImgNv += [-1];
          ColorList[IndL] := ChargeImageArrayColorFichier(CheminIcone);
        end;
    end;

  // Image du groupe de metiers : reutilisee d une page a l autre, sinon ajoutee au document.
  procedure ChargeImageClasse;
    var
      I: Integer;
    begin
      CheminClass     := CheminImageClasse(PMetier.LibelleGroupe);
      for I := low(APdfImgClasse) to High(APdfImgClasse) do
        if APdfImgClasse[i,0] = PMetier.LibelleGroupe+'.png' then
          begin
            PdfImgClasse    := StrToIntDef(APdfImgClasse[I,1],0);
            AddImg          := false;
            break;
          end;

      if (AddImg) and FileExists(CheminClass) then
          begin
            PdfImgClasse  := PdfDoc.Images.AddFromFile(CheminClass,false);

            SetLength(APdfImgClasse, NbPdfImgClasse + 1, 2);
            APdfImgClasse[NbPdfImgClasse,0] :=PMetier.LibelleGroupe+'.png';
            APdfImgClasse[NbPdfImgClasse,1] := IntToStr(PdfImgClasse);
            Inc(NbPdfImgClasse);
          end;
    end;

  // Fond, filets, groupe, image et titre de la classe.
  procedure DessineEntete;
    var
      Path: String;
      IWidth, IHeight: dword;
      CWidth, cHeight: dword;
      ListEspece: String;
      TexteLivre: String;
    begin
      // image fond
      PdfPage.DrawImage(0, 0, 210, 297, PdfImgFront);

      // Haut et bas de page
        // gauche
        Path              := CheminImagePdf(GetCurrentDir+ConstCheminPdfMetierLigneG);
        GetImageSize(Path, IWidth, IHeight);
        RedimensionneImage(IWidth, IHeight, 85, 999, CWidth, cHeight);
        PdfPage.DrawImage(10, 10, cWidth, cHeight, PdfImgGauche);
        PdfPage.DrawImage(10, 287, cWidth, cHeight, PdfImgGauche);

        // droite
        Path              := CheminImagePdf(GetCurrentDir+ConstCheminPdfMetierLigneD);
        GetImageSize(Path, IWidth, IHeight);
        RedimensionneImage(IWidth, IHeight, 85, 999, CWidth, cHeight);
        PdfPage.DrawImage(115, 10, cWidth, cHeight, PdfImgDroite);
        PdfPage.DrawImage(115, 287, cWidth, cHeight, PdfImgDroite);

        // texte
        PdfTaillePolice(PdfPage, PdfFontBold, ConstPoliceCarlson+ConstPoliceGras, 9);
        PdfCentre(PdfPage, 95, 115, 11, WideUpperCase(WideString(GetTexteLibelle(PMetier.LibelleGroupe))){%H-});
        PdfCentre(PdfPage, 95, 115, 288, WideUpperCase(WideString(GetTexteLibelle(PMetier.LibelleGroupe))){%H-});

      // Image Classe
      Path              := CheminClass;
      if FileExists(Path) then
        begin
          GetImageSize(Path, IWidth, IHeight);
          RedimensionneImage(IWidth, IHeight, 10, 10, CWidth, cHeight);
          PdfPage.DrawImage(15, 275, CWidth, CHeight, PdfImgClasse);
        end;

      // texte
      PdfTaillePolice(PdfPage, PdfFontBold, ConstPoliceCarlson+ConstPoliceGras, 24);
      // Titre long : reduit sur une seule ligne jusqu au bord droit (x = 200) au lieu d etre coupe.
      PdfEcrit(PdfPage, 17 + CWidth, 200, 278, WideUpperCase(WideString(PMetier.Libelle)){%H-},12);
      PdfTaillePolice(PdfPage, PdfFontBold, ConstPoliceCarlson+ConstPoliceGras, 9);
      ListEspece := MetierRaceCourt(MetierEnCours);
      PdfEcrit(PdfPage, 17 + CWidth, 200, 275, ListEspece,MinPolice);
      // Colonne de gauche seulement (le pave de droite commence vers x = 98) : un titre de livre long
      // (livres de fans) passait dessous. Coupe au dernier mot qui tient a la police minimale, « ... »
      // en fin, pour rester sur une ligne.
      TexteLivre := GetTexteLibelle('RULES-LAB_128') {%H-}+ ' : ' + WideUpperCase(WideString(GetTexteLibelle(PMetier.Livre, '', '', true))){%H-};
      if TailleTexte(TexteLivre, MinPolice) > (96 - DebutImgMetier) * 1.15 then
        begin
          while (Pos(' ', TexteLivre) > 0) and (TailleTexte(TexteLivre + '...', MinPolice) > (96 - DebutImgMetier) * 1.15) do
            TexteLivre := TrimRight(Copy(TexteLivre, 1, LastDelimiter(' ', TexteLivre) - 1));
          TexteLivre := TexteLivre + '...';
        end;
      PdfEcrit(PdfPage, DebutImgMetier, 96, 268, TexteLivre, MinPolice);
    end;

  // Tableau du schema d avance (attributs par niveau), colonne de gauche.
  procedure DessineSchemaAvance;
    var
      Path: String;
      IWidth, IHeight: dword;
      CWidth, cHeight: dword;
      Ind, Nv: Integer;
      Coord: TPDFCoord;
      PAttribut: StructureAttribut;
      PMetierAttribut: StructureMetierAttribut;
      PAvance: StructureMetierAvance;
    begin
      Ind := 0;
      For PAttribut in ListeAttribut do
        Begin
          Inc(Ind);
          if Ind <= 10 then
            begin
              Nv := 0;
              For PMetierAttribut in ListMetierAttribut do
                if (PMetierAttribut.CodeMetier = MetierEnCours) and (PMetierAttribut.CodeAttribut = PAttribut.CodeAttribut) then
                  begin
                    Nv := PMetierAttribut.NiveauMetier;
                    break;
                  end;
              // Comme WinMetier : seuls les reperes des niveaux de la carriere sont montres (une
              // variante comme Guild Engineer, niveau 2 seul, porte aussi ceux de son parent).
              if (Nv > 0) and (Nv >= NvMinMetier) and (Nv <= ChercheMaxMetierNiveau(MetierEnCours)) then
                begin
                  Path := CheminNiveauImageMetier(MetierEnCours, Nv);
                  PdfPage.SetColor(ColorToARGB(ColorList[Nv],0),false);
                  Coord.X := DebutImgMetier + ((Ind - 1.0) * TailleCellule);
                  // La ligne est comptee depuis le PREMIER niveau du metier, pas depuis 1.
                  Coord.Y := 261.15 - HautAttribut - ((Nv - NvMinMetier)*4.7);
                  PdfPage.DrawRect(Coord,TailleCellule,4.7,0,true,false,0);
                  // Le rectangle colore est toujours dessine ; l'icone seulement si elle existe.
                  if PdfImgNv[NV-1] >= 0 then
                    begin
                      GetImageSize(Path, IWidth, IHeight);
                      RedimensionneImage(IWidth, IHeight, TailleCellule, 4, CWidth, cHeight);
                      PdfPage.DrawImage(DebutImgMetier + ((Ind-0.75)*TailleCellule),Coord.Y, CWidth, cHeight, PdfImgNv[NV-1]);
                    end;
                  Coord.Y := 261.15 - HautAttribut + 4.7;
                  PdfPage.DrawRect(Coord,TailleCellule,4.7,0,true,false,0);
                  PdfPage.SetColor(clblack,false);
                end
              else if ChercheMaxMetierNiveau(MetierEnCours) = 0 then
                // V1/V2 : pas de niveaux, une seule ligne = le plafond d avances du livre.
                for PAvance in ListMetierAvance do
                  if (PAvance.CodeMetier = MetierEnCours) and (PAvance.CodeAttribut = PAttribut.CodeAttribut) then
                    begin
                      PdfTaillePolice(PdfPage, PdfFontValue, ConstPoliceCarlson, 9);
                      PdfCentre(PdfPage, DebutImgMetier + ((Ind-1)*TailleCellule), DebutImgMetier + (Ind*TailleCellule), 261.15 - HautAttribut + 1.15, '+' + IntToStr(PAvance.Plafond));
                      break;
                    end;
              PdfCentre(PdfPage,DebutImgMetier + ((Ind-1)*TailleCellule),DebutImgMetier + (ind*TailleCellule),267-HautAttribut,PAttribut.Resume);
            end;
            // Bas du tableau du schema d'avance : une ligne par niveau, la derniere etant
            // celle du niveau le plus haut de CE metier. C'est aussi le point d'ancrage de
            // l'image placee dessous (voir l'appel a DrawImage plus bas), donc le tableau
            // pousse la suite vers le bas quand il grandit.
            FinAttribut := 261.15 - HautAttribut - ((NbNiveauMetier - 1) * 4.7);
        end;

      // Traits horizontaux : une ligne d'entete plus un niveau, d'ou le +1. C'etait ecrit
      // "0 to 5", ce qui valait exactement 0 to 4+1 tant que toutes les carrieres avaient
      // quatre niveaux.
      For Ind := 0 to NbNiveauMetier + 1 do
        PdfPage.DrawLine(DebutImgMetier,270.7 - HautAttribut - (Ind * 4.75),DebutImgMetier + (TailleCellule*10),270.7 - HautAttribut - (Ind * 4.75),1);

      PdfTaillePolice(PdfPage, PdfFontBold, ConstPoliceCarlson+ConstPoliceGras, 9);
      // Traits verticaux : ils descendent jusqu'au dernier trait horizontal. Le 246.95 d'avant
      // etait 270.7 moins les cinq bandes de 4.75 d'une carriere a quatre niveaux.
      for Ind := 1 to 9 do
        PdfPage.DrawLine(DebutImgMetier + (Ind*Taillecellule),270.7 - HautAttribut - ((NbNiveauMetier + 1) * 4.75),DebutImgMetier + (Ind*TailleCellule),270.7-HautAttribut,1);
    end;

  // Rangees a sauter apres une ligne coupee. Les morceaux (2,6 mm) sont plus serres que les rangees :
  // sur une carriere a niveaux (rangee de 3,5 mm), 3 morceaux tiennent avec 1 rangee de plus
  // (ecart de 2,2 mm avec la suivante) et 4 morceaux avec 2.
  function RangeesPrises: Integer;
    begin
      if ChercheMaxMetierNiveau(MetierEnCours) = 0 then
        Result := PdfRangeesSupp
      else
        Result := (PdfRangeesSupp + 1) div 2;
    end;

  // Competences du niveau Nv (cadre et detail).
  procedure NiveauCompetences(Nv: Integer);
    var
      Coord: TPDFCoord;
      PMetierCompetence: StructureMetierCompetence;
      PCompetence: StructureCompetence;
      PAttribut: StructureAttribut;
      TexteCompetence: String;
      Trouve: Boolean;
      IndC: Integer;
      LimiteDroite: Real;
    begin
      // Carriere a niveaux : les talents sont a droite, la competence s arrete avant leur colonne.
      // V1/V2 (sans niveau) : toute la largeur du cadre.
      if ChercheMaxMetierNiveau(MetierEnCours) = 0 then
        LimiteDroite := DebutFeuille + LargeurFeuille - MargeDroite
      else
        LimiteDroite := DebutFeuille + DebutDetail + DebutTalent - 1;
      // COMPETENCE
      // rectangle
      Inc(NbLigne);
      PdfPage.SetColor($E0E0E0,false);
      Coord.X := DebutFeuille + DebutSous;
      Coord.Y := PdfPositionFeuille(DebutTexte,NbLigne,NbDetail)-0.5;
      PdfPage.DrawRect(Coord,LargeurFeuille - DebutSous - MargeDroite,4,0,true,false,0);
      PdfPage.SetColor(ClBlack,false);
      PdfTaillePolice(PdfPage, PdfFontBold, ConstPoliceCarlson+ConstPoliceGras, 10);
      PdfEcrit(PdfPage,DebutFeuille + DebutSous, 999, PdfPositionFeuille(DebutTexte,NbLigne,NbDetail) + 0.5, GetTexteLibelle('RULES-LAB_009')+' : ',MinPolice);

      // détail compétences
      IndDetail := 0;
      DecDetail := 0;

      For PMetierCompetence in ListMetierCompetence do
        if (PMetierCompetence.CodeMetier = MetierEnCours) and (PMetierCompetence.NiveauMetier = Nv) then
          begin
            Inc(IndDetail);
            PCompetence := ChercheCompetence(PMetierCompetence.CodeCompetence);
            if PMetierCompetence.CodeCompetence = PMetier.CodeCompetence then
              PdfTaillePolice(PdfPage, PdfFontItalique, ConstPoliceCarlson, 9)
            else
              PdfTaillePolice(PdfPage, PdfFontValue, ConstPoliceCarlson+ConstPoliceItalique, 9);
            PAttribut := ChercheAttribut(PCompetence.CodeAttribut);
            if (PCompetence.Libelle = '') and (Pos('/', PMetierCompetence.CodeCompetence) > 0) then
              TexteCompetence := LibelleChoix(False, PMetierCompetence.CodeCompetence)
            else
              begin
                // Specialisation libre (V2 : « Academic Knowledge (Various) ») : famille + {Au choix},
                // comme les talents a etoile.
                TexteCompetence := FamilleAuChoix(PCompetence.Libelle, PCompetence.SpecLibre);
                // Pas de crochets vides quand la competence n a pas de caracteristique liee.
                if GetTexteLibelle(PAttribut.Resume) <> '' then
                  TexteCompetence := TexteCompetence + ' ['+GetTexteLibelle(PAttribut.Resume)+']';
              end;
            Trouve          := false;
            for IndC := 0 to ListPage.count-1 do
              if ListPage[IndC] = PCompetence.CodeCompetence then
                begin
                  Trouve := true;
                  Break;
                end;

            if not trouve then
              TexteCompetence := TexteCompetence +' *';

            // Une competence trop longue est reduite puis, en mode liste, passe a la ligne.
            PdfEcrit(PdfPage,DebutFeuille + DecDetail + DebutDetail, DecDetail + LimiteDroite,PdfPositionFeuille(DebutTexte,NbLigne,IndDetail+NbDetail), '¤ '+TexteCompetence,MinPolice);
            Inc(IndDetail, RangeesPrises);   // ligne coupee : les suivantes descendent d autant
            Maxdetail := IndDetail;
          end;
    end;

  // Talents du niveau Nv.
  procedure NiveauTalents(Nv: Integer);
    var
      PMetierTalent: StructureMetierTalent;
      TexteTal: String;
    begin
      // TALENT
      PdfTaillePolice(PdfPage, PdfFontBold, ConstPoliceCarlson+ConstPoliceGras, 10);
      PdfEcrit(PdfPage,DebutFeuille + DebutSous + DebutTalent, 999, PdfPositionFeuille(DebutTexte,NbLigne,NbDetail) + 0.5, GetTexteLibelle('RULES-LAB_007')+' : ',MinPolice);

      // détail talents
      IndDetail := 0;
      DecDetail := 0;

      PdfTaillePolice(PdfPage, PdfFontValue, ConstPoliceCarlson, 9);
      For PMetierTalent in ListMetierTalent do
        if (PMetierTalent.CodeMetier = MetierEnCours) and ((Nv = 0) or (PMetierTalent.NiveauMetier = Nv)) then
          begin
            Inc(IndDetail);
            Inc(TotalTalent);
            TexteTal := LibelleTalentCarriere(PMetierTalent.CodeTalent);
            PdfEcrit(PdfPage,DebutFeuille + DecDetail + DebutDetail + DebutTalent, DebutFeuille + DecDetail + LargeurFeuille - MargeDroite, PdfPositionFeuille(DebutTexte,NbLigne,IndDetail+NbDetail), '¤ '+TexteTal,MinPolice);
            Inc(IndDetail, RangeesPrises);   // ligne coupee : les suivantes descendent d autant
          end;
      if IndDetail > MaxDetail then
        MaxDetail := IndDetail;
      NbDetail := NbDetail + MaxDetail;
    end;

  // Premier bloc de la 2e colonne d equipement ; 0 = une seule colonne (6 lignes ou moins, ou un
  // seul bloc). Un bloc (choix, ensemble, objet seul) n est jamais coupe.
  function CoupeColonnes(const Tailles: array of Integer): Integer;
    var
      I, Total, Cumul, Haut, Mieux: Integer;
    begin
      Result := 0;
      Total := 0;
      for I := 0 to High(Tailles) do
        Inc(Total, Tailles[I]);
      if Total <= 6 then Exit;
      Cumul := 0;
      Mieux := Total;
      for I := 1 to High(Tailles) do
        begin
          Inc(Cumul, Tailles[I-1]);
          Haut := Cumul;
          if Total - Cumul > Haut then Haut := Total - Cumul;
          if Haut < Mieux then
            begin
              Mieux := Haut;
              Result := I;
            end;
        end;
    end;

  // Equipement du niveau Nv.
  procedure NiveauEquipements(Nv: Integer);
    var
      Coord: TPDFCoord;
      PMetierEquipement: StructureMetierEquipement;
      PArme: StructureArme;
      PArmure: StructureArmure;
      PTrapping: StructureTrapping;
      StringEquip: TStringList;
      StringType: TStringList;
      LigneEquip: String;
      LigneType: String;
      LigneIndice: Integer;
      Decalage: String;
      Qualite: String;
      Equipement: String;
      LibDivers: String;
      Lignes: TStringList;           // lignes a ecrire ; Objects <> nil : jusqu au bord de page
      Tailles: array of Integer;     // nombre de lignes de chaque bloc
      Debut, Coupe, Bloc, I, J, HautGauche: Integer;
      ModeListeAvant: Boolean;
      XMin, XMax: Real;

      procedure Ajoute(const Texte: String; Large: Boolean);
        begin
          Lignes.AddObject(Texte, TObject(PtrInt(Ord(Large))));
        end;

    begin
      // Equipement
      Inc(NbLigne);
      PdfPage.SetColor($E0E0E0,false);
      Coord.X := DebutFeuille + DebutSous;
      Coord.Y := PdfPositionFeuille(DebutTexte,NbLigne,NbDetail)-0.5;
      PdfPage.DrawRect(Coord,LargeurFeuille - DebutSous - MargeDroite,4,0,true,false,0);
      PdfPage.SetColor(ClBlack,false);
      PdfTaillePolice(PdfPage, PdfFontBold, ConstPoliceCarlson+ConstPoliceGras, 10);
      PdfEcrit(PdfPage,DebutFeuille + DebutSous, 999, PdfPositionFeuille(DebutTexte,NbLigne,NbDetail) + 0.5, GetTexteLibelle('RULES-LAB_013')+' : ',MinPolice);

      // détail Equipements
      IndDetail   := 0;
      DecDetail   := 0;
      PdfTaillePolice(PdfPage, PdfFontValue, ConstPoliceCarlson, 9);

      Lignes := TStringList.Create;
      Tailles := nil;
      For PMetierEquipement in ListMetierEquipement do
        if (PMetierEquipement.CodeMetier = MetierEnCours) and ((Nv = 0) or (PMetierEquipement.NiveauMetier = Nv)) then
          begin
            Debut := Lignes.Count;
            StringEquip := TStringList.Create;
            StringType  := TStringList.Create;

            if EstEnsemble(PMetierEquipement.Equipement) then
              begin
                // ensemble : "A+B" acquis en meme temps, pas un choix - a ne pas
                // decouper par SeparateurMulti (CONTEXT.md, chantier equipement/
                // avancement), sinon les deux codes restent colles et disparaissent
                // silencieusement plus bas (aucun InList ne les reconnait).
                DecoupeEquipement(PMetierEquipement.Equipement, SeparateurEnsemble, StringEquip);
                DecoupeEquipement(PMetierEquipement.TypeEquipement, SeparateurEnsemble, StringType);
                Ajoute('¤ '+ConstArbreEnsemble, False);
                Decalage := '     -';
              end
            else
              begin
                DecoupeEquipement(PMetierEquipement.Equipement, SeparateurMulti, StringEquip);
                DecoupeEquipement(PMetierEquipement.TypeEquipement, SeparateurMulti, StringType);

                if StringEquip.Count > 1 then
                  begin
                    Ajoute('¤ '+ConstArbreAuChoix, False);
                    Decalage := '     -';
                  end
                else
                  Decalage := '¤';
              end;

            LigneIndice := 0;
            For LigneEquip in StringEquip do
              begin
                // branche « A+B » d'un choix (un ensemble seul est deja decoupe ci-dessus)
                if Pos(SeparateurEnsemble, LigneEquip) > 0 then
                  begin
                    if PMetierEquipement.QuantiteListe <> '' then
                      Qualite := QuantiteTexteDeBranche(PMetierEquipement.QuantiteListe, LigneIndice)
                    else
                      Qualite := IntToStr(PMetierEquipement.Quantite);
                    Inc(LigneIndice);
                    Inc(TotalEquip);
                    Ajoute(Decalage+' '+LibelleEquipementQuantite(LigneEquip, Qualite, LigneType), True);
                    Continue;
                  end;
                Qualite    := '';
                Equipement := LigneEquip;
                if (Pos(EquipementQualite, Equipement) > 0) then
                  begin
                    Qualite    := ' '+EquipementQualite;
                    Equipement := Trim(ExtractStringBefore(LigneEquip,EquipementQualite));
                  end;
                // quantite de la branche (« 2/1/1 »), sinon celle de l item, comme dans WinMetier
                if PMetierEquipement.QuantiteListe <> '' then
                  Qualite := Qualite + QuantiteSuffixe(QuantiteDeBranche(PMetierEquipement.QuantiteListe, LigneIndice))
                else
                  Qualite := Qualite + QuantiteSuffixe(PMetierEquipement.Quantite);
                LigneType := StringType[LigneIndice];
                Inc(LigneIndice);
                if InList(LigneType,TypeEquipMetierArme) then
                    begin
                      PArme   := ChercheArme(Equipement);
                      if (PArme.CodeArme <> '') and (pos(ValeurGenerique, PArme.CodeArme) = 0) then
                        Inc(TotalEquip);
                      LibDivers := PArme.Libelle;
                      if LibDivers = '' then
                        begin
                          // code de competence de combat = une arme au choix de cette competence
                          if EstCodeCompetenceCombat(Equipement) then
                            LibDivers := LibelleChoix(False, Equipement) + ' ' + ConstArbreAuChoix
                          else
                            LibDivers := Equipement;
                        end;
                      Ajoute(Decalage+' '+LibDivers+Qualite, True);
                    end
                  else if LigneType = TypeEquipAR then
                    begin
                      Inc(TotalEquip);
                      PArmure := ChercheArmure(Equipement);
                      Ajoute(Decalage+' '+PArmure.Libelle+Qualite, False);
                    end
                  else if LigneType = TypeEquipDI then
                    begin
                      // Un code Divers peut etre un Trapping catalogue (RULES-TRAP_xxx) : on affiche son libelle.
                      PTrapping := ChercheTrapping(Equipement);
                      if PTrapping.CodeTrapping <> '' then
                        LibDivers := PTrapping.Libelle
                      else
                        begin
                          LibDivers := LibelleEquipementV1(Equipement);
                          // « RULES-TRAP_xxx (precision) » : libelle du trapping, puis la precision
                          if (Pos('RULES-TRAP_', Equipement) = 1) and (Pos(' (', Equipement) > 0) then
                            begin
                              PTrapping := ChercheTrapping(Copy(Equipement, 1, Pos(' (', Equipement) - 1));
                              if PTrapping.CodeTrapping <> '' then
                                LibDivers := PTrapping.Libelle + Copy(Equipement, Pos(' (', Equipement), MaxInt);
                            end;
                        end;
                      Ajoute(Decalage+' '+LibDivers+Qualite, False);
                    end;
                end;
              StringEquip.free;
              StringType.Free;
              if Lignes.Count > Debut then
                begin
                  SetLength(Tailles, Length(Tailles) + 1);
                  Tailles[High(Tailles)] := Lignes.Count - Debut;
                end;
            end;

      // Carriere a niveaux de plus de 6 lignes : deux colonnes, alignees sur competences et talents.
      Coupe := 0;
      if Nv > 0 then
        Coupe := CoupeColonnes(Tailles);
      ModeListeAvant := PdfModeListe;
      if Coupe > 0 then
        PdfModeListe := true;
      HautGauche := 0;
      I := 0;
      for Bloc := 0 to High(Tailles) do
        begin
          if (Coupe > 0) and (Bloc = Coupe) then
            begin
              HautGauche := IndDetail;
              IndDetail := 0;
            end;
          for J := 1 to Tailles[Bloc] do
            begin
              Inc(IndDetail);
              XMin := DebutFeuille + DebutDetail;
              if Coupe = 0 then
                begin
                  if Lignes.Objects[I] <> nil then
                    XMax := 999
                  else
                    XMax := DebutFeuille + 110;
                end
              else if Bloc < Coupe then
                XMax := DebutFeuille + DebutDetail + DebutTalent - 1
              else
                begin
                  XMin := XMin + DebutTalent;
                  XMax := DebutFeuille + LargeurFeuille - MargeDroite;
                end;
              PdfEcrit(PdfPage, XMin, XMax, PdfPositionFeuille(DebutTexte,NbLigne,IndDetail+NbDetail), Lignes[I],MinPolice);
              if Coupe > 0 then
                Inc(IndDetail, RangeesPrises)
              else
                Inc(IndDetail, PdfRangeesSupp);
              Inc(I);
            end;
        end;
      if HautGauche > IndDetail then
        IndDetail := HautGauche;
      PdfModeListe := ModeListeAvant;
      Lignes.Free;
    end;

  // V1/V2 : carrieres d'origine (Entrees = True, calcul inverse de <ExitCodes>) ou carrieres
  // qui suivent. Le livre est ajoute entre parentheses sauf pour le Rulebook.
  procedure ChargeLiens(Entrees: Boolean; Lignes: TStringList);
    var
      PSortie: StructureMetierSortie;
      PLien: StructureMetier;
      Code, Lib, Liv: String;
      I: Integer;
    begin
      for PSortie in ListMetierSortie do
        begin
          if Entrees then
            begin
              if PSortie.CodeSortie <> MetierEnCours then Continue;
              Code := PSortie.CodeMetier;
            end
          else
            begin
              if PSortie.CodeMetier <> MetierEnCours then Continue;
              Code := PSortie.CodeSortie;
            end;
          PLien := ChercheMetier(Code);
          Lib := PLien.Libelle;
          Liv := '';
          if RechercheTrouve then
            begin
              if (PLien.Livre <> '') and (Pos('RULESBOOK', UpperCase(PLien.Livre)) = 0) then
                Liv := GetTexteLibelle(PLien.Livre, '', '', true);
            end
          else
            begin
              // Carriere citee sans fiche : nom deduit du code (RULES-WORK_PIT_FIGHTER -> Pit Fighter),
              // pas de livre invente.
              Lib := LowerCase(StringReplace(CodeSansLivre(Code), '_', ' ', [rfReplaceAll]));
              if Pos(' ', Lib) > 0 then
                Lib := Copy(Lib, Pos(' ', Lib) + 1, MaxInt);
              for I := 1 to Length(Lib) do
                if (I = 1) or (Lib[I - 1] = ' ') then
                  Lib[I] := UpCase(Lib[I]);
            end;
          // Le libelle d un livre non officiel commence par « (F) » : on l enleve pour ne pas
          // obtenir « ((F) Livre) ».
          if Copy(Liv, 1, 4) = '(F) ' then
            Liv := Copy(Liv, 5, MaxInt);
          if Liv <> '' then
            Lib := Lib + #9 + Liv;   // mis en forme par BandeLiens
          if Lignes.IndexOf(Lib) < 0 then
            Lignes.Add(Lib);
        end;
    end;

  // V1/V2 : libelles des talents de la carriere (famille a etoile et choix A/B inclus), une ligne chacun.
  procedure ChargeTalentsListe(Lignes: TStringList);
    var
      PMetierTalent: StructureMetierTalent;
      Texte: String;
    begin
      for PMetierTalent in ListMetierTalent do
        if PMetierTalent.CodeMetier = MetierEnCours then
          begin
            Texte := LibelleTalentCarriere(PMetierTalent.CodeTalent);
            Lignes.Add(Texte);
          end;
    end;

  // Bande grise + lignes, dans la colonne de droite, a la suite des competences (meme mise en
  // page que NiveauCompetences).
  procedure BandeLiens(Titre: String; Lignes: TStringList; Compacte: Boolean = False);
    var
      Coord: TPDFCoord;
      I, Supp, Rang, P, K: Integer;
      Y0: Real;
      Livres: TStringList;
      Liv, Nom: String;

    // « Carriere (Livre) » ; sans livre, le nom seul
    function LigneAvecLivre(const S: String): String;
      begin
        if Pos(#9, S) = 0 then
          Exit(S);
        Result := StringReplace(S, #9, ' (', []) + ')';
      end;

    begin
      if Lignes.Count = 0 then Exit;
      Inc(NbLigne);
      PdfPage.SetColor($E0E0E0,false);
      Coord.X := DebutFeuille + DebutSous;
      Coord.Y := PdfPositionFeuille(DebutTexte,NbLigne,NbDetail)-0.5;
      PdfPage.DrawRect(Coord,LargeurFeuille - DebutSous - MargeDroite,4,0,true,false,0);
      PdfPage.SetColor(ClBlack,false);
      PdfTaillePolice(PdfPage, PdfFontBold, ConstPoliceCarlson+ConstPoliceGras, 10);
      PdfEcrit(PdfPage,DebutFeuille + DebutSous, 999, PdfPositionFeuille(DebutTexte,NbLigne,NbDetail) + 0.5, Titre + ' : ',MinPolice);
      PdfTaillePolice(PdfPage, PdfFontValue, ConstPoliceCarlson+ConstPoliceItalique, 9);
      Supp := 0;   // rangees prises en plus par les lignes coupees
      if Compacte then
        begin
          // liste trop haute pour la page : un paragraphe par livre (Rulebook d abord, sans titre)
          PdfTaillePolice(PdfPage, PdfFontValue, ConstPoliceCarlson+ConstPoliceItalique, 7);
          Y0 := PdfPositionFeuille(DebutTexte,NbLigne,1+NbDetail) + 0.5;
          Livres := TStringList.Create;
          try
            for I := 0 to Lignes.Count - 1 do
              begin
                P := Pos(#9, Lignes[I]);
                if P = 0 then
                  begin Liv := ''; Nom := Lignes[I]; end
                else
                  begin Liv := Copy(Lignes[I], P+1, MaxInt); Nom := Copy(Lignes[I], 1, P-1); end;
                K := Livres.IndexOfName(Liv + ' ');
                if K < 0 then
                  Livres.Add(Liv + ' =' + Nom)
                else
                  Livres[K] := Livres[K] + ', ' + Nom;
              end;
            Rang := 0;
            for I := 0 to Livres.Count - 1 do
              begin
                Liv := Trim(Livres.Names[I]);
                Nom := Livres.ValueFromIndex[I];
                if Liv <> '' then
                  Nom := Liv + ' : ' + Nom;
                PdfEcrit(PdfPage, DebutFeuille + DebutDetail, DebutFeuille + LargeurFeuille - MargeDroite, Y0 - Rang * 2.7, '¤ '+Nom, MinPolice);
                Inc(Rang, 1 + PdfRangeesSupp);
              end;
          finally
            Livres.Free;
          end;
          NbDetail := NbDetail + Ceil(Rang * 2.7 / PasDetail);
          Exit;
        end;
      for I := 0 to Lignes.Count - 1 do
        begin
          PdfEcrit(PdfPage,DebutFeuille + DebutDetail, DebutFeuille + LargeurFeuille - MargeDroite, PdfPositionFeuille(DebutTexte,NbLigne,I+1+Supp+NbDetail), '¤ '+LigneAvecLivre(Lignes[I]),MinPolice);
          Inc(Supp, PdfRangeesSupp);
        end;
      NbDetail := NbDetail + Lignes.Count + Supp;
    end;

  // TOW : carriere lue dans TowCarrieresCache (les listes V1 a V5 sont vides en TOW). Faux si absente.
  function TrouveCarriereTow(out C: TTowCarriere): Boolean;
    var
      I: Integer;
      Cache: TTowCarrieres;
    begin
      Result := False;
      Cache := TowCarrieresCache;
      for I := 0 to High(Cache) do
        if Cache[I].Code = MetierEnCours then
          begin
            C := Cache[I];
            Result := True;
            Exit;
          end;
    end;

  // TOW : une * dans la case des 3 caracteristiques favorisees de la carriere, sous l en-tete du tableau.
  procedure MarqueFavorisTow;
    var
      C: TTowCarriere;
      PAttribut: StructureAttribut;
      Ind, K: Integer;
    begin
      if not TrouveCarriereTow(C) then Exit;
      PdfPage.SetColor(clBlack,false);
      PdfTaillePolice(PdfPage, PdfFontValue, ConstPoliceCarlson, 9);
      Ind := 0;
      for PAttribut in ListeAttribut do
        begin
          Inc(Ind);
          if Ind > 10 then Break;
          for K := 0 to High(C.Favoris) do
            if C.Favoris[K] = PAttribut.CodeAttribut then
              PdfCentre(PdfPage, DebutImgMetier + ((Ind-1)*TailleCellule), DebutImgMetier + (Ind*TailleCellule), 261.15 - HautAttribut + 1.15, '*');
        end;
    end;

  // TOW : bande grise + lignes. Une ligne commencant par « ~ » est un sous-choix (retrait, tiret).
  procedure BandeTow(Titre: String; Lignes: TStringList);
    var
      Coord: TPDFCoord;
      I: Integer;
    begin
      if Lignes.Count = 0 then Exit;
      Inc(NbLigne);
      PdfPage.SetColor($E0E0E0,false);
      Coord.X := DebutFeuille + DebutSous;
      Coord.Y := PdfPositionFeuille(DebutTexte,NbLigne,NbDetail)-0.5;
      PdfPage.DrawRect(Coord,LargeurFeuille - DebutSous - MargeDroite,4,0,true,false,0);
      PdfPage.SetColor(ClBlack,false);
      PdfTaillePolice(PdfPage, PdfFontBold, ConstPoliceCarlson+ConstPoliceGras, 10);
      PdfEcrit(PdfPage,DebutFeuille + DebutSous, 999, PdfPositionFeuille(DebutTexte,NbLigne,NbDetail) + 0.5, Titre + ' : ',MinPolice);
      PdfTaillePolice(PdfPage, PdfFontValue, ConstPoliceCarlson+ConstPoliceItalique, 9);
      for I := 0 to Lignes.Count - 1 do
        if Copy(Lignes[I], 1, 1) = '~' then
          PdfEcrit(PdfPage,DebutFeuille + DebutDetail + 5, DebutFeuille + LargeurFeuille - MargeDroite, PdfPositionFeuille(DebutTexte,NbLigne,I+1+NbDetail), '- '+Copy(Lignes[I], 2, MaxInt),MinPolice)
        else
          PdfEcrit(PdfPage,DebutFeuille + DebutDetail, DebutFeuille + LargeurFeuille - MargeDroite, PdfPositionFeuille(DebutTexte,NbLigne,I+1+NbDetail), '¤ '+Lignes[I],MinPolice);
      NbDetail := NbDetail + Lignes.Count;
    end;

  // TOW : emplacements (un code = fixe ; plusieurs = « {Au choix} » puis les options en sous-lignes).
  procedure SlotsTow(Lignes: TStringList; const Slots: TTowSlots);
    var
      S, J: Integer;
    begin
      for S := 0 to High(Slots) do
        if Length(Slots[S]) = 1 then
          Lignes.Add(TowLibelleDe(Slots[S][0]))
        else
          begin
            Lignes.Add(ConstArbreAuChoix);
            for J := 0 to High(Slots[S]) do
              Lignes.Add('~' + TowLibelleDe(Slots[S][J]));
          end;
    end;

  // TOW : colonne de droite = origines et plages de d100, statut, competences, lores, talent de carriere,
  // contacts, equipement, atouts (memes donnees que WinMetier, ChargeMetierTow).
  procedure DessineTow;
    var
      C: TTowCarriere;
      Origines: TTowOrigines;
      L: TStringList;
      I, K: Integer;
      Pl: String;
    begin
      PdfPage.DrawImage(DebutFeuille - 2, 15, LargeurFeuille, 260, PdfImgFeuille);
      NbLigne    := 0;
      NbDetail   := 0;
      DebutTexte := 265;
      if not TrouveCarriereTow(C) then Exit;
      Origines := TowOriginesCache;
      L := TStringList.Create;
      try
        for I := 0 to High(Origines) do
          if TowCarriereAdmise(C, Origines[I].Code) then
            begin
              Pl := '';
              for K := 0 to High(C.Plages) do
                if (C.Plages[K].Origine = Origines[I].Code) and (C.Plages[K].De > 0) then
                  begin
                    if C.Plages[K].De = C.Plages[K].A then
                      Pl := ' : ' + IntToStr(C.Plages[K].De)
                    else
                      Pl := ' : ' + IntToStr(C.Plages[K].De) + '-' + IntToStr(C.Plages[K].A);
                  end;
              L.Add(Origines[I].Libelle + Pl);
            end;
        BandeTow(ConstArbreRacepossible, L);

        L.Clear;
        L.Add(C.Status);
        BandeTow('Status', L);

        L.Clear;
        L.Add(IntToStr(C.CompNb) + ' x ' + ConstArbreAuChoix + ' (+1)');
        for K := 0 to High(C.CompChoix) do
          L.Add('~' + TowLibelleDe(C.CompChoix[K]));
        BandeTow(ConstArbreCompetence, L);

        L.Clear;
        SlotsTow(L, C.LoreSlots);
        BandeTow('Lores', L);

        L.Clear;
        if C.TalentCarriere <> '' then
          L.Add(C.TalentCarriere);
        BandeTow(ConstArbreTalent, L);

        L.Clear;
        for K := 0 to High(C.Familles) do
          L.Add(TowLibelleDe(C.Familles[K]));
        BandeTow(GetTexteLibelle('RULES-MESS_141'), L);

        L.Clear;
        SlotsTow(L, C.TrappingSlots);
        BandeTow(ConstArbreEquipement, L);

        L.Clear;
        SlotsTow(L, C.AssetSlots);
        BandeTow(GetTexteLibelle('RULES-MESS_140'), L);
      finally
        L.Free;
      end;
    end;

  // TOW : encadre du bas = texte du talent de carriere, coupe a ~70 caracteres par ligne.
  procedure DessineInfosBasTow;
    var
      C: TTowCarriere;
      Texte, Ligne, Mot: String;
      Mots, L: TStringList;
      I: Integer;
      Coord: TPDFCoord;
    begin
      if not TrouveCarriereTow(C) then Exit;
      if C.TalentCarriere = '' then Exit;
      Texte := C.TalentCarriereTexte;
      if Texte = '' then
        Texte := TowExplicationDe('CAREER-TALENT:' + C.Code);
      L := TStringList.Create;
      Mots := TStringList.Create;
      try
        Mots.Delimiter := ' ';
        Mots.StrictDelimiter := True;
        Mots.DelimitedText := StringReplace(StringReplace(Texte, #13, ' ', [rfReplaceAll]), #10, ' ', [rfReplaceAll]);
        Ligne := '¤' + C.TalentCarriere + ' :';
        for I := 0 to Mots.Count - 1 do
          begin
            Mot := Mots[I];
            if Mot = '' then Continue;
            if Length(Ligne) + Length(Mot) + 1 > 70 then
              begin
                L.Add(Ligne);
                Ligne := Mot;
              end
            else
              Ligne := Ligne + ' ' + Mot;
          end;
        L.Add(Ligne);
        PdfPage.DrawImage(DebutImgMetier-2, 15, 90, (L.Count + 1) * 4, PdfImgFeuille);
        PdfPage.SetColor(clBlack,false);
        PdfTaillePolice(PdfPage, PdfFontValue, ConstPoliceCarlson, 9);
        for I := 0 to L.Count - 1 do
          PdfEcrit(PdfPage,DebutImgMetier+2, MaxTailleDetail, 20+(L.Count-1-I)*4, L[I],MinPolice);
        PdfPage.SetColor($E0E0E0,false);
        Coord.X := DebutImgMetier + 1;
        Coord.Y := 19+L.Count*4;
        PdfPage.DrawRect(Coord, MaxTailleDetail - DebutImgMetier - 15,4,0,true,false,0);
        PdfPage.SetColor(clBlack,false);
        PdfTaillePolice(PdfPage, PdfFontBold, ConstPoliceCarlson+ConstPoliceGras, 10);
        PdfEcrit(PdfPage,DebutImgMetier+2, MaxTailleDetail, 20+L.Count*4, GetTexteLibelle('RULES-LAB_007'),MinPolice);
        NbDetail := L.Count + 2;
      finally
        Mots.Free;
        L.Free;
      end;
    end;

  // Carriere a niveaux trop haute pour le cadre : interligne resserre. Les rangees sont comptees
  // sans les lignes coupees ; 18 = ligne la plus basse admise.
  procedure AjustePasDetail;
    var
      Nv, NbL, NbD, NbComp, NbTal: Integer;
      PComp: StructureMetierCompetence;
      PTal: StructureMetierTalent;
      PEquip: StructureMetierEquipement;
      Liste: TStringList;
      Tailles: array of Integer;
      I, Coupe, Gauche, Droite: Integer;
    begin
      PasDetail := 3.5;
      if ChercheMaxMetierNiveau(MetierEnCours) = 0 then Exit;
      NbL := 0;
      NbD := 0;
      Liste := TStringList.Create;
      try
        for Nv := NvMinMetier to ChercheMaxMetierNiveau(MetierEnCours) do
          begin
            NbComp := 0;
            NbTal  := 0;
            for PComp in ListMetierCompetence do
              if (PComp.CodeMetier = MetierEnCours) and (PComp.NiveauMetier = Nv) then Inc(NbComp);
            for PTal in ListMetierTalent do
              if (PTal.CodeMetier = MetierEnCours) and (PTal.NiveauMetier = Nv) then Inc(NbTal);
            if NbTal > NbComp then NbComp := NbTal;
            Inc(NbL, 3);
            Inc(NbD, NbComp + 1);
            Tailles := nil;
            for PEquip in ListMetierEquipement do
              if (PEquip.CodeMetier = MetierEnCours) and (PEquip.NiveauMetier = Nv) then
                begin
                  Liste.Clear;
                  if EstEnsemble(PEquip.Equipement) then
                    DecoupeEquipement(PEquip.Equipement, SeparateurEnsemble, Liste)
                  else
                    DecoupeEquipement(PEquip.Equipement, SeparateurMulti, Liste);
                  SetLength(Tailles, Length(Tailles) + 1);
                  Tailles[High(Tailles)] := Liste.Count + Ord(Liste.Count > 1);
                end;
            // equipement sur deux colonnes : la plus haute des deux compte
            Coupe := CoupeColonnes(Tailles);
            Gauche := 0;
            Droite := 0;
            for I := 0 to High(Tailles) do
              if (Coupe = 0) or (I < Coupe) then
                Inc(Gauche, Tailles[I])
              else
                Inc(Droite, Tailles[I]);
            if Droite > Gauche then Gauche := Droite;
            Inc(NbD, Gauche);
          end;
      finally
        Liste.Free;
      end;
      if (NbD > 0) and (265 - (NbL - 1) * 5.5 - NbD * 3.5 + 1 < 18) then
        PasDetail := (265 - (NbL - 1) * 5.5 + 1 - 18) / NbD;
    end;

  // Colonne de droite : une bande par niveau (libelle, salaire), puis competences, talents, equipement.
  procedure DessineNiveaux;
    var
      Path: String;
      IWidth, IHeight: dword;
      CWidth, cHeight: dword;
      Nv: Integer;
      Coord: TPDFCoord;
      PMetierNiveau: StructureMetierNiveau;
      LiensOrigine, LiensSuite: TStringList;
      Compacte: Boolean;
    begin
    Path             := CheminImagePdf(GetCurrentDir+ConstCheminPdfMetierAdvance);
    PdfPage.DrawImage(DebutFeuille - 2, 15, LargeurFeuille, 260, PdfImgFeuille);

    NbLigne := 0;
    NbDetail:= 0;
    DebutTexte := 265;
    // V1/V2 : carriere sans niveau. Une seule bande, les competences ; talents et equipement
    // sont deja dans l encadre du bas (DessineInfosBas).
    if ChercheMaxMetierNiveau(MetierEnCours) = 0 then
      begin
        PdfModeListe := true;   // lignes longues : coupees apres un « / », rangees decalees
        Inc(NbDetail);
        NiveauCompetences(1);
        // V1/V2 : les talents ne sont PAS a droite des competences (libelles longs et choix
        // multiples se chevauchent) mais dans leur propre bande dessous, puis la bande equipement.
        // Niveau 0 = tous les niveaux (le niveau saisi pour un equipement V1/V2 n est pas fiable).
        NbDetail := NbDetail + IndDetail;
        LiensOrigine := TStringList.Create;
        try
          ChargeTalentsListe(LiensOrigine);
          BandeLiens(GetTexteLibelle('RULES-LAB_007'), LiensOrigine);
        finally
          LiensOrigine.Free;
        end;
        NiveauEquipements(0);
        NbDetail := NbDetail + IndDetail;
        LiensOrigine := TStringList.Create;
        LiensSuite   := TStringList.Create;
        try
          ChargeLiens(True, LiensOrigine);
          ChargeLiens(False, LiensSuite);
          // les deux listes depassent le bas de la page : forme compacte, groupee par livre
          Compacte := PdfPositionFeuille(DebutTexte, NbLigne+2, NbDetail + LiensOrigine.Count + LiensSuite.Count) < 24;   // marge : noms longs sur deux rangees
          BandeLiens(GetTexteLibelle('RULES-LAB_703'), LiensOrigine, Compacte);
          BandeLiens(GetTexteLibelle('RULES-LAB_704'), LiensSuite, Compacte);
          if (PdfControleMetiers <> nil) and (PdfPositionFeuille(DebutTexte, NbLigne, NbDetail) < 17.5) then
            PdfControleMetiers.Add(Format('DEBORDE : %s (bas a %.1f mm)', [MetierEnCours, PdfPositionFeuille(DebutTexte, NbLigne, NbDetail)]));
        finally
          LiensOrigine.Free;
          LiensSuite.Free;
        end;
        PdfModeListe := false;
        Exit;
      end;
    // Depuis le premier niveau du metier : une carriere qui commence au 3 ne doit pas
    // afficher les icones des niveaux 1 et 2, qu'aucune bande ne suit.
    for Nv := NvMinMetier to ChercheMaxMetierNiveau(MetierEnCours) do
      begin
        Inc(NBDetail);
        Path := CheminNiveauImageMetier(MetierEnCours, Nv);
        if PdfImgNv[Nv-1] >= 0 then
          begin
            GetImageSize(Path, IWidth, IHeight);
            RedimensionneImage(IWidth, IHeight, 5, 5, CWidth, cHeight);
            PdfPage.DrawImage(DebutFeuille + 5 ,PdfPositionFeuille(DebutTexte,NbLigne,NbDetail) - 1, CWidth, cHeight, PdfImgNv[Nv-1]);
          end;
        for PMetierNiveau in ListMetierNiveau do
          if (PMetierNiveau.CodeMetier = Metierencours) and (PMetierNiveau.NiveauMetier = Nv) then
            begin
              // rectangle
              PdfPage.SetColor(ColorToARGB(ColorList[Nv],0),false);
              Coord.X := DebutFeuille + 11;
              Coord.Y := PdfPositionFeuille(DebutTexte,NbLigne,NbDetail) - 1;
              PdfPage.DrawRect(Coord,LargeurFeuille - MargeDroite -11 ,5,0,true,false,0);

              // libellé niveau et salaire
              PdfPage.SetColor(clBlack,false);
              PdfTaillePolice(PdfPage, PdfFontBold, ConstPoliceCarlson+ConstPoliceGras, 10);
              // borne avant le salaire : un libelle long passe sur deux lignes
              PdfEcrit(PdfPage,DebutFeuille + 12, DebutFeuille + 74, PdfPositionFeuille(DebutTexte,NbLigne,NbDetail) + 0.5, PMetierNiveau.Libelle,MinPolice);
              // Prefixe RULES- ajoute le 12/09/2026 - meme correctif que pdfpersonnage.pas, voir
              // son commentaire (CONTEXT.md 2.49/2.61).
              PdfEcrit(PdfPage,DebutFeuille + 75, 999, PdfPositionFeuille(DebutTexte,NbLigne,NbDetail) + 0.5, GetTexteLibelle('RULES-' + PMetierNiveau.SalaireMetier, '', ' '),MinPolice);

              PdfModeListe := true;    // colonnes etroites : retour a la ligne
              NiveauCompetences(Nv);
              NiveauTalents(Nv);
              PdfModeListe := false;
              NiveauEquipements(Nv);

    NbDetail := NbDetail + IndDetail;
    Inc(NbLigne);
            end;
      end;
    end;

  // Ligne d arme/armure de l encadre du bas : TexteLigneArme/Armure separent les champs par '|'
  // (usage ecran) ; sur le PDF on imprime « Nom : champ, champ, champ ».
  function LigneEquipLisible(const S: String): String;
    var
      P: Integer;
      Nom, Reste: String;
    begin
      P := Pos('|', S);
      if P = 0 then
        Exit(S);
      Nom   := Trim(Copy(S, 1, P - 1));
      Reste := Copy(S, P + 1, Length(S));
      if (Nom <> '') and (Nom[Length(Nom)] = ':') then
        Nom := Trim(Copy(Nom, 1, Length(Nom) - 1));
      Result := Nom + ' : ' + StringReplace(Reste, '|', ', ', [rfReplaceAll]);
    end;

  // Encadre du bas de page : adaptations, talents puis equipement de toute la carriere.
  procedure DessineInfosBas;
    var
      Ind: Integer;
      Coord: TPDFCoord;
      PMetierTalent: StructureMetierTalent;
      PTalent: StructureTalent;
      PMetierEquipement: StructureMetierEquipement;
      PArme: StructureArme;
      PArmure: StructureArmure;
      StringEquip: TStringList;
      StringType: TStringList;
      LigneEquip: String;
      LigneType: String;
      LigneIndice: Integer;
      Equipement: String;
      DernierTalent: Integer;
      LignesAdapt: TStringList;
      AvecTalent: Boolean;
      TexteTalent: String;
      PosPoint: Integer;
      NbLongues: Integer;

    // Ligne de detail d equipement ; trois morceaux ne tiennent pas dans une rangee : deux.
    procedure LigneDetail(const Texte: String);
      var
        Y: Single;
      begin
        Inc(NbDetail);
        Y := 20+(NbDetail-1)*4;
        if PdfTroisLignes(DebutImgMetier+2, MaxTailleDetail, Texte, MinPolice) then
          begin
            Inc(NbDetail);
            Y := Y + 4.4;          // en mode liste les morceaux descendent de 2,6 en 2,6
            PdfModeListe := true;
          end;
        PdfEcrit(PdfPage,DebutImgMetier+2, MaxTailleDetail, Y, Texte, MinPolice);
        PdfModeListe := false;
      end;

    // Ligne de talent de l encadre : une seule rangee ; trop longue (longs choix « A / B / ... »),
    // coupee au dernier mot qui tient, « ... » en fin (la liste complete est dans la colonne de droite).
    procedure LigneTalent(Texte: String);
      var
        Large: Single;
      begin
        Large := (94 - DebutImgMetier - 2) * 1.15;
        if TailleTexte(Texte, MinPolice) > Large then
          begin
            while (Pos(' ', Texte) > 0) and (TailleTexte(Texte + '...', MinPolice) > Large) do
              Texte := TrimRight(Copy(Texte, 1, LastDelimiter(' ', Texte) - 1));
            Texte := Texte + '...';
          end;
        PdfEcrit(PdfPage,DebutImgMetier+2, MaxTailleDetail, 20+(NbDetail-1)*4, Texte, MinPolice);
      end;

    begin
      // V1/V2 (carriere sans niveau) : NiveauTalents et NiveauEquipements ne sont pas appeles, les
      // totaux sont donc a zero alors que l encadre imprime tous les talents et l equipement de la
      // carriere. On compte ici les memes lignes que la boucle d impression plus bas, sinon le fond
      // reste trop petit (vu sur CCOMP_CARE_ABBOT).
      if ChercheMaxMetierNiveau(MetierEnCours) = 0 then
        begin
          TotalTalent := 0;
          TotalEquip  := 0;
          for PMetierTalent in ListMetierTalent do
            if PMetierTalent.CodeMetier = MetierEnCours then
              Inc(TotalTalent);
          for PMetierEquipement in ListMetierEquipement do
            if PMetierEquipement.CodeMetier = MetierEnCours then
              begin
                StringEquip := TStringList.Create;
                StringType  := TStringList.Create;
                DecoupeEquipement(PMetierEquipement.Equipement, SeparateurMulti, StringEquip);
                DecoupeEquipement(PMetierEquipement.TypeEquipement, SeparateurMulti, StringType);
                for LigneIndice := 0 to StringEquip.Count - 1 do
                  begin
                    LigneType  := StringType[LigneIndice];
                    Equipement := Trim(ExtractStringBefore(StringEquip[LigneIndice],EquipementQualite));
                    if InList(LigneType,TypeEquipMetierArme) then
                      begin
                        PArme := ChercheArme(Equipement);
                        if (PArme.CodeArme <> '') and (Pos(ValeurGenerique,PArme.CodeArme) = 0) then
                          Inc(TotalEquip);
                      end
                    else if LigneType = TypeEquipAR then
                      Inc(TotalEquip);
                  end;
                StringEquip.Free;
                StringType.Free;
              end;
        end;
      // dessin fond info complémentaires
      If TotalTalent > 0 then
        Totaltalent := Totaltalent + 1;
      If TotalEquip > 0 then
        TotalEquip := TotalEquip + 1;
      // Adapting Careers : en bas du pave de droite (les lignes montent depuis y=20)
      LignesAdapt := TStringList.Create;
      PdfLignesAdaptation(MetierEnCours, LignesAdapt);
      // V1 : les talents n existent pas, ni leur en-tete ni leur liste dans l encadre du bas.
      AvecTalent := ValVersion <> 'WFRP1';
      if not AvecTalent then
        begin
          TotalTalent := 0;
          // Rien a mettre dans l encadre : pas d equipement chiffre, pas d adaptation.
          if (TotalEquip = 0) and (LignesAdapt.Count = 0) then
            begin
              LignesAdapt.Free;
              NbDetail := 0;
              Exit;
            end;
        end;
      // rangees en plus des lignes d equipement longues, pour la hauteur du fond
      NbLongues := 0;
      PdfTaillePolice(PdfPage, PdfFontValue, ConstPoliceCarlson, 9);
      for PMetierEquipement in ListMetierEquipement do
        if PMetierEquipement.CodeMetier = MetierEnCours then
          begin
            StringEquip := TStringList.Create;
            StringType  := TStringList.Create;
            DecoupeEquipement(PMetierEquipement.Equipement, SeparateurMulti, StringEquip);
            DecoupeEquipement(PMetierEquipement.TypeEquipement, SeparateurMulti, StringType);
            for LigneIndice := 0 to StringEquip.Count - 1 do
              begin
                LigneType  := StringType[LigneIndice];
                Equipement := Trim(ExtractStringBefore(StringEquip[LigneIndice],EquipementQualite));
                TexteTalent := '';
                if InList(LigneType,TypeEquipMetierArme) then
                  begin
                    PArme := ChercheArme(Equipement);
                    if (PArme.CodeArme <> '') and (Pos(ValeurGenerique,PArme.CodeArme) = 0) then
                      TexteTalent := '¤'+LigneEquipLisible(TexteLigneArme(PArme));
                  end
                else if LigneType = TypeEquipAR then
                  begin
                    PArmure := ChercheArmure(Equipement);
                    TexteTalent := '¤'+LigneEquipLisible(TexteLigneArmure(PArmure));
                  end;
                if (TexteTalent <> '') and PdfTroisLignes(DebutImgMetier+2, MaxTailleDetail, TexteTalent, MinPolice) then
                  Inc(NbLongues);
              end;
            StringEquip.Free;
            StringType.Free;
          end;
      PdfPage.DrawImage(DebutImgMetier-2, 15, 90, (NbLongues + TotalEquip + TotalTalent + 1 + Ord(AvecTalent) + LignesAdapt.Count) * 4, PdfImgFeuille);

      // information complémentaires
        // Adaptations, tout en bas
        PdfPage.SetColor(clBlack,false);
        for Ind := 0 to LignesAdapt.Count - 1 do
          PdfEcrit(PdfPage,DebutImgMetier+2, MaxTailleDetail, 20+(LignesAdapt.Count-1-Ind)*4, LignesAdapt[Ind],MinPolice);
        // Talent
        NbDetail := LignesAdapt.Count;
        LignesAdapt.Free;
        if AvecTalent then
        For Ind := ListMetierTalent.count -1 downto 0 do
          begin
            PMetierTalent := ListMetierTalent[Ind];
            if (PMetierTalent.CodeMetier = MetierEnCours) then
              begin
                inc(Nbdetail);
                PTalent := ChercheTalent(PMetierTalent.CodeTalent);
                PTalent.Libelle := FamilleAuChoix(PTalent.Libelle, Pos(ValeurGenerique, PMetierTalent.CodeTalent) > 0);
                if (PTalent.Libelle = '') and (LibelleFamilleTalent(PMetierTalent.CodeTalent) <> '') then
                  LigneTalent('¤'+LibelleFamilleTalent(PMetierTalent.CodeTalent))
                else if (PTalent.Libelle = '') and (Pos('/', PMetierTalent.CodeTalent) > 0) then
                  LigneTalent('¤'+LibelleChoix(True, PMetierTalent.CodeTalent))
                else if PTalent.Libelle = '' then
                  // pas de fiche : nom seul (fiche generique + {Au choix}, ou texte du livre)
                  LigneTalent('¤'+LibelleTalentCarriere(PMetierTalent.CodeTalent))
                else
                  begin
                    // V5 / TOW : Short vide, le texte est dans Explanation (Description) ; on n en
                    // garde que la premiere phrase pour tenir sur la ligne de l encadre.
                    TexteTalent := PTalent.Resume;
                    if TexteTalent = '' then
                      begin
                        TexteTalent := PTalent.Description;
                        // Specialisation nue (Etiquette (All) V5) : le texte est sur la fiche generique.
                        // ChercheTalent ne reporte que Resume, pas Description.
                        if (TexteTalent = '') and (CodeTalentGenerique(PTalent) <> '') then
                          begin
                            TexteTalent := ChercheTalent(CodeTalentGenerique(PTalent)).Description;
                            // V2 : la fiche generique peut n avoir qu un Short (Resume)
                            if TexteTalent = '' then
                              TexteTalent := ChercheTalent(CodeTalentGenerique(PTalent)).Resume;
                          end;
                        PosPoint := Pos('. ', TexteTalent);
                        if PosPoint > 0 then
                          TexteTalent := Copy(TexteTalent, 1, PosPoint);
                        // une seule ligne, a la police minimale : sinon la ligne passe sur deux rangees
                        // et recouvre la suivante. On coupe au dernier mot qui tient, suivi de « ... ».
                        // borne a 94 : le fond du bas s arrete vers x = 97 (MaxTailleDetail = 110 le depassait)
                        if TailleTexte('¤'+PTalent.Libelle+' : '+TexteTalent, MinPolice) > (94 - DebutImgMetier - 2) * 1.15 then
                          begin
                            while (Pos(' ', TexteTalent) > 0) and
                                  (TailleTexte('¤'+PTalent.Libelle+' : '+TexteTalent+'...', MinPolice) > (94 - DebutImgMetier - 2) * 1.15) do
                              TexteTalent := TrimRight(Copy(TexteTalent, 1, LastDelimiter(' ', TexteTalent) - 1));
                            TexteTalent := TexteTalent + '...';
                          end;
                      end;
                    LigneTalent('¤'+PTalent.Libelle+' : '+TexteTalent);
                  end
              end;
          end;
        if AvecTalent then
          begin
            inc(NbDetail);
            PdfPage.SetColor($E0E0E0,false);
            Coord.X := DebutImgMetier + 1;
            Coord.Y := 19+(NbDetail-1)*4;
            PdfPage.DrawRect(Coord, MaxTailleDetail - DebutImgMetier - 15,4,0,true,false,0);

            PdfPage.SetColor(clBlack,false);
            PdfEcrit(PdfPage,DebutImgMetier+2, MaxTailleDetail, 20+(NbDetail-1)*4, GetTexteLibelle('RULES-LAB_007'),MinPolice);
            inc(NbDetail);
          end;
        DernierTalent := NbDetail;
        For Ind := ListMetierEquipement.count -1 downto 0 do
          begin
            PMetierEquipement := ListMetierEquipement[Ind];
            if (PMetierEquipement.CodeMetier = MetierEnCours) then
              begin
                StringEquip := TStringList.Create;
                StringType  := TStringList.Create;

                DecoupeEquipement(PMetierEquipement.Equipement, SeparateurMulti, StringEquip);
                DecoupeEquipement(PMetierEquipement.TypeEquipement, SeparateurMulti, StringType);

                LigneIndice := 0;
                For LigneEquip in StringEquip do
                  begin
                    Equipement := Trim(ExtractStringBefore(LigneEquip,EquipementQualite));
                    LigneType  := StringType[LigneIndice];
                    Inc(LigneIndice);

                    if InList(LigneType,TypeEquipMetierArme) then
                        begin
                          PArme   := ChercheArme(Equipement);
                          // pas de fiche (choix d arme, texte libre) : pas de ligne de detail vide
                          if (PArme.CodeArme <> '') and (Pos(ValeurGenerique,PArme.CodeArme) = 0) then
                            begin
                              LigneDetail('¤'+LigneEquipLisible(TexteLigneArme(PArme)));
                            end;
                        end
                      else if LigneType = TypeEquipAR then
                        begin
                          PArmure := ChercheArmure(Equipement);
                          LigneDetail('¤'+LigneEquipLisible(TexteLigneArmure(PArmure)));
                        end;
                  end;
              end;
          end;
      if DernierTalent <> NbDetail then
        begin
          inc(NbDetail);
          PdfPage.SetColor($E0E0E0,false);
          Coord.X := DebutImgMetier + 1;
          Coord.Y := 19+(NbDetail-1)*4;
          PdfPage.DrawRect(Coord, MaxTailleDetail - DebutImgMetier - 15,4,0,true,false,0);

          PdfPage.SetColor(clBlack,false);
          PdfEcrit(PdfPage,DebutImgMetier+2, MaxTailleDetail - DebutImgMetier - 2 , 20+(NbDetail-1)*4, GetTexteLibelle('RULES-LAB_013'),MinPolice);
        end;
    end;

  // Image de la carriere, sous le schema d avance.
  procedure DessineImageMetier;
    var
      Path: String;
      PdfImgMetier: Integer;
      IWidth, IHeight: dword;
      CWidth, cHeight: dword;
    begin
      // image métier
      // dessin au trait de PICTURES_DEFAULT : trait rouge des bandeaux, comme le PDF de race
      // (12/12/2026) ; les medaillons en couleur restent tels quels
      Path              := CheminImageTrait(CheminMetierImage(MetierEnCours), '_ROUGE', $7A, $1C, $1C);
      // Un metier sans image (fichier absent) ne doit pas faire planter le PDF.
      if FileExists(Path) then
        begin
          PdfImgMetier      := PdfDoc.Images.AddFromFile(Path,false);
          GetImageSize(Path, IWidth, IHeight);
          // Fond plein : l'image reste dans la colonne de gauche (largeur 90) ; fond transparent :
          // le debordement voulu (95) est conserve.
          if ImageAFondTransparent(Path) then
            RedimensionneImage(IWidth, IHeight, 95, Trunc(finAttribut) - 30 -(NbDetail*4), CWidth, cHeight)
          else
            RedimensionneImage(IWidth, IHeight, 90, Trunc(finAttribut) - 30 -(NbDetail*4), CWidth, cHeight);
          PdfPage.DrawImage(DebutImgMetier-2, FinAttribut - cHeight - 5, cWidth, cHeight, PdfImgMetier);
        end;
    end;

begin
  PMetier := chercheMetier(MetierEnCours);
  // Premier et dernier niveau de CE metier. Une carriere avancee - Smith-priest of Vaul,
  // Storm Weaver, Loremaster of Hoeth - ne declare que les niveaux 3 a 5 : partir de 1
  // dessinait deux lignes vides en haut du schema d'avance et deux icones orphelines au
  // debut de la colonne de droite (signale par Nono le 31/08/2026, capture a l'appui).
  //
  // NbNiveauMetier devient donc un NOMBRE DE LIGNES et non le numero du dernier niveau.
  // Les deux valaient la meme chose tant que tout commencait a 1, et toute la geometrie
  // ci-dessous s'en servait deja comme d'un compte - elle n'a donc pas a changer.
  NvMinMetier    := ChercheMinMetierNiveau(MetierEnCours);
  if NvMinMetier < 1 then
    NvMinMetier  := 1;
  NbNiveauMetier := ChercheMaxMetierNiveau(MetierEnCours) - NvMinMetier + 1;
  if NbNiveauMetier < 1 then
    NbNiveauMetier := 1;

  PrepareIcones;

  ListPage       := TStringList.Create;

  PdfPersonnageCompetenceTri(ListPage);

  CheminClass     := CheminImageClasse(PMetier.LibelleGroupe);
  ChargeImageClasse;

  DessineEntete;
  DessineSchemaAvance;
  if ValVersion = 'WFRPTOW' then
    begin
      MarqueFavorisTow;
      DessineTow;
      DessineInfosBasTow;
    end
  else
    begin
      AjustePasDetail;
      DessineNiveaux;
      // controle de debordement : derniere rangee ecrite (18 = ligne la plus basse admise)
      if (PdfControleMetiers <> nil) and (ChercheMaxMetierNiveau(MetierEnCours) > 0) then
        begin
          if PdfPositionFeuille(DebutTexte,NbLigne-1,NbDetail) < 17.5 then
            PdfControleMetiers.Add(Format('DEBORDE : %s (bas a %.1f mm)', [MetierEnCours, PdfPositionFeuille(DebutTexte,NbLigne-1,NbDetail)]))
          else if PasDetail < 3.0 then
            PdfControleMetiers.Add(Format('SERRE : %s (interligne %.2f mm)', [MetierEnCours, PasDetail]));
        end;
      DessineInfosBas;
    end;
  DessineImageMetier;

  ListPage.Free;
end;

end.

