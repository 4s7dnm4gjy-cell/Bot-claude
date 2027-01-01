# Backtest sur données réelles

Période : 12/06/2015 → 30/12/2026. Actifs : iShares Core MSCI World  iShares Core MSCI EM IMI. Versement initial 1 000 € puis 200 € par mois. Frais Trade Republic : 1 € par ordre (le plan d'épargne est gratuit).

| Méthode | Valeur finale | Argent versé | Gain | Rendement annuel | Pire baisse | Ordres | Frais |
|---|---:|---:|---:|---:|---:|---:|---:|
| Plan d'épargne le 1er (gratuit) | 62 610 € | 28 600 € | +34 010 € | 10.75% | -33.3% | 207 | 0 € |
| Achat au meilleur moment du mois | 62 110 € | 28 600 € | +33 510 € | 10.53% | -33.3% | 197 | 197 € |
| Bot complet | 58 976 € | 28 600 € | +30 376 € | 9.90% | -31.2% | 172 | 172 € |
| Bot complet + filtre tendance | 42 334 € | 28 600 € | +13 734 € | 4.79% | -20.9% | 181 | 181 € |

![Backtest](backtest.png)

*Rendement annuel* : performance hors apports (pondérée dans le temps). *Pire baisse* : plus forte chute du portefeuille entre un plus haut et un plus bas.

## Le score sur ^GSPC depuis 1950

| Score | Jours | Rendement moyen à 3 mois | à 12 mois | Positif à 12 mois | Pire cas à 12 mois |
|---|---:|---:|---:|---:|---:|
| 0-20 (cher) | 2 700 | +2.0% | +11.1% | 81% | -37.1% |
| 20-40 | 4 256 | +2.3% | +9.1% | 77% | -42.2% |
| 40-60 | 4 376 | +2.6% | +8.7% | 74% | -44.7% |
| 60-80 | 3 996 | +2.2% | +8.3% | 70% | -46.3% |
| 80-100 (soldé) | 3 094 | +1.8% | +10.4% | 71% | -48.8% |
| Tous les jours | 18 422 | +2.2% | +9.3% | 74% | -48.8% |

## Le score sur iShares Core MSCI World

| Score | Jours | Rendement moyen à 3 mois | à 12 mois | Positif à 12 mois | Pire cas à 12 mois |
|---|---:|---:|---:|---:|---:|
| 0-20 (cher) | 649 | +2.3% | +9.1% | 82% | -14.8% |
| 20-40 | 810 | +2.3% | +11.2% | 86% | -18.5% |
| 40-60 | 727 | +2.6% | +12.2% | 86% | -13.1% |
| 60-80 | 752 | +3.9% | +16.4% | 90% | -8.7% |
| 80-100 (soldé) | 494 | +6.0% | +18.0% | 95% | -4.5% |
| Tous les jours | 3 432 | +3.2% | +13.1% | 88% | -18.5% |

Les performances passées ne préjugent pas des performances futures.
