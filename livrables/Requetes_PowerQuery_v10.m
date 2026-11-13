section Section1;

shared Q_GL = // Q_GL : grand livre PennyLane. Fichier .xlsx le plus récent du dossier dont le nom contient MotifGL.
// Aucune règle de gestion ici : colonnes de l'export, types fixés, libellé de pièce neutralisé si un classeur « Neutralisation » est déposé.
let
    // Une seule étape : paramètres (Excel.CurrentWorkbook) et dossier (Folder.Contents) lus dans la même partition, sinon le pare-feu Power Query bloque.
    Resultat =
        let
            // ---- Outils communs. Chaque requête est autonome : elle n'appelle aucune autre requête.
            Param = (nom as text) as text =>
                let
                    v = try Excel.CurrentWorkbook(){[Name = nom]}[Content]{0}[Column1] otherwise null
                in
                    if v = null then "" else Text.Trim(Text.From(v)),
            Norm = (s as text) as text => Text.Lower(Text.Replace(Text.Replace(s, "_", " "), "-", " ")),
            Txt = (v) => if v = null then null else let s = Text.Trim(Text.From(v, "en-US")) in if s = "" then null else s,
            Nb = (v) =>
                if v = null then null
                else if v is number then v
                else
                    let
                        s = Text.Remove(Text.From(v), {" ", "#(00A0)", "#(202F)", "€"}),
                        a = try Number.FromText(s, "fr-FR") otherwise null,
                        b = if a <> null then a else (try Number.FromText(s, "en-US") otherwise null)
                    in
                        b,
            Dt = (v) =>
                if v = null then null
                else if v is datetime then DateTime.Date(v)
                else if v is date then v
                else if v is number then Date.From(v)
                else (try Date.FromText(Text.Start(Text.Trim(Text.From(v)), 10), "fr-FR") otherwise null),
            Dh = (v) =>
                if v = null then null
                else if v is datetime then v
                else if v is date then DateTime.From(v)
                else if v is number then DateTime.From(v)
                else (try DateTime.FromText(Text.Trim(Text.From(v)), "fr-FR") otherwise null),
            Dossier0 = Param("DossierImport"),
            Dossier =
                if Dossier0 = "" then
                    error Error.Record("Dossier d'import inconnu", "Enregistrer le classeur dans le dossier des exports PennyLane, ou saisir le chemin du dossier dans PARAMETRES, cellule M5.")
                else if Text.StartsWith(Text.Lower(Dossier0), "http") then
                    error Error.Record("Dossier d'import en ligne", "Le classeur est ouvert depuis OneDrive ou SharePoint : saisir le chemin local du dossier des exports dans PARAMETRES, cellule M5.")
                else if Text.EndsWith(Dossier0, "\") then Dossier0
                else Dossier0 & "\",
            Contenu =
                try Table.Buffer(Table.SelectColumns(Folder.Contents(Dossier), {"Content", "Name", "Extension", "Date modified", "Attributes"}))
                otherwise error Error.Record("Dossier d'import introuvable", "Dossier illisible : " & Dossier & " (voir PARAMETRES, cellules M5 et M11)."),
            // Classeurs .xlsx de la racine du dossier dont le nom contient le motif, du plus récent au plus ancien
            Classeurs = (motif as text) as table =>
                let
                    f = Table.SelectRows(Contenu, each
                            Record.FieldOrDefault([Attributes], "Directory", false) <> true
                            and Text.Lower([Extension]) = ".xlsx"
                            and not Text.StartsWith([Name], "~$")
                            and motif <> ""
                            and Text.Contains(Norm([Name]), Norm(motif))),
                    t = Table.Sort(f, {{"Date modified", Order.Descending}, {"Name", Order.Descending}})
                in
                    Table.Buffer(t),
            // Recherche la ligne d'en-têtes (30 premières lignes) qui contient la colonne clé, puis promeut les en-têtes
            AvecEntetes = (t as table, cle as text) as nullable table =>
                let
                    lignes = Table.ToRows(Table.FirstN(t, 30)),
                    trouve = List.Transform(lignes, (l) => List.Contains(List.Transform(l, (x) => if x is text then Text.Trim(x) else x), cle)),
                    pos = List.PositionOf(trouve, true)
                in
                    if pos < 0 then null
                    else
                        let
                            p = Table.PromoteHeaders(Table.Skip(t, pos), [PromoteAllScalars = true]),
                            r = Table.TransformColumnNames(p, (n) => Text.Replace(Text.Trim(n), "'", "’"))
                        in
                            r,
            // Première feuille du classeur qui contient la colonne clé
            Feuille = (contenu as binary, cle as text) as nullable table =>
                let
                    wb = Table.SelectRows(Excel.Workbook(contenu, null, true), each [Kind] = "Sheet"),
                    tables = List.RemoveNulls(List.Transform(wb[Data], (d) => AvecEntetes(d, cle)))
                in
                    if List.IsEmpty(tables) then null else tables{0},
            Colonnes = {"N° de compte", "Libellé de compte", "Date", "Journal", "Libellé de pièce", "N° de facture", "Let.", "Débit", "Crédit", "Solde"},
            Motif = Param("MotifGL"),
            Fichiers = Classeurs(Motif),
            Source =
                if Table.RowCount(Fichiers) = 0 then
                    error Error.Record("Grand livre absent", "Aucun fichier .xlsx dont le nom contient « " & Motif & " » dans " & Dossier)
                else Feuille(Fichiers{0}[Content], "N° de compte"),
            Brut =
                if Source = null then
                    error Error.Record("Grand livre illisible", "Colonne « N° de compte » introuvable dans " & Fichiers{0}[Name])
                else Source,
            Choix = Table.SelectColumns(Brut, Colonnes),
            Lignes = Table.SelectRows(Choix, each Txt([#"N° de compte"]) <> null and Txt([#"N° de compte"]) <> "N° de compte"),
            // Neutralisation facultative des noms de personnes dans le libellé de pièce
            FichiersN = Classeurs(Param("MotifNeutralisation")),
            TableN = if Table.RowCount(FichiersN) = 0 then null else Feuille(FichiersN{0}[Content], "Texte recherché"),
            Paires =
                if TableN = null then {}
                else List.Buffer(List.Select(
                        List.Transform(Table.ToRows(Table.SelectColumns(TableN, {"Texte recherché", "Remplacé par"}, MissingField.UseNull)),
                            (l) => {Txt(l{0}), if l{1} = null then "" else Text.From(l{1})}),
                        (p) => p{0} <> null)),
            RemplacerIC = (texte as text, cherche as text, par as text) as text =>
                let
                    pos = Text.PositionOf(texte, cherche, Occurrence.First, Comparer.OrdinalIgnoreCase)
                in
                    if pos < 0 then texte
                    else Text.Start(texte, pos) & par & @RemplacerIC(Text.Middle(texte, pos + Text.Length(cherche)), cherche, par),
            Neutraliser = (v) => if v = null then null else List.Accumulate(Paires, v, (t, p) => RemplacerIC(t, p{0}, p{1})),
            Types = Table.TransformColumns(Lignes, {
                {"N° de compte", Txt, type text},
                {"Libellé de compte", Txt, type text},
                {"Date", Dt, type date},
                {"Journal", Txt, type text},
                {"Libellé de pièce", (v) => Neutraliser(Txt(v)), type text},
                {"N° de facture", Txt, type text},
                {"Let.", Txt, type text},
                {"Débit", Nb, type number},
                {"Crédit", Nb, type number},
                {"Solde", Nb, type number}})
        in
            Types
in
    Resultat
;

shared Q_FACTURES = // Q_FACTURES : lignes de facture PennyLane. Tous les fichiers .xlsx du dossier dont le nom contient MotifFactures sont combinés.
// Une facture présente dans plusieurs exports n'est reprise qu'une fois : version dont la « Date de modification » est la plus récente
// (à égalité, fichier le plus récent). Tri : date puis numéro de facture décroissants. La colonne « Description produit » est toujours vidée.
let
    // Une seule étape : paramètres (Excel.CurrentWorkbook) et dossier (Folder.Contents) lus dans la même partition, sinon le pare-feu Power Query bloque.
    Resultat =
        let
            // ---- Outils communs. Chaque requête est autonome : elle n'appelle aucune autre requête.
            Param = (nom as text) as text =>
                let
                    v = try Excel.CurrentWorkbook(){[Name = nom]}[Content]{0}[Column1] otherwise null
                in
                    if v = null then "" else Text.Trim(Text.From(v)),
            Norm = (s as text) as text => Text.Lower(Text.Replace(Text.Replace(s, "_", " "), "-", " ")),
            Txt = (v) => if v = null then null else let s = Text.Trim(Text.From(v, "en-US")) in if s = "" then null else s,
            Nb = (v) =>
                if v = null then null
                else if v is number then v
                else
                    let
                        s = Text.Remove(Text.From(v), {" ", "#(00A0)", "#(202F)", "€"}),
                        a = try Number.FromText(s, "fr-FR") otherwise null,
                        b = if a <> null then a else (try Number.FromText(s, "en-US") otherwise null)
                    in
                        b,
            Dt = (v) =>
                if v = null then null
                else if v is datetime then DateTime.Date(v)
                else if v is date then v
                else if v is number then Date.From(v)
                else (try Date.FromText(Text.Start(Text.Trim(Text.From(v)), 10), "fr-FR") otherwise null),
            Dh = (v) =>
                if v = null then null
                else if v is datetime then v
                else if v is date then DateTime.From(v)
                else if v is number then DateTime.From(v)
                else (try DateTime.FromText(Text.Trim(Text.From(v)), "fr-FR") otherwise null),
            Dossier0 = Param("DossierImport"),
            Dossier =
                if Dossier0 = "" then
                    error Error.Record("Dossier d'import inconnu", "Enregistrer le classeur dans le dossier des exports PennyLane, ou saisir le chemin du dossier dans PARAMETRES, cellule M5.")
                else if Text.StartsWith(Text.Lower(Dossier0), "http") then
                    error Error.Record("Dossier d'import en ligne", "Le classeur est ouvert depuis OneDrive ou SharePoint : saisir le chemin local du dossier des exports dans PARAMETRES, cellule M5.")
                else if Text.EndsWith(Dossier0, "\") then Dossier0
                else Dossier0 & "\",
            Contenu =
                try Table.Buffer(Table.SelectColumns(Folder.Contents(Dossier), {"Content", "Name", "Extension", "Date modified", "Attributes"}))
                otherwise error Error.Record("Dossier d'import introuvable", "Dossier illisible : " & Dossier & " (voir PARAMETRES, cellules M5 et M11)."),
            // Classeurs .xlsx de la racine du dossier dont le nom contient le motif, du plus récent au plus ancien
            Classeurs = (motif as text) as table =>
                let
                    f = Table.SelectRows(Contenu, each
                            Record.FieldOrDefault([Attributes], "Directory", false) <> true
                            and Text.Lower([Extension]) = ".xlsx"
                            and not Text.StartsWith([Name], "~$")
                            and motif <> ""
                            and Text.Contains(Norm([Name]), Norm(motif))),
                    t = Table.Sort(f, {{"Date modified", Order.Descending}, {"Name", Order.Descending}})
                in
                    Table.Buffer(t),
            // Recherche la ligne d'en-têtes (30 premières lignes) qui contient la colonne clé, puis promeut les en-têtes
            AvecEntetes = (t as table, cle as text) as nullable table =>
                let
                    lignes = Table.ToRows(Table.FirstN(t, 30)),
                    trouve = List.Transform(lignes, (l) => List.Contains(List.Transform(l, (x) => if x is text then Text.Trim(x) else x), cle)),
                    pos = List.PositionOf(trouve, true)
                in
                    if pos < 0 then null
                    else
                        let
                            p = Table.PromoteHeaders(Table.Skip(t, pos), [PromoteAllScalars = true]),
                            r = Table.TransformColumnNames(p, (n) => Text.Replace(Text.Trim(n), "'", "’"))
                        in
                            r,
            // Première feuille du classeur qui contient la colonne clé
            Feuille = (contenu as binary, cle as text) as nullable table =>
                let
                    wb = Table.SelectRows(Excel.Workbook(contenu, null, true), each [Kind] = "Sheet"),
                    tables = List.RemoveNulls(List.Transform(wb[Data], (d) => AvecEntetes(d, cle)))
                in
                    if List.IsEmpty(tables) then null else tables{0},
            Colonnes = {"Identifiant facture", "Numéro de facture", "Date", "Échéance", "Tiers", "Identifiant tiers", "Référence tiers", "Siren tiers",
                        "Libellé", "Code produit", "Libellé produit", "Référence produit", "Description produit", "Identifiant source produit",
                        "Compte comptable", "Quantité", "Unité", "Montant TTC", "TVA", "Montant HT", "Taux de TVA", "Devise", "Fichier",
                        "Date d’import", "Date de modification"},
            Fichiers = Table.AddIndexColumn(Classeurs(Param("MotifFactures")), "__Rang", 0, 1),
            Lire = (ligne as record) as nullable table =>
                let
                    t = Feuille(ligne[Content], "Libellé produit")
                in
                    if t = null then null
                    else Table.AddColumn(Table.AddIndexColumn(Table.SelectColumns(t, Colonnes), "__Ligne", 0, 1), "__Rang", each ligne[__Rang]),
            Tables = List.RemoveNulls(List.Transform(Table.ToRecords(Fichiers), Lire)),
            Tout0 = if List.IsEmpty(Tables) then #table(Colonnes & {"__Ligne", "__Rang"}, {}) else Table.Combine(Tables),
            Tout1 = Table.SelectRows(Tout0, each Txt([Identifiant facture]) <> null or Txt([Numéro de facture]) <> null),
            Tout2 = Table.AddColumn(Tout1, "__Cle", each let i = Txt([Identifiant facture]) in if i <> null then i else Txt([Numéro de facture])),
            Tout3 = Table.Buffer(Table.AddColumn(Tout2, "__Modif", each Dh([Date de modification]))),
            Versions = Table.Group(Tout3, {"__Cle", "__Rang"}, {{"__Max", each List.Max([__Modif])}}),
            Triees = Table.Buffer(Table.Sort(Versions, {{"__Cle", Order.Ascending}, {"__Max", Order.Descending}, {"__Rang", Order.Ascending}})),
            Retenues = Table.Distinct(Triees, {"__Cle"}),
            Cles = List.Buffer(List.Transform(Table.ToRecords(Retenues), each [__Cle] & "|" & Text.From([__Rang]))),
            Garde = Table.SelectRows(Tout3, each List.Contains(Cles, [__Cle] & "|" & Text.From([__Rang]))),
            // Ordre fixe, indépendant des fichiers : de la facture la plus récente à la plus ancienne, lignes dans l'ordre de la facture
            Cles2 = Table.AddColumn(Table.AddColumn(Garde, "__D", each Dt([Date])), "__N", each Txt([Numéro de facture])),
            Ordre = Table.Sort(Cles2, {{"__D", Order.Descending}, {"__N", Order.Descending}, {"__Ligne", Order.Ascending}}),
            Taux = (v) => if v is number then v else Txt(v),
            Types = Table.TransformColumns(Table.SelectColumns(Ordre, Colonnes), {
                {"Identifiant facture", Txt, type text},
                {"Numéro de facture", Txt, type text},
                {"Date", Dt, type date},
                {"Échéance", Dt, type date},
                {"Tiers", Txt, type text},
                {"Identifiant tiers", Txt, type text},
                {"Référence tiers", Txt, type text},
                {"Siren tiers", Txt, type text},
                {"Libellé", Txt, type text},
                {"Code produit", Txt, type text},
                {"Libellé produit", Txt, type text},
                {"Référence produit", Txt, type text},
                {"Description produit", each null, type text},
                {"Identifiant source produit", Txt, type text},
                {"Compte comptable", Txt, type text},
                {"Quantité", Nb, type number},
                {"Unité", Txt, type text},
                {"Montant TTC", Nb, type number},
                {"TVA", Nb, type number},
                {"Montant HT", Nb, type number},
                {"Taux de TVA", Taux, type any},
                {"Devise", Txt, type text},
                {"Fichier", Txt, type text},
                {"Date d’import", Dh, type datetime},
                {"Date de modification", Dh, type datetime}})
        in
            Types
in
    Resultat
;

shared Q_BALANCE = // Q_BALANCE : balance générale PennyLane. Fichier .xlsx le plus récent du dossier dont le nom contient MotifBalance.
// Aucune règle de gestion ici : colonnes de l'export, types fixés, lignes sans numéro de compte écartées.
let
    // Une seule étape : paramètres (Excel.CurrentWorkbook) et dossier (Folder.Contents) lus dans la même partition, sinon le pare-feu Power Query bloque.
    Resultat =
        let
            // ---- Outils communs. Chaque requête est autonome : elle n'appelle aucune autre requête.
            Param = (nom as text) as text =>
                let
                    v = try Excel.CurrentWorkbook(){[Name = nom]}[Content]{0}[Column1] otherwise null
                in
                    if v = null then "" else Text.Trim(Text.From(v)),
            Norm = (s as text) as text => Text.Lower(Text.Replace(Text.Replace(s, "_", " "), "-", " ")),
            Txt = (v) => if v = null then null else let s = Text.Trim(Text.From(v, "en-US")) in if s = "" then null else s,
            Nb = (v) =>
                if v = null then null
                else if v is number then v
                else
                    let
                        s = Text.Remove(Text.From(v), {" ", "#(00A0)", "#(202F)", "€"}),
                        a = try Number.FromText(s, "fr-FR") otherwise null,
                        b = if a <> null then a else (try Number.FromText(s, "en-US") otherwise null)
                    in
                        b,
            Dt = (v) =>
                if v = null then null
                else if v is datetime then DateTime.Date(v)
                else if v is date then v
                else if v is number then Date.From(v)
                else (try Date.FromText(Text.Start(Text.Trim(Text.From(v)), 10), "fr-FR") otherwise null),
            Dh = (v) =>
                if v = null then null
                else if v is datetime then v
                else if v is date then DateTime.From(v)
                else if v is number then DateTime.From(v)
                else (try DateTime.FromText(Text.Trim(Text.From(v)), "fr-FR") otherwise null),
            Dossier0 = Param("DossierImport"),
            Dossier =
                if Dossier0 = "" then
                    error Error.Record("Dossier d'import inconnu", "Enregistrer le classeur dans le dossier des exports PennyLane, ou saisir le chemin du dossier dans PARAMETRES, cellule M5.")
                else if Text.StartsWith(Text.Lower(Dossier0), "http") then
                    error Error.Record("Dossier d'import en ligne", "Le classeur est ouvert depuis OneDrive ou SharePoint : saisir le chemin local du dossier des exports dans PARAMETRES, cellule M5.")
                else if Text.EndsWith(Dossier0, "\") then Dossier0
                else Dossier0 & "\",
            Contenu =
                try Table.Buffer(Table.SelectColumns(Folder.Contents(Dossier), {"Content", "Name", "Extension", "Date modified", "Attributes"}))
                otherwise error Error.Record("Dossier d'import introuvable", "Dossier illisible : " & Dossier & " (voir PARAMETRES, cellules M5 et M11)."),
            // Classeurs .xlsx de la racine du dossier dont le nom contient le motif, du plus récent au plus ancien
            Classeurs = (motif as text) as table =>
                let
                    f = Table.SelectRows(Contenu, each
                            Record.FieldOrDefault([Attributes], "Directory", false) <> true
                            and Text.Lower([Extension]) = ".xlsx"
                            and not Text.StartsWith([Name], "~$")
                            and motif <> ""
                            and Text.Contains(Norm([Name]), Norm(motif))),
                    t = Table.Sort(f, {{"Date modified", Order.Descending}, {"Name", Order.Descending}})
                in
                    Table.Buffer(t),
            // Recherche la ligne d'en-têtes (30 premières lignes) qui contient la colonne clé, puis promeut les en-têtes
            AvecEntetes = (t as table, cle as text) as nullable table =>
                let
                    lignes = Table.ToRows(Table.FirstN(t, 30)),
                    trouve = List.Transform(lignes, (l) => List.Contains(List.Transform(l, (x) => if x is text then Text.Trim(x) else x), cle)),
                    pos = List.PositionOf(trouve, true)
                in
                    if pos < 0 then null
                    else
                        let
                            p = Table.PromoteHeaders(Table.Skip(t, pos), [PromoteAllScalars = true]),
                            r = Table.TransformColumnNames(p, (n) => Text.Replace(Text.Trim(n), "'", "’"))
                        in
                            r,
            // Première feuille du classeur qui contient la colonne clé
            Feuille = (contenu as binary, cle as text) as nullable table =>
                let
                    wb = Table.SelectRows(Excel.Workbook(contenu, null, true), each [Kind] = "Sheet"),
                    tables = List.RemoveNulls(List.Transform(wb[Data], (d) => AvecEntetes(d, cle)))
                in
                    if List.IsEmpty(tables) then null else tables{0},
            Colonnes = {"N° de compte", "Libellé du compte", "Débit", "Crédit", "Solde", "Solde N-1", "Solde N-2"},
            Motif = Param("MotifBalance"),
            Fichiers = Classeurs(Motif),
            Source =
                if Table.RowCount(Fichiers) = 0 then
                    error Error.Record("Balance absente", "Aucun fichier .xlsx dont le nom contient « " & Motif & " » dans " & Dossier)
                else Feuille(Fichiers{0}[Content], "N° de compte"),
            Brut0 =
                if Source = null then
                    error Error.Record("Balance illisible", "Colonne « N° de compte » introuvable dans " & Fichiers{0}[Name])
                else Source,
            Brut1 =
                if not Table.HasColumns(Brut0, "Libellé du compte") and Table.HasColumns(Brut0, "Libellé de compte")
                then Table.RenameColumns(Brut0, {{"Libellé de compte", "Libellé du compte"}})
                else Brut0,
            Controle =
                if Table.HasColumns(Brut1, {"N° de compte", "Débit", "Crédit"}) then Brut1
                else error Error.Record("Balance illisible", "Colonnes attendues : N° de compte, Débit, Crédit (puis Libellé du compte, Solde, Solde N-1, Solde N-2)."),
            Choix = Table.SelectColumns(Controle, Colonnes, MissingField.UseNull),
            Chiffres = {"0", "1", "2", "3", "4", "5", "6", "7", "8", "9"},
            Lignes = Table.SelectRows(Choix, each let c = Txt([#"N° de compte"]) in c <> null and List.Contains(Chiffres, Text.Start(c, 1))),
            Types = Table.TransformColumns(Lignes, {
                {"N° de compte", Txt, type text},
                {"Libellé du compte", Txt, type text},
                {"Débit", Nb, type number},
                {"Crédit", Nb, type number},
                {"Solde", Nb, type number},
                {"Solde N-1", Nb, type number},
                {"Solde N-2", Nb, type number}})
        in
            Types
in
    Resultat
;

shared Q_SOURCES = // Q_SOURCES : journal des fichiers du dossier d'import et de leur emploi par les requêtes (piste d'audit de l'actualisation).
let
    // Une seule étape : paramètres (Excel.CurrentWorkbook) et dossier (Folder.Contents) lus dans la même partition, sinon le pare-feu Power Query bloque.
    Resultat =
        let
            // ---- Outils communs. Chaque requête est autonome : elle n'appelle aucune autre requête.
            Param = (nom as text) as text =>
                let
                    v = try Excel.CurrentWorkbook(){[Name = nom]}[Content]{0}[Column1] otherwise null
                in
                    if v = null then "" else Text.Trim(Text.From(v)),
            Norm = (s as text) as text => Text.Lower(Text.Replace(Text.Replace(s, "_", " "), "-", " ")),
            Txt = (v) => if v = null then null else let s = Text.Trim(Text.From(v, "en-US")) in if s = "" then null else s,
            Nb = (v) =>
                if v = null then null
                else if v is number then v
                else
                    let
                        s = Text.Remove(Text.From(v), {" ", "#(00A0)", "#(202F)", "€"}),
                        a = try Number.FromText(s, "fr-FR") otherwise null,
                        b = if a <> null then a else (try Number.FromText(s, "en-US") otherwise null)
                    in
                        b,
            Dt = (v) =>
                if v = null then null
                else if v is datetime then DateTime.Date(v)
                else if v is date then v
                else if v is number then Date.From(v)
                else (try Date.FromText(Text.Start(Text.Trim(Text.From(v)), 10), "fr-FR") otherwise null),
            Dh = (v) =>
                if v = null then null
                else if v is datetime then v
                else if v is date then DateTime.From(v)
                else if v is number then DateTime.From(v)
                else (try DateTime.FromText(Text.Trim(Text.From(v)), "fr-FR") otherwise null),
            Dossier0 = Param("DossierImport"),
            Dossier =
                if Dossier0 = "" then
                    error Error.Record("Dossier d'import inconnu", "Enregistrer le classeur dans le dossier des exports PennyLane, ou saisir le chemin du dossier dans PARAMETRES, cellule M5.")
                else if Text.StartsWith(Text.Lower(Dossier0), "http") then
                    error Error.Record("Dossier d'import en ligne", "Le classeur est ouvert depuis OneDrive ou SharePoint : saisir le chemin local du dossier des exports dans PARAMETRES, cellule M5.")
                else if Text.EndsWith(Dossier0, "\") then Dossier0
                else Dossier0 & "\",
            Contenu =
                try Table.Buffer(Table.SelectColumns(Folder.Contents(Dossier), {"Content", "Name", "Extension", "Date modified", "Attributes"}))
                otherwise error Error.Record("Dossier d'import introuvable", "Dossier illisible : " & Dossier & " (voir PARAMETRES, cellules M5 et M11)."),
            // Classeurs .xlsx de la racine du dossier dont le nom contient le motif, du plus récent au plus ancien
            Classeurs = (motif as text) as table =>
                let
                    f = Table.SelectRows(Contenu, each
                            Record.FieldOrDefault([Attributes], "Directory", false) <> true
                            and Text.Lower([Extension]) = ".xlsx"
                            and not Text.StartsWith([Name], "~$")
                            and motif <> ""
                            and Text.Contains(Norm([Name]), Norm(motif))),
                    t = Table.Sort(f, {{"Date modified", Order.Descending}, {"Name", Order.Descending}})
                in
                    Table.Buffer(t),
            // Recherche la ligne d'en-têtes (30 premières lignes) qui contient la colonne clé, puis promeut les en-têtes
            AvecEntetes = (t as table, cle as text) as nullable table =>
                let
                    lignes = Table.ToRows(Table.FirstN(t, 30)),
                    trouve = List.Transform(lignes, (l) => List.Contains(List.Transform(l, (x) => if x is text then Text.Trim(x) else x), cle)),
                    pos = List.PositionOf(trouve, true)
                in
                    if pos < 0 then null
                    else
                        let
                            p = Table.PromoteHeaders(Table.Skip(t, pos), [PromoteAllScalars = true]),
                            r = Table.TransformColumnNames(p, (n) => Text.Replace(Text.Trim(n), "'", "’"))
                        in
                            r,
            // Première feuille du classeur qui contient la colonne clé
            Feuille = (contenu as binary, cle as text) as nullable table =>
                let
                    wb = Table.SelectRows(Excel.Workbook(contenu, null, true), each [Kind] = "Sheet"),
                    tables = List.RemoveNulls(List.Transform(wb[Data], (d) => AvecEntetes(d, cle)))
                in
                    if List.IsEmpty(tables) then null else tables{0},
            Lister = (role as text, motif as text, tous as logical, siAbsent as text) as table =>
                let
                    f = Classeurs(motif),
                    n = Table.RowCount(f)
                in
                    if n = 0 then
                        #table({"Rôle", "Fichier", "Modifié le", "Statut"}, {{role, "(aucun fichier « " & motif & " »)", null, siAbsent}})
                    else
                        Table.FromRecords(List.Transform(List.Positions(f[Name]), (i) =>
                            [#"Rôle" = role, Fichier = f{i}[Name], #"Modifié le" = f{i}[Date modified],
                             Statut = if tous then "LU (combiné)" else if i = 0 then "LU" else "IGNORÉ (plus ancien)"])),
            Tout = Table.Combine({
                Lister("Grand livre", Param("MotifGL"), false, "ABSENT : requête Q_GL en erreur"),
                Lister("Factures", Param("MotifFactures"), true, "AUCUNE FACTURE CHARGÉE"),
                Lister("Balance", Param("MotifBalance"), false, "ABSENT : requête Q_BALANCE en erreur"),
                Lister("Neutralisation", Param("MotifNeutralisation"), false, "FACULTATIF : aucun remplacement")}),
            Maintenant = DateTime.LocalNow(),
            Avec = Table.AddColumn(Tout, "Actualisé le", each Maintenant),
            Types = Table.TransformColumnTypes(Avec, {{"Rôle", type text}, {"Fichier", type text}, {"Modifié le", type datetime}, {"Statut", type text}, {"Actualisé le", type datetime}})
        in
            Types
in
    Resultat
;