"""EMT des trieuses-étiqueteuses pondérales (catégorie X) selon OIML R51-1 / MID MI-006.

Saisie d'une quantité nominale en grammes, choix du type de contrôle
(vérification initiale MID ou vérification périodique / en service)
et de la classe X(x), puis affichage :
  - de l'écart maximal toléré de chaque pesée par rapport à la moyenne ;
  - de l'écart-type maximal toléré.
"""

import streamlit as st

# Tableaux pour la classe X(1) : (borne_inf, borne_sup, valeur, unité)
# unité "%" -> pourcentage de la charge nette, "g" -> valeur absolue en grammes.
INF = float("inf")

# OIML R51-1 tableau 2 / MID MI-006 chap. II : écart max. de chaque pesée / moyenne
EMT_ECART = {
    "initiale": [
        (0, 50, 7.2, "%"),
        (50, 100, 3.6, "g"),
        (100, 200, 3.6, "%"),
        (200, 300, 7.2, "g"),
        (300, 500, 2.4, "%"),
        (500, 1000, 12, "g"),
        (1000, 10000, 1.2, "%"),
        (10000, 15000, 120, "g"),
        (15000, INF, 0.8, "%"),
    ],
    "periodique": [
        (0, 50, 9, "%"),
        (50, 100, 4.5, "g"),
        (100, 200, 4.5, "%"),
        (200, 300, 9, "g"),
        (300, 500, 3, "%"),
        (500, 1000, 15, "g"),
        (1000, 10000, 1.5, "%"),
        (10000, 15000, 150, "g"),
        (15000, INF, 1, "%"),
    ],
}

# OIML R51-1 tableau 4 / MID MI-006 : écart-type maximal toléré
EMT_ECART_TYPE = {
    "initiale": [
        (0, 50, 0.48, "%"),
        (50, 100, 0.24, "g"),
        (100, 200, 0.24, "%"),
        (200, 300, 0.48, "g"),
        (300, 500, 0.16, "%"),
        (500, 1000, 0.8, "g"),
        (1000, 10000, 0.08, "%"),
        (10000, 15000, 8, "g"),
        (15000, INF, 0.053, "%"),
    ],
    "periodique": [
        (0, 50, 0.6, "%"),
        (50, 100, 0.3, "g"),
        (100, 200, 0.3, "%"),
        (200, 300, 0.6, "g"),
        (300, 500, 0.2, "%"),
        (500, 1000, 1.0, "g"),
        (1000, 10000, 0.1, "%"),
        (10000, 15000, 10, "g"),
        (15000, INF, 0.067, "%"),
    ],
}

# Facteurs de classe autorisés : x = 1, 2 ou 5 × 10^k (k entier, négatif, nul ou positif)
FACTEURS_CLASSE = [0.1, 0.2, 0.5, 1, 2, 5, 10]

LIBELLES = {
    "initiale": "Vérification initiale (MID / évaluation de conformité)",
    "periodique": "Vérification périodique (en service)",
}


def _tranche(table, m):
    for bas, haut, valeur, unite in table:
        if bas < m <= haut:
            return bas, haut, valeur, unite
    raise ValueError("Quantité hors tableau")


def calculer(table, m, x):
    """Retourne (valeur en g, texte de la règle appliquée, tranche)."""
    bas, haut, valeur, unite = _tranche(table, m)
    if unite == "%":
        emt_g = m * valeur / 100 * x
        regle = f"{valeur:g} % × {x:g} = {valeur * x:g} % de m"
    else:
        emt_g = valeur * x
        regle = f"{valeur:g} g × {x:g}"
    haut_txt = "∞" if haut == INF else f"{haut:g}"
    return emt_g, regle, f"{bas:g} g < m ≤ {haut_txt} g"


# ---------------------------------------------------------------- Interface
st.set_page_config(page_title="EMT OIML R51", page_icon="⚖️")
st.title("⚖️ EMT trieuses-étiqueteuses – OIML R51")
st.caption("Instruments de pesage trieurs-étiqueteurs à fonctionnement automatique – catégorie X(x)")

col1, col2 = st.columns(2)
with col1:
    m = st.number_input("Quantité nominale (g)", min_value=0.001, value=500.0, step=1.0, format="%g")
with col2:
    x = st.selectbox("Classe X(x)", FACTEURS_CLASSE, index=FACTEURS_CLASSE.index(1),
                     format_func=lambda v: f"X({v:g})")

controle = st.radio("Type de contrôle", list(LIBELLES), format_func=LIBELLES.get, horizontal=False)

ecart, regle_e, tranche_e = calculer(EMT_ECART[controle], m, x)
sigma, regle_s, tranche_s = calculer(EMT_ECART_TYPE[controle], m, x)

st.subheader(f"Résultats pour {m:g} g – X({x:g}) – {LIBELLES[controle].split(' (')[0]}")
c1, c2 = st.columns(2)
c1.metric("Écart max. de chaque pesée / moyenne", f"± {ecart:.3g} g", f"{ecart / m * 100:.3g} % de m",
          delta_color="off")
c2.metric("Écart-type max. toléré", f"{sigma:.3g} g", f"{sigma / m * 100:.3g} % de m", delta_color="off")

st.markdown(
    f"- Tranche : **{tranche_e}**\n"
    f"- Écart max. : {regle_e} → **± {ecart:.4g} g**\n"
    f"- Écart-type max. : {regle_s} → **{sigma:.4g} g**"
)

with st.expander("Comparaison vérification initiale / périodique"):
    rows = []
    for k, lib in LIBELLES.items():
        e, _, _ = calculer(EMT_ECART[k], m, x)
        s, _, _ = calculer(EMT_ECART_TYPE[k], m, x)
        rows.append({"Contrôle": lib, "Écart max. (± g)": round(e, 4), "Écart-type max. (g)": round(s, 4)})
    st.table(rows)

with st.expander("Tableaux de référence – classe X(1)"):
    def fmt(table):
        return [{"Charge nette m": f"{b:g} < m ≤ {'∞' if h == INF else f'{h:g}'} g",
                 "Valeur": f"{v:g} {'% de m' if u == '%' else 'g'}"} for b, h, v, u in table]
    for nom, tables in (("Écart max. de chaque pesée / moyenne", EMT_ECART),
                        ("Écart-type max.", EMT_ECART_TYPE)):
        st.markdown(f"**{nom}**")
        a, b = st.columns(2)
        a.caption(LIBELLES["initiale"]); a.table(fmt(tables["initiale"]))
        b.caption(LIBELLES["periodique"]); b.table(fmt(tables["periodique"]))
    st.caption("Pour la classe X(x), multiplier les valeurs par le facteur x.")

st.info("Valeurs issues d'OIML R51-1 (2006) et de la directive 2014/32/UE (MID), annexe MI-006. "
        "À vérifier avec le texte réglementaire en vigueur avant toute décision de conformité.")
