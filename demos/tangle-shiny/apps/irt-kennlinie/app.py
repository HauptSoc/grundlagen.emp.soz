import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

import numpy as np
from shiny import App, reactive, render, ui
from shinywidgets import output_widget, reactive_read, render_widget
from wigglystuff import TangleLatex

from irt_formeln import COL, THETA, neue_figur, note, oben, par, style_tag

LATEX = (
    r"\note{f}{f_i(\theta_v)} = \note{gamma}{\tangle{gamma}}"
    r" + (1 - \tangle{gamma}) \cdot"
    r" \frac{\note{e}{e}^{\,\note{alpha}{\tangle{alpha}}(\note{theta}{\tangle{theta}}"
    r" - \note{beta}{\tangle{beta}})}}"
    r"{1 + e^{\,\tangle{alpha}(\tangle{theta} - \tangle{beta})}}"
)

NOTES = {
    "f": note(
        r"**Rechte Seite der Grundgleichung** für ein Item mit zwei Antworten "
        r"(Zustimmung ja/nein): die Wahrscheinlichkeit der Zustimmung",
        COL["f"],
    ),
    "gamma": note(
        r"**Untergrenze** $\gamma_i$ (Ratepegel): so wahrscheinlich ist Zustimmung auch bei sehr "
        r"niedrigem Neurotizismus, z. B. durch Zustimmungstendenz. Im 1PL/2PL ist $\gamma_i = 0$.",
        COL["gamma"],
    ),
    "e": note(
        r"**Logistische Funktion** $\frac{e^{z}}{1+e^{z}}$: macht aus jeder Zahl $z$ "
        r"eine Wahrscheinlichkeit zwischen 0 und 1",
        COL["e"],
    ),
    "alpha": note(
        r"**Trennschärfe** $\alpha_i$: Steigung der Kennlinie. Je größer, desto schärfer trennt das "
        r"Item Personen unterhalb und oberhalb von $\beta_i$. Im Rasch-Modell für alle Items gleich.",
        COL["alpha"],
    ),
    "theta": note(r"**Personenparameter** $\theta_v$: Neurotizismus der Person $v$", COL["theta"]),
    "beta": note(
        r"**Schwierigkeit / Zustimmungsschwelle** $\beta_i$: Lage der Kennlinie. Bei "
        r"$\theta_v = \beta_i$ ist der Exponent 0 und die Wahrscheinlichkeit (ohne $\gamma$) genau 0,5.",
        COL["beta"],
    ),
}


def make_widget():
    return TangleLatex(
        latex=LATEX,
        parameters={
            "gamma": par(0.0, 0, 0.4, 0.05, COL["gamma"], r"\gamma_i", digits=2),
            "alpha": par(1.5, 0.3, 5, 0.1, COL["alpha"], r"\alpha_i"),
            "theta": par(0.5, -3, 3, 0.1, COL["theta"], r"\theta_v"),
            "beta": par(-0.5, -2.5, 2.5, 0.1, COL["beta"], r"\beta_i"),
        },
        notes=oben(NOTES),
        reveal_all_on_drag=True,
        theme="light",
    )


def icc(th, v):
    return v["gamma"] + (1 - v["gamma"]) / (1 + np.exp(-v["alpha"] * (th - v["beta"])))


# Nur für diese Karte: 60/40-Aufteilung und kleinere Formel
LAYOUT_STYLE = """
.kennlinie-grid { display: grid; grid-template-columns: 3fr 2fr; gap: 1rem; align-items: center; }
.kennlinie-grid > * { min-width: 0; }
.kennlinie-grid .latex-tangle__stage { font-size: 0.8em; }
"""

app_ui = ui.page_fluid(
    style_tag(),
    ui.tags.style(LAYOUT_STYLE),
    ui.div(
        output_widget("formel"),
        ui.output_plot("kennlinie", height="340px"),
        class_="kennlinie-grid",
    ),
)


def server(input, output, session):
    # Widgets müssen innerhalb der Session entstehen (shinywidgets)
    formel_widget = reactive.calc(make_widget)

    @render_widget
    def formel():
        return formel_widget()

    @render.plot
    def kennlinie():
        v = reactive_read(formel_widget(), "values")
        vc = reactive_read(formel_widget(), "committed_values")
        fig, ax = neue_figur(width=5.2, height=3.6)
        ax.plot(THETA, icc(THETA, vc), color=COL["f"], lw=1.5, ls=":", label="vor dem Ziehen")
        ax.plot(THETA, icc(THETA, v), color=COL["f"], lw=2.5, label="aktuell")
        p = icc(v["theta"], v)
        ax.plot([v["theta"]], [p], "o", color=COL["theta"], ms=9)
        ax.axvline(v["beta"], color=COL["beta"], lw=1.2, ls="--")
        ax.text(v["beta"], 1.0, f" β = {v['beta']:.1f}", color=COL["beta"], va="top")
        if v["gamma"] > 0:
            ax.axhline(v["gamma"], color=COL["gamma"], lw=1.2, ls="--")
            ax.text(-2.95, v["gamma"] + 0.02, f"γ = {v['gamma']:.2f}", color=COL["gamma"])
        ax.set_ylabel("P(Zustimmung | θ)")
        ax.set_title(
            f"„Ich mache mir oft unnütze Sorgen.“ (ja/nein)\n"
            f"θ = {v['theta']:.1f}  →  P = {p:.2f}", fontsize=10)
        ax.legend(loc="lower right", frameon=False, fontsize=9)
        fig.tight_layout()
        return fig


app = App(app_ui, server)
