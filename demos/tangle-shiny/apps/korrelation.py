"""Eingaben und Formeln für die Karten zu Kovarianz und Pearsons r."""

import numpy as np
from shiny import reactive, req, ui
from wigglystuff import TangleLatex

from formeln import COL, lock, note, num

N = 6
START_X = [2, 4, 4, 5, 7, 8]
START_Y = [1, 3, 5, 4, 6, 9]
NAMES = ["x", "y", "z", "u", "v", "w", "y_a", "y_b", "x_a", "x_b"]
DEFAULT_X, DEFAULT_Y = "x", "y"

# Die Formelfläche soll die Karte nahezu ausfüllen.
CSS = """
.latex-tangle, .latex-tangle__stage {
  width: 100% !important;
  max-width: 100% !important;
}
#formel, #formel > div {
  width: 100%;
}
.latex-tangle__stage {
  min-height: 360px;
}
.latex-tangle .katex {
  font-size: 1.35em;
}
"""

SUB_DIGITS = str.maketrans("0123456789", "₀₁₂₃₄₅₆₇₈₉")


def style_tags():
    return ui.tags.style(CSS)


def split(name):
    base, _, sub = name.partition("_")
    return base, (sub or None)


def sym(name):
    """Variablenname für Formeln, z.B. x oder y_{a}."""
    base, sub = split(name)
    return f"{base}_{{{sub}}}" if sub else base


def ith(name, i):
    """Wert i der Variable, z.B. x_{i} oder y_{a,i}."""
    base, sub = split(name)
    return f"{base}_{{{sub},{i}}}" if sub else f"{base}_{{{i}}}"


def bar(name):
    return "\\bar{" + sym(name) + "}"


def label(name, i):
    """Beschriftung der Eingabefelder, Index als tiefgestellte Ziffer."""
    base, sub = split(name)
    idx = str(i).translate(SUB_DIGITS)
    return f"{base}_{sub},{idx}" if sub else f"{base}{idx}"


def inputs_ui():
    names_x = [n for n in NAMES if n != DEFAULT_Y]
    names_y = [n for n in NAMES if n != DEFAULT_X]
    xs = [ui.input_numeric(f"x{i}", label(DEFAULT_X, i), value=START_X[i - 1], step=1) for i in range(1, N + 1)]
    ys = [ui.input_numeric(f"y{i}", label(DEFAULT_Y, i), value=START_Y[i - 1], step=1) for i in range(1, N + 1)]
    return ui.div(
        ui.layout_columns(
            ui.input_select("name_x", "Variable 1", choices=names_x, selected=DEFAULT_X),
            ui.input_select("name_y", "Variable 2", choices=names_y, selected=DEFAULT_Y),
            col_widths=[6, 6],
        ),
        ui.layout_columns(*xs, col_widths=[2] * N),
        ui.layout_columns(*ys, col_widths=[2] * N),
    )


def name_effects(input, session):
    """Jeder Variablenname ist nur in einem Menü wählbar: Die Auswahl im anderen Menü wird ausgeschlossen."""

    @reactive.effect
    def _():
        nx = input.name_x()
        with reactive.isolate():
            ny = input.name_y()
        choices = [n for n in NAMES if n != nx]
        ui.update_select(
            "name_y", choices=choices,
            selected=ny if ny in choices else choices[0], session=session,
        )
        for i in range(1, N + 1):
            ui.update_numeric(f"x{i}", label=label(nx, i), session=session)

    @reactive.effect
    def _():
        ny = input.name_y()
        with reactive.isolate():
            nx = input.name_x()
        choices = [n for n in NAMES if n != ny]
        ui.update_select(
            "name_x", choices=choices,
            selected=nx if nx in choices else choices[0], session=session,
        )
        for i in range(1, N + 1):
            ui.update_numeric(f"y{i}", label=label(ny, i), session=session)


def werte(input):
    xs = [input[f"x{i}"]() for i in range(1, N + 1)]
    ys = [input[f"y{i}"]() for i in range(1, N + 1)]
    req(all(v is not None for v in xs + ys))
    x = np.array(xs, dtype=float)
    y = np.array(ys, dtype=float)
    # Ohne Streuung in x oder y ist die Korrelation nicht definiert.
    req(x.std(ddof=1) > 0, y.std(ddof=1) > 0)
    return x, y


def kovarianz(x, y):
    return np.sum((x - x.mean()) * (y - y.mean())) / (len(x) - 1)


def cov_widget(x, y, nx, ny):
    n1 = len(x) - 1
    mx, my = x.mean(), y.mean()
    c = kovarianz(x, y)
    terms = " + ".join(
        f"({num(a)} - {num(mx)})({num(b)} - {num(my)})" for a, b in zip(x, y)
    )
    sig = "\\hat{\\sigma}_{" + sym(nx) + sym(ny) + "}"
    latex = (
        r"\begin{aligned}"
        r"\note{cov}{" + sig + r"} &= \frac{\note{gewicht}{1}}{\note{nm1}{n-1}}"
        r" \sum_{i=1}^{6} (\note{xi}{" + ith(nx, "i") + r"} - \note{xbar}{" + bar(nx) + r"})"
        r"(\note{yi}{" + ith(ny, "i") + r"} - \note{ybar}{" + bar(ny) + r"}) \\"
        + rf" &= \frac{{{terms}}}{{{n1}}} \\"
        + r" &= \note{res}{\tangle{cov}}"
        r"\end{aligned}"
    )
    notes = {
        "cov": note(
            r"**Kovarianz** $" + sig + r"$: gemeinsame Variation von $" + sym(nx) + r"$ und $" + sym(ny) + r"$",
            COL["cov"],
        ),
        "gewicht": note(r"Gewicht $\frac{1}{n-1}$: Stichprobenkovarianz mit $n-1$ im Nenner", COL["one"]),
        "nm1": note(f"Freiheitsgrade: $n - 1 = {n1}$", COL["n"]),
        "xi": note("der Wert $" + ith(nx, "i") + "$ der ersten Variable", COL["xi"]),
        "yi": note("der Wert $" + ith(ny, "i") + "$ der zweiten Variable", COL["yi"]),
        "xbar": note("der Mittelwert $" + bar(nx) + "$ von $" + sym(nx) + "$", COL["mean"]),
        "ybar": note("der Mittelwert $" + bar(ny) + "$ von $" + sym(ny) + "$", COL["mean"]),
        "res": note("Ergebnis: die Kovarianz der aktuellen Werte", COL["cov"]),
    }
    return TangleLatex(
        latex=latex,
        parameters={"cov": lock(c, COL["cov"])},
        notes=notes,
        reveal_all_on_drag=False,
        theme="light",
    )


def r_widget(x, y, nx, ny):
    c = kovarianz(x, y)
    sx = x.std(ddof=1)
    sy = y.std(ddof=1)
    r = c / (sx * sy)
    rhat = "\\hat{r}_{" + sym(nx) + sym(ny) + "}"
    latex = (
        r"\note{rname}{" + rhat + r"} = \frac{\note{covf}{\tangle{cov}}}"
        r"{\note{sdx}{\tangle{sx}} \cdot \note{sdy}{\tangle{sy}}}"
        r" = \note{res}{\tangle{r}}"
    )
    notes = {
        "rname": note(
            r"**Pearsons r** $" + rhat + r"$: Kovarianz, geteilt durch das Produkt der Standardabweichungen",
            COL["r"],
        ),
        "covf": note(
            r"Kovarianz $\hat{\sigma}_{" + sym(nx) + sym(ny) + r"}$ aus der Karte davor",
            COL["cov"],
        ),
        "sdx": note(r"Standardabweichung $\hat{\sigma}_{" + sym(nx) + r"}$", COL["sd"]),
        "sdy": note(r"Standardabweichung $\hat{\sigma}_{" + sym(ny) + r"}$", COL["sd"]),
        "res": note(r"Ergebnis: Pearsons r liegt immer zwischen $-1$ und $1$", COL["r"]),
    }
    return TangleLatex(
        latex=latex,
        parameters={
            "cov": lock(c, COL["cov"]),
            "sx": lock(sx, COL["sd"]),
            "sy": lock(sy, COL["sd"]),
            "r": lock(r, COL["r"]),
        },
        notes=notes,
        reveal_all_on_drag=False,
        theme="light",
    )
