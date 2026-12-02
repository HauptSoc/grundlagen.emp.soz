"""Gemeinsame Bausteine für die IRT-Formelkarten (Vorlesung 5, Neurotizismus-Beispiel).

Alle Karten nutzen das Partial-Credit-Modell (PCM): Die Schwellen delta_ik sind
genau die theta-Werte, an denen sich die Kurven benachbarter Kategorien schneiden.
"""

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
from shiny import ui

ITEM = "„Ich mache mir oft unnütze Sorgen.“"
KATEGORIEN = ["trifft gar nicht zu", "trifft eher nicht zu", "trifft eher zu", "trifft genau zu"]

# Zur Veranschaulichung gewählte Parameter (dieselben wie auf den Folien)
ALPHA = 1.5
DELTA = [-1.9, -0.6, 1.0]

THETA = np.linspace(-3, 3, 301)

# Eine Farbe je Konzept, in allen Karten gleich
COL = {
    "P": "#246bce",      # Wahrscheinlichkeit
    "X": "#b45b1b",      # Antwort X_vi
    "k": "#147a68",      # Kategorie k
    "theta": "#a23b78",  # Personenparameter theta
    "f": "#6f5cbd",      # Kennlinie f
    "beta": "#c0392b",   # Lage / Schwelle
    "alpha": "#7a5c00",  # Trennschärfe
    "gamma": "#4d7d2a",  # Untergrenze
    "e": "#555555",      # e-Funktion / Hilfsteile
}
KAT_COL = ["#440154", "#31688e", "#35b779", "#c9a400"]

STYLE = """
/* Die Stage-Höhe setzt das Widget selbst (Beschriftungen oberhalb der Formel). */
.latex-tangle__stage { min-height: 0 !important; background: transparent !important;
                       border-color: transparent !important; padding-left: 0 !important;
                       padding-right: 0 !important; }
/* Kein Reset-Button in den Formelkarten. */
.latex-tangle__footer { display: none !important; }
.latex-tangle__label { max-width: min(520px, 92%); font-size: 0.95rem; padding: 3px 8px; }
.latex-tangle.latex-tangle .latex-tangle__label:not(.is-hovered),
.latex-tangle.latex-tangle .latex-tangle__arrow:not(.is-hovered),
.latex-tangle.latex-tangle .latex-tangle__tint:not(.is-hovered) { opacity: 0; }
.latex-tangle.latex-tangle .latex-tangle__label.is-hovered,
.latex-tangle.latex-tangle .latex-tangle__arrow.is-hovered,
.latex-tangle.latex-tangle .latex-tangle__tint.is-hovered { opacity: 1; }
.hinweis { color: #666; font-size: .9rem; margin: .2rem 0 .4rem 0; }
.card-body { padding-top: .3rem; padding-bottom: .3rem; }
"""


def style_tag():
    return ui.tags.style(STYLE)


def oben(notes):
    """Alle Erläuterungen oberhalb der Formel: unterhalb würden sie abgeschnitten."""
    return {name: {**n, "side": "top"} for name, n in notes.items()}


def hinweis(text):
    return ui.p(text, class_="hinweis")


def note(text, color):
    return {"text": text, "color": color}


def par(value, lo, hi, step, color, symbol, digits=1, display="symbol"):
    """Ziehbarer Parameter; zeigt standardmäßig das Symbol, bis gezogen wird."""
    return {
        "value": value,
        "min_value": lo,
        "max_value": hi,
        "step": step,
        "digits": digits,
        "color": color,
        "display": display,
        "symbol": symbol,
    }


def pcm_probs(theta, alpha, delta):
    """Kategorienwahrscheinlichkeiten im PCM: Matrix (len(theta) x Kategorien)."""
    theta = np.atleast_1d(np.asarray(theta, dtype=float))
    delta = np.sort(np.asarray(delta, dtype=float))
    eta = np.zeros((theta.size, delta.size + 1))
    for k in range(1, delta.size + 1):
        eta[:, k] = alpha * (k * theta - delta[:k].sum())
    eta -= eta.max(axis=1, keepdims=True)
    p = np.exp(eta)
    return p / p.sum(axis=1, keepdims=True)


def neue_figur(width=9, height=3.4):
    fig, ax = plt.subplots(figsize=(width, height))
    ax.spines[["top", "right"]].set_visible(False)
    ax.set_xlim(-3, 3)
    ax.set_ylim(0, 1.02)
    ax.set_xlabel("Neurotizismus θ   (niedrig ← → hoch)")
    return fig, ax
