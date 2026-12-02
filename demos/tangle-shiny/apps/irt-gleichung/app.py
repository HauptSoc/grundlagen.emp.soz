import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from shiny import App, reactive, render, ui
from shinywidgets import output_widget, reactive_read, render_widget
from wigglystuff import TangleLatex

from irt_formeln import (ALPHA, COL, DELTA, ITEM, KAT_COL, KATEGORIEN, THETA,
                         neue_figur, note, oben, par, pcm_probs, style_tag)

LATEX = (
    r"\note{P}{P}\big(\note{X}{X_{vi}} = \note{k}{k} \;\note{bar}{\mid}\;"
    r" \note{theta}{\tangle{theta}}\big)"
    r" = \note{f}{f_{ik}}\big(\note{theta2}{\theta_v}\big)"
)

NOTES = {
    "P": note(r"**Wahrscheinlichkeit** $P(\dots)$: eine Zahl zwischen 0 und 1", COL["P"]),
    "X": note(
        r"**Antwort** $X_{vi}$ der Person $v$ auf das Item $i$, z. B. Person 17 auf "
        r"„Ich mache mir oft unnütze Sorgen.“",
        COL["X"],
    ),
    "k": note(
        r"**Antwortkategorie** $k$, z. B. 1 = „trifft gar nicht zu“ bis 4 = „trifft genau zu“",
        COL["k"],
    ),
    "bar": note(r"**gegeben**: Die Wahrscheinlichkeit gilt für eine bestimmte Ausprägung $\theta_v$", COL["e"]),
    "theta": note(
        r"**Personenparameter** $\theta_v$: der (nicht beobachtbare) Neurotizismus der Person $v$. "
        r"Zum Ausprobieren horizontal ziehen!",
        COL["theta"],
    ),
    "f": note(
        r"**Kennlinie** $f_{ik}$: eine Funktion, die für Item $i$ und Kategorie $k$ "
        r"jedem $\theta$ eine Wahrscheinlichkeit zuordnet. Ihre Form bestimmen die Itemparameter.",
        COL["f"],
    ),
    "theta2": note(r"Die Kennlinie hängt **nur** von $\theta_v$ ab, nicht von anderen Merkmalen der Person", COL["theta"]),
}


def make_widget():
    return TangleLatex(
        latex=LATEX,
        parameters={"theta": par(0.0, -3, 3, 0.1, COL["theta"], r"\theta_v")},
        notes=oben(NOTES),
        reveal_all_on_drag=False,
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
        th = reactive_read(formel_widget(), "values")["theta"]
        p_all = pcm_probs(THETA, ALPHA, DELTA)
        p_th = pcm_probs(th, ALPHA, DELTA)[0]
        fig, ax = neue_figur(width=7.2, height=3.6)
        for k in range(4):
            ax.plot(THETA, p_all[:, k], color=KAT_COL[k], lw=2,
                    label=f"{KATEGORIEN[k]} (P = {p_th[k]:.2f})")
            ax.plot([th], [p_th[k]], "o", color=KAT_COL[k], ms=8)
        ax.axvline(th, color=COL["theta"], lw=1.5, ls="--")
        ax.set_ylabel("P(X = k | θ)")
        ax.set_title(f"{ITEM}   θ = {th:.1f}", fontsize=11)
        ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.2), ncol=2,
                  frameon=False, fontsize=9)
        fig.subplots_adjust(left=0.1, right=0.97, top=0.9, bottom=0.36)
        return fig


app = App(app_ui, server)
