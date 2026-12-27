# Guide du joueur — 2. Faire évoluer un personnage

*Règles WFRP4. Version anglaise : `PLAYER_GUIDE_2_MODIFICATION.md`.*

Pour qui : un joueur dont le personnage est déjà créé et qui veut le faire évoluer, ou un habitué qui cherche un point précis (les fiches par question sont en phase 3).

Astuce : sur presque tous les boutons et cases à cocher, **F1** affiche une courte explication.

---

## Ouvrir un personnage

Ouvre le personnage depuis le menu principal. La fiche se partage en deux : les **tableaux de la fiche** (caractéristiques, compétences, talents, sorts, équipement) et, sur le côté, un arbre de **pages** pour tout ce qui évolue, en quatre branches :

- **Évolution** : Attribut, Compétence, Talent, [Souhaits](#wishes) (WFRP4 et WFRP5), Evolution (l'avancement, avec le Total expérience, les Xp) et, en WFRP5 seulement, l'équipement du niveau suivant.
- **Personnage** : Groupe, Ambitions, Destin / Résilience.
- **État** : Corruption, Mutations, Afflictions/Maladies.
- **Divers** : Livre, Options (le PDF et les cases WFRP5), MJ XP, Historiques.

La monnaie se trouve dans le tableau d'équipement. Selon la version de règles, certaines pages n'apparaissent pas.

![La fenêtre du personnage avec la liste des pages](IMAGES/modif_01_fenetre.png)

Deux règles à retenir :

- **Rien n'est définitif avant d'avoir cliqué sur Sauve Fiche.** Les changements vivent à l'écran ; **Sauve Fiche** écrit le fichier et ferme la fenêtre. Si l'enregistrement échoue, la fenêtre reste ouverte.
- Les livres avec lesquels le personnage a été créé restent attachés à lui. Pour utiliser un élément d'un autre livre (par exemple un livre de campagne), ce livre doit faire partie des livres du personnage.

---

<a id="xp"></a>
## L'expérience (Xp)

Sur la page **Evolution**, dans le bloc **Total expérience** :

- **Xp total** : saisis le total d'Xp gagnés par le personnage, en unités brutes, comme sur la fiche. Les Xp dépensés et restants sont calculés pour toi.
- **Opt : XP/25** : règle de table facultative, hors des règles standard : coche-la seulement si ton meneur de jeu compte les Xp ainsi. Elle rend les calculs plus faciles en comptant avec de plus petits nombres (total divisé par 25, arrondi vers le bas). Dépensés et restants suivent la même unité.
  - **Effet sur la création** : les compétences de race (3 à +5 et 3 à +3) deviennent **3 à +5 et 3 à +5**, donc les six comptent à +5. La fenêtre de création ne propose pas l'option : les six compétences se choisissent comme d'habitude, et celles à +3 s'affichent à +5 une fois le personnage ouvert ici avec Xp/25 coché.
  - Avec cette option, tu saisis le total dans la case **Total Xp/25** (la case en unités brutes est verrouillée), et chaque coût est le coût habituel divisé par 25, arrondi vers le bas.
  - **Pour avancer** : dans les pages Attribut et Compétence, la colonne **Nouveau** ne se saisit plus. Clique plutôt dans la cellule **+** (ou **-**) de la ligne : chaque clic avance d'un pas (5 pour les lignes Attribut et Compétence en WFRP4 ; un pas du schéma d'avances de la carrière en WFRP2). Coût et Coût réel se mettent à jour à chaque clic. Les talents ne changent pas.
  - Le **Coût réel** reste saisissable sur chaque ligne, dans la nouvelle unité.
- Les colonnes de **coût en Xp** et de **détail du calcul** peuvent être affichées ou cachées dans les tableaux ; cela ne change que l'affichage.

![La page Total expérience](IMAGES/modif_02_xp.png)

---

<a id="advance"></a>
## Dépenser ses Xp : l'avancement

Sur la page **Evolution**, tu décides ce que le personnage fait de ses Xp :

1. Dans les tableaux de la fiche, saisis les **avancées** voulues (caractéristiques, compétences, talents). Le coût est calculé d'après la carrière et les avancées déjà achetées.
2. Choisis ce qui arrive à la carrière :
   - **Continuer tel quel** : même niveau, même carrière.
   - **Niveau suivant** : le personnage passe au niveau suivant de sa carrière (ou à la carrière suivante).
   - **Changer de métier** : choisis la nouvelle carrière dans la liste (bouton **Sélectionner**).
3. Clique sur **MAJ Fiche** : les avancées et le changement de carrière sont appliqués et les Xp dépensés sont déduits.

À savoir :

- Une carrière dont le premier niveau dépasse 1 (carrière avancée, par exemple le Tisseur de tempêtes) ne se commence pas directement : on y arrive en montant depuis sa carrière parente. Le programme la refuse avec un message.
- Le changement de carrière n'est proposé que parmi les carrières de l'espèce et des livres du personnage.
- **Historiques** garde une ligne par mise à jour : sélectionne une ligne et clique sur le bouton **Voir** pour afficher la fiche dans cet état (vue en lecture seule : les boutons d'équipement disparaissent). C'est seulement pour regarder : tu ne peux pas revenir à cet état.

![La page Evolution avec les trois choix](IMAGES/modif_03_avancement.png)

---

<a id="wishes"></a>
## Souhaits : trouver sa prochaine carrière

La page **Souhaits** (branche Évolution, WFRP4 et WFRP5) aide à choisir une nouvelle carrière. Tu indiques ce que tu aimerais apprendre, et le programme classe les carrières qui le proposent. Elle ne change jamais la carrière du personnage : pour cela, utilise la page **Evolution**.

**Saisir ses souhaits**

1. Choisis un type (**Caractéristique**, **Compétence** ou **Talent**), puis le souhait dans la liste à côté.
2. Clique sur **Ajouter**. **Retirer** supprime le souhait sélectionné.
3. Règle son **Poids** de 1 à 5 dans la liste déroulante de la cellule (3 à l'ajout) : plus il est élevé, plus le souhait compte.
4. Double-clique dans la cellule **Obligatoire** pour exiger le souhait : les carrières qui ne le proposent pas sont écartées.

Un double-clic sur le type ou le nom d'un souhait de compétence ou de talent ouvre sa fiche.

**Filtrer et pondérer**

- **Groupe** et **Rang**, les deux premières lignes du tableau, ne gardent que les carrières d'une classe, ou celles qui ont au moins un niveau du statut choisi (Bronze, Argent ou Or). Ils filtrent la liste sans changer les points.
- **Coefficients des niveaux 1 à 4** (4, 3, 2, 1 par défaut) : plus une carrière propose un souhait tôt, plus il vaut. Un coefficient à 0 ignore ce niveau, y compris pour les souhaits obligatoires.

**Lire le classement**

Tant que la page est ouverte, le classement prend la place de l'inventaire, en bas à droite.

- Pour chaque souhait, une carrière gagne **poids × coefficient** du premier niveau qui le propose. Le **Score** est le total, et **Détail** montre d'où il vient. Par exemple, un souhait de poids 3 proposé au niveau 2 rapporte 3 × 3 = 9.
- Seules sont listées les carrières des livres du personnage ouvertes à son espèce. La carrière en cours et les carrières à 0 point n'y sont pas.
- Une carrière avancée indique le niveau auquel elle commence et la carrière par laquelle on y accède.
- Un talent qui ne se prend qu'une fois, et que le personnage possède déjà, ne compte plus.
- Un double-clic sur une carrière ouvre sa fiche.

Les souhaits, les filtres et les coefficients sont enregistrés avec le personnage quand tu cliques sur **Sauve Fiche**.

![La page Souhaits avec le classement des carrières](IMAGES/modif_07_souhaits.png)

---

## Spécialisations

Une compétence ou un talent à spécialisation (« Savoir (Any) », « Mêlée (Any) ») doit être précisé. Sélectionne la ligne, puis clique sur **+ Spécialisation** pour en ajouter une propre au personnage. La ligne suit ensuite les règles de coût habituelles.

Imperium Maledictum : ouvre l'entrée **Spécialisation**, double-clique sur la dernière ligne, choisis la compétence puis sa spécialisation.

---

<a id="equipment"></a>
## L'équipement

Les boutons sous le tableau d'équipement ajoutent ce que le personnage porte. Chaque bouton n'apparaît que dans les catégories où il sert : **+Arme** dans Armes, **+Armure** dans Armures, **+Sort** dans Sorts, **+Objet texte** dans Divers, **+Équipement** dans Divers et Montures, **+Familier** dans Montures.

| Bouton | Ajoute |
|---|---|
| **+Arme** | une arme |
| **+Armure** | une pièce d'armure (coche *armure simplifiée* pour des choix simplifiés) |
| **+Sort** | un sort à la liste |
| **+Équipement** | un objet des livres (dans Montures : une monture, par exemple) |
| **+Objet texte** | une ligne de texte libre |
| **+Objet** | un objet qui n'est dans aucun livre (catégories Armes, Armures et Divers) |
| **+Familier** | un familier (un personnage à part entière) |
| **+Qualité** | une qualité de fabrication sur l'objet sélectionné (arme, armure ou autre) |
| **-Supprime** | retire l'objet sélectionné (avec confirmation) |

- Coche **Munitions** si tu veux que les munitions soient gérées et proposées dans l'équipement.
- Le bouton **-Supprime** n'apparaît pas dans la catégorie Sorts : un sort ne peut pas être retiré en WFRP4 (certaines autres règles le permettent). Supprimer un animal rend ses objets portés au personnage.
- En règles WFRP1, un sort s'apprend avec **Apprendre un sort** (catégorie Sorts).

![Les boutons d'équipement](IMAGES/modif_04_equipement.png)

---

<a id="corruption"></a>
## Corruption et mutations

Sur la page **Corruption** :

- **Ajoute** une ligne à chaque fois que le personnage gagne des points de corruption ; **Supprimer** retire la ligne sélectionnée (avec confirmation). Le compteur indique les points restants avant le prochain test.
- Après un test de Corruption raté, le bouton **Mutation** ouvre la liste des mutations. Un des choix permet de **dépenser de la Résilience** plutôt que de subir la mutation, quand de la Résilience est disponible.
- Les talents donnés ou retirés par une corruption sont suivis par le programme.

La page **Mutations** liste celles déjà subies (en WFRP1 la page porte un autre nom).

![La page Corruption](IMAGES/modif_05_corruption.png)

---

<a id="afflictions"></a>
## Afflictions et maladies

Sur la page **Afflictions / Maladies** :

- **Ajouter une Affliction** ouvre le catalogue. Certaines Afflictions fixent leur malus par un jet de dé (par exemple « −1d10 Endurance ») : le programme montre le jet et **tu le valides ou le corriges** ; il ne tire jamais en silence. Annuler la fenêtre annule l'ajout.
- **Ajouter une Maladie** ouvre le catalogue des maladies.

---

<a id="ambitions"></a>
## Ambitions et groupe

- **Ambitions** : ambitions à court et long terme, en texte libre. Double-clique dans le tableau pour modifier.
- **Groupe** : les biens partagés du groupe. Un groupe est **un seul fichier partagé** (`GROUPE_<nom>.xml`, à la racine du dossier des personnages). Chaque personnage ne retient que le nom du groupe : tous les membres voient donc les mêmes biens partagés et les mêmes ambitions de groupe (saisies dans la fenêtre du groupe, en lecture seule sur la page Ambitions du personnage). Double-clique sur la page Groupe pour ouvrir la fenêtre du groupe. Un membre ne peut pas quitter le groupe tant qu'un de ses objets est confié à un bien du groupe.

---

## Le MJ et les règles

- **Coût et Coût réel** (pages Attribut, Compétence et Talent) : **Coût** est le prix donné par les règles ; **Coût réel** est ce qui est vraiment facturé. Quand tu choisis une valeur **Nouveau**, le programme remplit lui-même les deux colonnes. Le Coût réel est égal au Coût, sauf pour une ligne hors carrière (affichée en rouge) : il est alors doublé, pour les caractéristiques, compétences et talents en WFRP1 et WFRP4. En WFRP2, une compétence hors carrière ne peut pas être augmentée, et un talent ne coûte le double que si le meneur de jeu l'a ajouté.

  Pour accorder une réduction ou imposer un supplément, clique dans la cellule **Coût réel** et saisis le montant convenu avec le meneur de jeu. Les Xp dépensés (donc les Xp restants) suivent alors le coût réel, pas le Coût. Exemples, pour une progression dont le Coût est 100 :
  - le meneur de jeu l'offre : Coût réel **0** ;
  - une réduction pour un beau rôle : Coût réel **50** ;
  - une pénalité ou une règle de table : Coût réel **150**.

  Choisis d'abord la valeur **Nouveau** : la modifier de nouveau recalcule le Coût réel et efface ce que tu avais saisi. Avec l'option Xp/25 cochée (absente en WFRP1), les Xp sont comptés par unités de 25 : les Xp dépensés et restants, donc le Coût réel que tu saisis, suivent la même unité.
- Page **MJ XP** : la liste de ces exceptions. Chaque progression dont le Coût réel diffère du Coût y est enregistrée (type, code, de, à, coût, coût réel), pour suivre ce que le meneur de jeu a accordé ou facturé. Tu ne la remplis pas : elle se remplit seule à partir de la colonne Coût réel. Elle inclut le doublement automatique hors carrière, puisque là aussi le coût réel diffère du coût.
- **Tout est modifiable hors livre officiel** : quand un personnage ou une fiche ne vient pas d'un livre officiel, rien n'est verrouillé. La phase 3 explique comment s'en servir pour des règles maison.

---

<a id="pdf"></a>
## La fiche PDF

La page **Options** (branche Divers, anciennement nommée PDF) crée la fiche du personnage avec les valeurs affichées à l'écran. Options (cases à cocher) :

| Option | Effet |
|---|---|
| **PDF 2 pages (Feldo)** | la fiche de deux pages au lieu de la fiche habituelle |
| **Sans astérisque** | cache les marques qui renvoient aux notes |
| **Sans montant** | garde les astérisques mais cache leurs montants |
| **Style Warhammer** | bandeaux rouges et lignes de parchemin (PDF Feldo) |
| **Couleur** | PDF en couleur ; décochée = niveaux de gris |
| **Économie d'encre** | contours seulement, pas d'aplats |

**Détails physiques** (âge, taille…) : un bouton ouvre la fenêtre avec un jet du livre de règles ou une saisie libre ; le résultat est recopié sur la fiche.

![Les options du PDF](IMAGES/modif_06_pdf.png)

---

## Les cases carrières et talents WFRP5 (dans un personnage WFRP4)

Deux cases sur la page Options : « carrières WFRP5 » ajoute les carrières WFRP5 à celles de WFRP4, « talents WFRP5 » remplace les talents WFRP4 par leurs versions WFRP5 (une seule version de chaque talent est proposée). Détails dans la fiche de la phase 3.

---

## Si tu es bloqué

| Tu n'arrives pas à… | Que faire |
|---|---|
| changer de carrière | la carrière est avancée (niveau supérieur à 1) : monte depuis sa carrière parente |
| utiliser un talent ou une carrière WFRP5 | coche la case correspondante sur la page Options |
| lire tes Xp dans la bonne unité | coche ou décoche **Opt : XP/25** |
| revenir à un état antérieur | page Historiques, sélectionne la ligne, **Voir** |
| quitter sans perdre ton travail | clique sur **Sauve Fiche** : fermer autrement perd les changements non enregistrés (le code ne demande aucune confirmation à la fermeture) |

---

## Différences selon la version

- **WFRP4 :** ce guide.
- **WFRP2 / WFRP1 :** même logique (Xp, avancées, changement de carrière). Ce qui change :
  - **Carrières (les deux) :** pas de tableau de niveaux de carrière et, en WFRP2, pas de ligne « appartenance ». Quitter une carrière compte les exigences en caractéristiques et compétences (et talents en WFRP2) face aux Xp nécessaires ; un message dit ce qui manque ou les Xp qui font défaut.
  - **WFRP2 :** les avancées de compétence se font par pas de **10** (au lieu de 5 en WFRP1) ; la page Mutations propose les **Marques des Dieux** (une entrée par domaine divin) et la **mutation du Chaos** (tirage d1000, du Tome of Corruption).
  - **WFRP1 :**
    - Il n'y a **pas de page Talents** ni de tableau de talents : les compétences les remplacent (la liste des pages est plus courte), et les panneaux Résilience et Détermination ne sont pas affichés.
    - Un sort s'apprend avec **Apprendre un sort**. Passer au niveau suivant d'une carrière de lanceur de sorts est refusé tant qu'il manque les sorts exigés.
    - **Prêtres** (Realm of Divine Magic) : passer au rang suivant exige toutes les prières requises du rang actuel, coûte 100 Xp × le rang visé pour le jet de la Cleric Advance Table, et la divinité juge l'avancement (d100). Des cadeaux peuvent suivre (Xp, un point de Destin, une bénédiction). Un **Initié** choisit un culte et reçoit les quatre prières Petty de départ ; un **Prêtre druidique** de niveau 1 reçoit un familier (d100).
    - Entrer dans un niveau de carrière magique donne des **points de magie** (jet de dés du livre).
    - La page Mutations liste les *handicaps* un par ligne, avec une case « Magicien mauvais ».
