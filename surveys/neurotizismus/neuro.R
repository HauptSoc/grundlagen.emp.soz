# Gemeinsame Definitionen für Befragungs- und Live-App
#
# Teil A: Skala Neurotizismus aus dem B5T (Satow, 2021), 10 Items
#   https://www.testarchiv.eu/de/test/9008218 (CC BY-NC-ND 4.0: Items nicht verändern)
# Teil B: eigene, didaktische Guttman-Items zu Sorgen/Nervosität (nicht aus dem
#   B5T, ohne Gewähr auf psychometrische Qualität)

DATA_DIR  <- Sys.getenv("NEURO_DATA_DIR", "/var/lib/neurotizismus")
DATA_FILE <- file.path(DATA_DIR, "antworten.csv")

# Mindestanzahl an Antworten, bevor live etwas angezeigt wird (Anonymität)
MIN_N <- 5
# Für Modellschätzungen braucht es etwas mehr Fälle
MIN_N_MODEL <- 10

# Reihenfolge wie in der Verfahrensdokumentation (neuro1 bis neuro10);
# alle Items sind positiv gepolt
neuro_items <- c(
  "Ich bin ein ängstlicher Typ.",
  "Ich fühle mich oft unsicher.",
  "Ich verspüre oft eine große innere Unruhe.",
  "Ich mache mir oft unnütze Sorgen.",
  "Ich grübele viel über meine Zukunft nach.",
  "Oft überwältigen mich meine Gefühle.",
  "Ich bin oft ohne Grund traurig.",
  "Ich bin oft nervös.",
  "Oft werde ich von meinen Gefühlen hin- und her gerissen.",
  "Ich bin mir in meinen Entscheidungen oft unsicher."
)
neuro_vars <- sprintf("n%02d", seq_along(neuro_items))

# Kurzlabels für Grafiken
neuro_short <- c(
  "ängstlicher Typ", "oft unsicher", "innere Unruhe", "unnütze Sorgen",
  "Grübeln Zukunft", "Gefühle überwältigen", "grundlos traurig",
  "oft nervös", "hin- und hergerissen", "Entscheidungen unsicher"
)

neuro_labels <- c(
  "trifft gar nicht zu"  = 1,
  "trifft eher nicht zu" = 2,
  "trifft eher zu"       = 3,
  "trifft genau zu"      = 4
)

# Itemkennwerte aus der Verfahrensdokumentation (Satow, 2021, Abschnitt 1.7)
neuro_norm <- data.frame(
  var = neuro_vars,
  M   = c(2.4, 2.5, 2.6, 2.9, 3.1, 2.7, 2.3, 2.5, 2.6, 2.6),
  rit = c(.69, .81, .73, .74, .57, .69, .75, .75, .74, .72)
)

# Teil B: Guttman-Items, gedacht als aufsteigende Intensität (ja = 1 / nein = 0)
gutt_items <- c(
  "In den letzten vier Wochen habe ich mir über etwas Sorgen gemacht.",
  "In den letzten vier Wochen haben mich Sorgen an mehreren Tagen beschäftigt.",
  "In den letzten vier Wochen habe ich wegen Grübeleien schlecht eingeschlafen.",
  "In den letzten vier Wochen habe ich wegen Sorgen oder Nervosität etwas abgesagt oder vermieden.",
  "In den letzten vier Wochen haben Sorgen oder Nervosität fast jeden Tag meinen Alltag bestimmt."
)
gutt_vars  <- sprintf("g%02d", seq_along(gutt_items))
gutt_short <- c("Sorgen gemacht", "an mehreren Tagen", "schlecht eingeschlafen",
                "etwas vermieden", "fast täglich bestimmt")
gutt_labels <- c("nein" = 0, "ja" = 1)

all_vars <- c(neuro_vars, gutt_vars)

# Dichotomisierung für das Rasch-Modell: "trifft eher zu" / "trifft genau zu" = 1
dichotom <- function(x) (x >= 3) * 1

# Standard-Erhebungswelle: Datum (trennt Vorlesungstermine automatisch)
default_welle <- function() format(Sys.Date(), "%Y-%m-%d")
