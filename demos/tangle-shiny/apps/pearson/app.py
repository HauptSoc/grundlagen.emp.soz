import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from shiny import App, ui
from shinywidgets import output_widget, render_widget

from formeln import link_footer, style_tag
from korrelation import inputs_ui, name_effects, r_widget, style_tags, werte

app_ui = ui.page_fluid(
    style_tag(),
    style_tags(),
    inputs_ui(),
    ui.card(ui.card_header("Pearsons r"), output_widget("formel"), link_footer("pearson")),
)


def server(input, output, session):
    name_effects(input, session)

    @render_widget
    def formel():
        x, y = werte(input)
        return r_widget(x, y, input.name_x(), input.name_y())


app = App(app_ui, server)
