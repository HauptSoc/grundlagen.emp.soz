import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from shiny import App, reactive, render, ui
from shinywidgets import output_widget, reactive_read, render_widget
from wigglystuff import TangleLatex

from irt_formeln import (ALPHA, COL, DELTA, ITEM, KAT_COL, KATEGORIEN, THETA,
                         neue_figur, note, oben, par, pcm_probs, style_tag)

LATEX = (
    r"\begin{gathered}"
    r"\note{ratio}{\frac{P(X_{vi} = k \mid \theta_v)}{P(X_{vi} = k-1 \mid \theta_v)}}"
    r" = \note{e}{e}^{\,\note{alpha}{\tangle{alpha}}(\note{theta}{\tangle{theta}}"
    r" - \note{delta}{\delta_{ik}})} \\[4pt]"
    r"\note{cross}{\theta_v = \delta_{ik} \;\Rightarrow\; e^{0} = 1} \\[4pt]"
    r"\note{d1}{\delta_{i1}} = \tangle{d1},\;\; \note{d2}{\delta_{i2}} = \tangle{d2},"
    r"\;\; \note{d3}{\delta_{i3}} = \tangle{d3}"
    r"\end{gathered}"
)

NOTES = {
    "ratio": note(
        r"**Verhältnis benachbarter Kategorien**: Wie viel wahrscheinlicher ist Kategorie $k$ "
        r"als die Kategorie darunter? Größer 1: $k$ ist wahrscheinlicher, kleiner 1: $k-1$.",
        COL["P"],
    ),
    "e": note(r"**e-Funktion**: immer positiv; $e^0 = 1$", COL["e"]),
    "alpha": note(r"**Trennschärfe** $\alpha_i$: wie schnell sich das Verhältnis mit $\theta$ ändert", COL["alpha"]),
    "theta": note(r"**Personenparameter** $\theta_v$: Neurotizismus der Person. Zum Ausprobieren ziehen!", COL["theta"]),
    "delta": note(
        r"**Schwelle** $\delta_{ik}$ zwischen Kategorie $k-1$ und $k$ von Item $i$",
        COL["beta"],
    ),
    "cross": note(
        r"**Schnittpunkt**: Liegt die Person genau auf der Schwelle, ist der Exponent 0. "
        r"Beide Kategorien sind dann gleich wahrscheinlich: Die Kurven schneiden sich.",
        COL["beta"],
    ),
    "d1": note(r"Schwelle zwischen „trifft gar nicht zu“ (1) und „trifft eher nicht zu“ (2)", COL["beta"]),
    "d2": note(r"Schwelle zwischen „trifft eher nicht zu“ (2) und „trifft eher zu“ (3)", COL["beta"]),
    "d3": note(r"Schwelle zwischen „trifft eher zu“ (3) und „trifft genau zu“ (4)", COL["beta"]),
}


def make_widget():
    d = sorted(DELTA)
    return TangleLatex(
        latex=LATEX,
        parameters={
            "alpha": par(ALPHA, 0.3, 4, 0.1, COL["alpha"], r"\alpha_i"),
            "theta": par(-0.6, -3, 3, 0.1, COL["theta"], r"\theta_v"),
            "d1": par(d[0], -2.8, 2.8, 0.1, COL["beta"], r"\delta_{i1}", display="number"),
            "d2": par(d[1], -2.8, 2.8, 0.1, COL["beta"], r"\delta_{i2}", display="number"),
            "d3": par(d[2], -2.8, 2.8, 0.1, COL["beta"], r"\delta_{i3}", display="number"),
        },
        notes=oben(NOTES),
        reveal_all_on_drag=True,
        theme="light",
    )


app_ui = ui.page_fluid(
    style_tag(),
    ui.layout_columns(
        output_widget("formel"),
        ui.output_plot("kurven", height="340px"),
        col_widths=[5, 7],
    ),
)


def server(input, output, session):
    # Widgets müssen innerhalb der Session entstehen (shinywidgets)
    formel_widget = reactive.calc(make_widget)

    @render_widget
    def formel():
        return formel_widget()

    @render.plot
    def kurven():
        v = reactive_read(formel_widget(), "values")
        delta = [v["d1"], v["d2"], v["d3"]]
        p_all = pcm_probs(THETA, v["alpha"], delta)
        p_th = pcm_probs(v["theta"], v["alpha"], delta)[0]
        fig, ax = neue_figur(width=7.2, height=3.6)
        for k in range(4):
            ax.plot(THETA, p_all[:, k], color=KAT_COL[k], lw=2, label=f"{k + 1}: {KATEGORIEN[k]}")
        for j, d in enumerate(sorted(delta), start=1):
            ax.axvline(d, color=COL["beta"], lw=1, ls="--")
            ax.text(d, 1.0, f" δ{j} = {d:.1f}", color=COL["beta"], va="top", fontsize=9)
        ax.axvline(v["theta"], color=COL["theta"], lw=1.5)
        ax.set_ylabel("P(X = k | θ)")
        ax.set_title(f"{ITEM}   θ = {v['theta']:.1f}", fontsize=10)
        ax.set_xlabel("Neurotizismus θ")
        ax.legend(loc="center left", bbox_to_anchor=(1.01, 0.5), frameon=False, fontsize=9)
        fig.tight_layout()
        return fig


app = App(app_ui, server)
