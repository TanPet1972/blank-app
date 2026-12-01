"""EMT des trieuses-étiqueteuses pondérales (catégorie X) selon OIML R51-1 / MID MI-006.

Saisie de la quantité nominale (g), de l'échelon de vérification e (g), de la classe X(x)
et de la classe d'exactitude, puis choix du contrôle (vérification initiale MID ou
vérification périodique). Affiche :
  - l'écart-type maximal toléré ;
  - l'EMT sur l'erreur moyenne.
"""

import math

import streamlit as st

INF = float("inf")

# Écart-type maximal toléré, classe X(1) : (borne_inf, borne_sup, valeur, unité)
# unité "%" -> pourcentage de la charge nette, "g" -> valeur absolue en grammes.
EMT_ECART_TYPE = {
    "initiale": [
        (0, 50, 0.48, "%"), (50, 100, 0.24, "g"), (100, 200, 0.24, "%"),
        (200, 300, 0.48, "g"), (300, 500, 0.16, "%"), (500, 1000, 0.8, "g"),
        (1000, 10000, 0.08, "%"), (10000, 15000, 8, "g"), (15000, INF, 0.053, "%"),
    ],
    "periodique": [
        (0, 50, 0.6, "%"), (50, 100, 0.3, "g"), (100, 200, 0.3, "%"),
        (200, 300, 0.6, "g"), (300, 500, 0.2, "%"), (500, 1000, 1.0, "g"),
        (1000, 10000, 0.1, "%"), (10000, 15000, 10, "g"), (15000, INF, 0.067, "%"),
    ],
}

# EMT sur l'erreur moyenne (vérification initiale), en e : bornes supérieures en nombre d'échelons
# pour les tranches ±0,5 e / ±1 e / ±1,5 e. Doublée en vérification périodique.
CLASSES_EXACTITUDE = {
    "XI": (50000, 200000, INF),
    "XII": (5000, 20000, 100000),
    "XIII": (500, 2000, 10000),
    "XIIII": (50, 200, 1000),
}
EMT_MOY_E = (0.5, 1.0, 1.5)

FACTEURS_CLASSE = [0.1, 0.2, 0.5, 1, 2, 5, 10]

LIBELLES = {
    "initiale": "Vérification initiale (MID / évaluation de conformité)",
    "periodique": "Vérification périodique (en service)",
}


def ecart_type_max(controle, m, x):
    """Retourne (valeur en g, règle appliquée, texte de la tranche)."""
    for bas, haut, valeur, unite in EMT_ECART_TYPE[controle]:
        if bas < m <= haut:
            if unite == "%":
                g, regle = m * valeur / 100 * x, f"{valeur:g} % × {x:g}"
            else:
                g, regle = valeur * x, f"{valeur:g} g × {x:g}"
            haut_txt = "∞" if haut == INF else f"{haut:g}"
            return g, regle, f"{bas:g} g < m ≤ {haut_txt} g"
    raise ValueError("Quantité hors tableau")


def emt_moyenne(controle, m, e, classe):
    """Retourne (EMT en g, EMT en e, n = m/e) ; EMT None si n dépasse le tableau."""
    n = m / e
    k = 2 if controle == "periodique" else 1
    for borne, val in zip(CLASSES_EXACTITUDE[classe], EMT_MOY_E):
        if n <= borne:
            return val * k * e, val * k, n
    return None, None, n


def echelon_valide(e):
    p = 10 ** math.floor(math.log10(e) + 1e-9)
    return round(e / p, 6) in (1, 2, 5)


# ---------------------------------------------------------------- Interface
st.set_page_config(page_title="EMT OIML R51", page_icon="⚖️")
st.title("⚖️ EMT trieuses-étiqueteuses – OIML R51")
st.caption("Instruments de pesage trieurs-étiqueteurs à fonctionnement automatique – catégorie X(x)")

c1, c2 = st.columns(2)
m = c1.number_input("Quantité nominale (g)", min_value=0.001, value=500.0, step=1.0, format="%g")
x = c2.selectbox("Classe X(x)", FACTEURS_CLASSE, index=FACTEURS_CLASSE.index(1), format_func=lambda v: f"X({v:g})")
c3, c4 = st.columns(2)
e = c3.number_input("Échelon de vérification e (g)", min_value=0.0001, value=0.5, step=0.1, format="%g")
classe = c4.selectbox("Classe d'exactitude", list(CLASSES_EXACTITUDE), index=2)
controle = st.radio("Type de contrôle", list(LIBELLES), format_func=LIBELLES.get)

sigma, regle_s, tranche_s = ecart_type_max(controle, m, x)
moy_g, moy_e, n = emt_moyenne(controle, m, e, classe)

if not echelon_valide(e):
    st.warning(f"L'échelon doit être de la forme 1, 2 ou 5 × 10^k g ({e:g} g ne l'est pas).")
if moy_g is None:
    st.warning(f"{n:g} e dépasse la dernière tranche de la classe {classe} : choisissez un échelon plus grand ou une autre classe.")
if sigma < e:
    st.warning(f"L'écart-type toléré ({sigma:.4g} g) est inférieur à l'échelon : instrument probablement trop peu résolu pour X({x:g}).")

st.subheader(f"Résultats pour {m:g} g – X({x:g}) – {LIBELLES[controle].split(' (')[0]}")
r1, r2 = st.columns(2)
r1.metric("Écart-type max. toléré", f"{sigma:.4g} g", f"{sigma / m * 100:.3g} % de m", delta_color="off")
if moy_g is None:
    r2.metric("EMT sur l'erreur moyenne", "hors tableau")
else:
    r2.metric("EMT sur l'erreur moyenne", f"± {moy_g:.4g} g", f"± {moy_e:g} e · m = {n:g} e", delta_color="off")
st.markdown(f"- Tranche écart-type : **{tranche_s}** ({regle_s})\n- Classe {classe}, e = {e:g} g")

st.divider()
st.subheader("Essai sur une série de pesées")
ref = st.number_input("Masse de référence de l'objet d'essai (g)", min_value=0.0, value=float(m), format="%g")
texte = st.text_area("Pesées (g) – séparées par des espaces, retours à la ligne ou points-virgules",
                     "501.2 499.8 500.4 502.1 498.9 500.6 501.5 499.3 500.0 500.9 "
                     "499.6 501.8 500.2 498.7 500.5 501.1 499.9 500.3 500.8 499.4")
vals = []
for t in texte.replace(";", " ").replace(",", ".").split():
    try:
        vals.append(float(t))
    except ValueError:
        pass
if len(vals) >= 2:
    nb = len(vals)
    moy = sum(vals) / nb
    sd = math.sqrt(sum((v - moy) ** 2 for v in vals) / (nb - 1))
    err = moy - ref
    ok_s = sd <= sigma
    ok_m = moy_g is None or abs(err) <= moy_g + 1e-12
    s1, s2, s3, s4 = st.columns(4)
    s1.metric("Nombre", nb)
    s2.metric("Moyenne", f"{moy:.6g} g")
    s3.metric("Écart-type (n−1)", f"{sd:.4g} g", "Conforme" if ok_s else "Non conforme", delta_color="normal" if ok_s else "inverse")
    s4.metric("Erreur moyenne", f"{err:+.4g} g", "Conforme" if ok_m else "Non conforme", delta_color="normal" if ok_m else "inverse")
    (st.success if ok_s and ok_m else st.error)("Série conforme" if ok_s and ok_m else "Série non conforme")
else:
    st.info("Saisissez au moins 2 pesées.")

st.info("Valeurs issues d'OIML R51-1 et de la directive 2014/32/UE (MID), annexe MI-006. "
        "À vérifier avec le texte réglementaire en vigueur avant toute décision de conformité.")
